import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import 'service_exception.dart';

/// Aile (yaşlının bakım grubu) ve davet kodu işlemleri (DATA_MODEL.md 3.2, 3.8).
///
/// Birden fazla belgeye dokunan işlemler toplu yazma (batch) ile tek seferde
/// yapılır: ya hepsi yazılır ya hiçbiri. Güvenlik kuralları da bu sayede
/// "kod gerçekten kullanıldı mı?" kontrolünü aynı işlem içinde yapabilir.
class FamilyService {
  FamilyService({FirebaseFirestore? firestore, DateTime Function()? clock})
      : _db = firestore ?? FirebaseFirestore.instance,
        _now = clock ?? DateTime.now;

  final FirebaseFirestore _db;
  final DateTime Function() _now;

  /// Bir aileyi silerken temizlenen alt koleksiyonlar.
  static const List<String> subcollections = [
    'medications',
    'medicationPhotos',
    'schedules',
    'intakeLogs',
    'emergencyContacts',
    'healthRecords',
  ];

  CollectionReference<Map<String, dynamic>> get _families =>
      _db.collection('families');
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _invites =>
      _db.collection('inviteCodes');

  // ------------------------------------------------------------ Okuma

  /// Tek bir aileyi canlı dinler (silinirse null).
  Stream<Family?> watchFamily(String familyId) =>
      _families.doc(familyId).snapshots().map(
          (s) => s.exists ? Family.fromMap(s.id, s.data()!) : null);

  /// Aile üyesinin takip ettiği aileleri canlı dinler.
  Stream<List<Family>> watchFamiliesOfMember(String uid) => _families
      .where('memberUids', arrayContains: uid)
      .snapshots()
      .map((q) => q.docs.map((d) => Family.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.elderName.compareTo(b.elderName)));

  /// Ailenin henüz kullanılmamış davet kodları.
  Stream<List<InviteCode>> watchOpenInvites(String familyId) => _invites
      .where('familyId', isEqualTo: familyId)
      .where('usedBy', isNull: true)
      .snapshots()
      .map((q) => q.docs
          .map((d) => InviteCode.fromMap(d.id, d.data()))
          .where((c) => c.isUsable(now: _now()))
          .toList());

  // ------------------------------------------------------- Aile oluşturma

  /// Aile üyesi [uid] için yeni bir yaşlı profili (aile) ve yaşlının
  /// telefonunu bağlamak için bir davet kodu oluşturur.
  Future<(Family, InviteCode)> createFamily({
    required String uid,
    required String elderName,
  }) async {
    final name = elderName.trim();
    if (name.isEmpty) {
      throw const ServiceException('invalid-name', 'Yaşlının adını yazın.');
    }
    try {
      final familyRef = _families.doc();
      final family = Family(
        id: familyRef.id,
        elderName: name,
        memberUids: [uid],
        createdBy: uid,
      );
      final code = await _uniqueCode();
      final invite =
          _newInvite(code, familyRef.id, name, InviteType.elder, uid);

      final batch = _db.batch()
        ..set(familyRef, family.toMap())
        ..update(_users.doc(uid), {
          'familyIds': FieldValue.arrayUnion([familyRef.id]),
        })
        ..set(_invites.doc(code), invite.toMap());
      await batch.commit();
      return (family, invite);
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Mevcut bir aile için yeni davet kodu üretir.
  ///
  /// [InviteType.elder]: yaşlının telefonunu (yeniden) bağlamak için.
  /// [InviteType.member]: yeni bir aile üyesi eklemek için.
  Future<InviteCode> createInvite({
    required String uid,
    required String familyId,
    required InviteType type,
  }) async {
    try {
      final familySnap = await _families.doc(familyId).get();
      if (!familySnap.exists) {
        throw const ServiceException('family-not-found', 'Aile bulunamadı.');
      }
      final elderName = (familySnap.data()!['elderName'] as String?) ?? '';
      final code = await _uniqueCode();
      final invite = _newInvite(code, familyId, elderName, type, uid);
      await _invites.doc(code).set(invite.toMap());
      return invite;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // ------------------------------------------------------ Koda katılma

  /// Davet kodunu kontrol eder (kullanmadan). Kullanılamazsa hata fırlatır.
  Future<InviteCode> checkInvite(String rawCode, {InviteType? expectedType}) async {
    final code = InviteCode.normalize(rawCode);
    if (!InviteCode.isValidFormat(code)) {
      throw const ServiceException(
          'invite-invalid', 'Kod 6 karakter olmalı. Lütfen kontrol edin.');
    }
    final DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _invites.doc(code).get();
    } catch (e) {
      throw ServiceException.from(e);
    }
    if (!snap.exists) {
      throw const ServiceException(
          'invite-not-found', 'Bu kod bulunamadı. Lütfen kontrol edin.');
    }
    final invite = InviteCode.fromMap(snap.id, snap.data()!);
    if (invite.isUsed) {
      throw const ServiceException('invite-used',
          'Bu kod daha önce kullanılmış. Aile üyenizden yeni kod isteyin.');
    }
    if (invite.isExpired(now: _now())) {
      throw const ServiceException('invite-expired',
          'Bu kodun süresi dolmuş. Aile üyenizden yeni kod isteyin.');
    }
    if (expectedType != null && invite.type != expectedType) {
      throw ServiceException(
        'invite-wrong-type',
        expectedType == InviteType.elder
            ? 'Bu kod yaşlı telefonu için değil, aile üyesi daveti için.'
            : 'Bu kod aile üyesi daveti için değil, yaşlının telefonu için.',
      );
    }
    return invite;
  }

  /// Yaşlının telefonunu (anonim giriş yapmış [uid]) koda göre aileye bağlar.
  /// Daha önce bağlı bir telefon varsa yerini yenisi alır.
  Future<Family> joinAsElder({required String uid, required String code}) async {
    final invite = await checkInvite(code, expectedType: InviteType.elder);
    try {
      // Not: Yaşlı henüz aileye bağlı olmadığı için aile kaydını okuyamaz
      // (güvenlik kuralı). Gereken bilgi (ad, aile kimliği) koddan alınır.
      final elderUser = AppUser(
        uid: uid,
        role: UserRole.elder,
        displayName: invite.elderName,
        familyIds: [invite.familyId],
      );
      final profile = _users.doc(uid);
      final previous = await profile.get();
      final batch = _db.batch()
        ..update(_invites.doc(invite.code), _usedFields(uid))
        ..update(_families.doc(invite.familyId),
            {'elderUid': uid, 'joinedWithCode': invite.code});
      if (previous.exists) {
        final user = AppUser.fromMap(uid, previous.data()!);
        if (!user.isElder || user.familyIds.length != 1 ||
            user.familyIds.single != invite.familyId) {
          throw const ServiceException('profile-conflict',
              'Mevcut oturum başka bir profile bağlı. Önce çıkış yapın.');
        }
        batch.update(profile, {'displayName': elderUser.displayName});
      } else {
        batch.set(profile, elderUser.toMap());
      }
      await batch.commit();

      // Artık bağlı: güncel aile kaydı okunabilir.
      final snap = await _families.doc(invite.familyId).get();
      return Family.fromMap(snap.id, snap.data()!);
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Kayıtlı bir aile üyesini ([uid]) koda göre aileye ekler.
  Future<String> joinAsMember({required String uid, required String code}) async {
    final invite = await checkInvite(code, expectedType: InviteType.member);
    try {
      final batch = _db.batch()
        ..update(_invites.doc(invite.code), _usedFields(uid))
        ..update(_families.doc(invite.familyId), {
          'memberUids': FieldValue.arrayUnion([uid]),
          'joinedWithCode': invite.code,
        })
        ..update(_users.doc(uid), {
          'familyIds': FieldValue.arrayUnion([invite.familyId]),
        });
      await batch.commit();
      return invite.familyId;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // ------------------------------------------------------- Düzenleme

  Future<void> renameElder(String familyId, String elderName) async {
    final name = elderName.trim();
    if (name.isEmpty) {
      throw const ServiceException('invalid-name', 'Yaşlının adını yazın.');
    }
    try {
      await _families.doc(familyId).update({'elderName': name});
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Aile üyesinin aileden ayrılması (aile silinmez).
  Future<void> leaveFamily({required String uid, required String familyId}) async {
    try {
      final batch = _db.batch()
        ..update(_families.doc(familyId), {
          'memberUids': FieldValue.arrayRemove([uid]),
        })
        ..update(_users.doc(uid), {
          'familyIds': FieldValue.arrayRemove([familyId]),
        });
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Aileyi ve altındaki **bütün** verileri siler (geri alınamaz).
  ///
  /// Firestore alt koleksiyonları kendiliğinden silmediği için hepsi tek tek
  /// silinir. Diğer üyelerin `familyIds` listesinde kalan kimlik, aile
  /// bulunamadığında ekranlarca yok sayılır.
  Future<void> deleteFamily({required String uid, required String familyId}) async {
    try {
      final familyRef = _families.doc(familyId);
      for (final name in subcollections) {
        await _deleteAll(familyRef.collection(name));
      }
      await _deleteAll(_invites.where('familyId', isEqualTo: familyId));
      final batch = _db.batch()
        ..delete(familyRef)
        ..update(_users.doc(uid), {
          'familyIds': FieldValue.arrayRemove([familyId]),
        });
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // ------------------------------------------------------ Yardımcılar

  InviteCode _newInvite(String code, String familyId, String elderName,
      InviteType type, String uid) {
    final now = _now();
    return InviteCode(
      code: code,
      familyId: familyId,
      elderName: elderName,
      type: type,
      createdBy: uid,
      createdAt: now,
      expiresAt: now.add(InviteCode.validFor),
    );
  }

  Map<String, dynamic> _usedFields(String uid) => {
        'usedBy': uid,
        'usedAt': FieldValue.serverTimestamp(),
      };

  /// Daha önce kullanılmamış bir kod üretir (çakışma olasılığı çok düşüktür).
  Future<String> _uniqueCode() async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = InviteCode.generate();
      final existing = await _invites.doc(code).get();
      if (!existing.exists) return code;
    }
    throw const ServiceException(
        'invite-generation-failed', 'Kod üretilemedi. Lütfen tekrar deneyin.');
  }

  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    while (true) {
      final snap = await query.limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
