import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import 'family_service.dart';
import 'service_exception.dart';

/// Giriş, kayıt ve çıkış işlemleri.
///
/// - **Aile üyesi:** e-posta ve şifre ile kayıt olur / giriş yapar.
/// - **Yaşlı:** e-posta/şifre kullanmaz. Telefonu, aile üyesinin ürettiği
///   davet koduyla anonim giriş yaparak bağlanır ([signInElderWithCode]).
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FamilyService? familyService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance,
        _families = familyService ??
            FamilyService(firestore: firestore ?? FirebaseFirestore.instance);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FamilyService _families;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  /// Oturum açık kullanıcının uid'si (yoksa null).
  String? get currentUid => _auth.currentUser?.uid;

  /// Oturum değişikliklerini dinler (giriş/çıkış).
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Kullanıcı profilini canlı dinler (profil yoksa null).
  // Davet batch'i henüz sunucuda onaylanmadan aile dinleyicilerini başlatma.
  Stream<AppUser?> watchAppUser(String uid) => _userDoc(uid)
      .snapshots(includeMetadataChanges: true)
      .where((s) => !s.metadata.hasPendingWrites)
      .map((s) => s.exists ? AppUser.fromMap(s.id, s.data()!) : null);

  Future<AppUser?> getAppUser(String uid) async {
    try {
      final s = await _userDoc(uid).get();
      return s.exists ? AppUser.fromMap(s.id, s.data()!) : null;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // --------------------------------------------------------- Aile üyesi

  /// Yeni aile üyesi hesabı açar ve `users/{uid}` profilini oluşturur.
  Future<AppUser> registerFamilyMember({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final name = displayName.trim();
    if (name.isEmpty) {
      throw const ServiceException('invalid-name', 'Adınızı yazın.');
    }
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final uid = cred.user!.uid;
      await cred.user!.updateDisplayName(name);
      final user = AppUser(
        uid: uid,
        role: UserRole.family,
        displayName: name,
        email: email.trim(),
      );
      await _userDoc(uid).set(user.toMap());
      return user;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Aile üyesi girişi. Profili yoksa (ör. profil yazılmadan kapanmış bir
  /// kayıt) oluşturur.
  Future<AppUser> signInFamilyMember({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      final fbUser = cred.user!;
      final existing = await getAppUser(fbUser.uid);
      if (existing != null) {
        if (existing.isElder) {
          await _auth.signOut();
          throw const ServiceException(
              'wrong-role', 'Bu hesap bir yaşlı hesabı. "Yaşlıyım" ile girin.');
        }
        return existing;
      }
      final user = AppUser(
        uid: fbUser.uid,
        role: UserRole.family,
        displayName: fbUser.displayName ?? fbUser.email ?? '',
        email: fbUser.email,
      );
      await _userDoc(fbUser.uid).set(user.toMap());
      return user;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Şifre sıfırlama e-postası gönderir.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // --------------------------------------------------------------- Yaşlı

  /// Yaşlının telefonunu davet koduyla bağlar.
  ///
  /// Kod önce kontrol edilir; geçerliyse anonim giriş yapılır ve telefon
  /// aileye bağlanır. Bağlama başarısız olursa açılan anonim hesap silinir.
  Future<(AppUser, Family)> signInElderWithCode(String code) async {
    // Kod kontrolü için de oturum gerekir (kurallar okumayı girişe bağlar).
    final createdAnon = _auth.currentUser == null;
    try {
      if (createdAnon) await _auth.signInAnonymously();
      final uid = _auth.currentUser!.uid;
      final family = await _families.joinAsElder(uid: uid, code: code);
      final user = AppUser(
        uid: uid,
        role: UserRole.elder,
        displayName: family.elderName,
        familyIds: [family.id],
      );
      return (user, family);
    } catch (e) {
      if (createdAnon) await _discardAnonymousUser();
      throw ServiceException.from(e);
    }
  }

  // ---------------------------------------------------------------- Çıkış

  /// Oturumu kapatır.
  ///
  /// Dikkat: Yaşlının anonim hesabından çıkış yapılırsa aynı hesaba geri
  /// dönülemez; telefonu tekrar bağlamak için yeni davet kodu gerekir.
  Future<void> signOut() => _auth.signOut();

  Future<void> _discardAnonymousUser() async {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) return;
    try {
      await user.delete();
    } catch (_) {
      // Silinemese bile oturum aşağıda kapatılır.
    }
    if (_auth.currentUser != null) await _auth.signOut();
  }
}
