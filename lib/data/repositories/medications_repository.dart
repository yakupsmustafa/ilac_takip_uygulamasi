import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/service_exception.dart';
import 'family_paths.dart';

/// İlaç kartları ve ilaç saatleri (DATA_MODEL.md 3.3, 3.4).
///
/// Ekranlar Firestore'a doğrudan değil bu sınıf üzerinden erişir:
/// ```dart
/// final repo = MedicationsRepository();
/// repo.watchMedications(familyId);             // canlı liste
/// await repo.saveWithTimes(familyId, med, ['08:00', '20:00'], uid: uid);
/// ```
class MedicationsRepository {
  MedicationsRepository({FirebaseFirestore? firestore})
      : _paths = FamilyPaths(firestore ?? FirebaseFirestore.instance);

  final FamilyPaths _paths;

  FirebaseFirestore get _db => _paths.db;

  // ---------------------------------------------------------------- Okuma

  /// Ailenin ilaçlarını canlı dinler (varsayılan: sadece aktif olanlar),
  /// ada göre sıralı.
  Stream<List<Medication>> watchMedications(String familyId,
      {bool includeInactive = false}) {
    return _paths.medications(familyId).snapshots().map((q) {
      final list = q.docs
          .map((d) => Medication.fromMap(d.id, d.data()))
          .where((m) => includeInactive || m.active)
          .toList()
        ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return list;
    });
  }

  Future<Medication?> getMedication(String familyId, String medicationId) async {
    try {
      final s = await _paths.medications(familyId).doc(medicationId).get();
      return s.exists ? Medication.fromMap(s.id, s.data()!) : null;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Ailenin ilaç saatlerini canlı dinler (varsayılan: sadece aktif olanlar),
  /// saate göre sıralı.
  Stream<List<MedicationSchedule>> watchSchedules(String familyId,
      {bool includeInactive = false}) {
    return _paths.schedules(familyId).snapshots().map((q) => q.docs
        .map((d) => MedicationSchedule.fromMap(d.id, d.data()))
        .where((s) => includeInactive || s.active)
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time)));
  }

  /// Bir ilacın aktif saatleri.
  Future<List<MedicationSchedule>> getSchedulesOf(
      String familyId, String medicationId) async {
    try {
      final q = await _paths
          .schedules(familyId)
          .where('medicationId', isEqualTo: medicationId)
          .get();
      return q.docs
          .map((d) => MedicationSchedule.fromMap(d.id, d.data()))
          .where((s) => s.active)
          .toList()
        ..sort((a, b) => a.time.compareTo(b.time));
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // ---------------------------------------------------------------- Yazma

  /// Yeni ilaç ekler, yeni kimliği döndürür.
  Future<String> addMedication(String familyId, Medication medication,
      {required String uid}) async {
    try {
      final ref = _paths.medications(familyId).doc();
      await ref.set(_newMedicationMap(medication, uid));
      return ref.id;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Var olan ilacı günceller (`createdAt`/`createdBy` korunur).
  Future<void> updateMedication(String familyId, Medication medication) async {
    if (medication.id.isEmpty) {
      throw ArgumentError('Güncellenecek ilacın id değeri boş olamaz');
    }
    try {
      await _paths
          .medications(familyId)
          .doc(medication.id)
          .update(forUpdate(medication.toMap()));
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// İlacı ve saatlerini **tek işlemde** kaydeder.
  ///
  /// - [medication] `id` boşsa yeni ilaç oluşturulur, doluysa güncellenir.
  /// - [times]: `"HH:mm"` listesi. Listede olup kaydı olmayan saatler
  ///   eklenir; kaydı olup listede olmayan saatler **pasifleştirilir**
  ///   (yaşlı da kullanabilsin diye silinmez). Tekrar edenler bir kez sayılır.
  ///
  /// Kaydedilen ilacın kimliğini döndürür.
  Future<String> saveWithTimes(
    String familyId,
    Medication medication,
    List<String> times, {
    required String uid,
    List<int> daysOfWeek = const [],
    DateTime? startDate,
  }) async {
    final wanted = times.toSet().toList()..sort();
    final invalid = wanted.where((t) => !Formats.isTime(t)).toList();
    if (invalid.isNotEmpty) {
      throw ServiceException('invalid-time', 'Geçersiz saat: ${invalid.join(', ')}');
    }
    if (wanted.isEmpty) {
      throw const ServiceException('no-time', 'En az bir ilaç saati ekleyin.');
    }
    try {
      final isNew = medication.id.isEmpty;
      final medRef = isNew
          ? _paths.medications(familyId).doc()
          : _paths.medications(familyId).doc(medication.id);
      final existing = isNew
          ? <MedicationSchedule>[]
          : await getSchedulesOf(familyId, medication.id);

      final batch = _db.batch();
      if (isNew) {
        batch.set(medRef, _newMedicationMap(medication, uid));
      } else {
        batch.update(medRef, forUpdate(medication.toMap()));
      }

      final existingTimes = {for (final s in existing) s.time: s};
      for (final s in existing) {
        if (!wanted.contains(s.time)) {
          batch.update(_paths.schedules(familyId).doc(s.id), {'active': false});
        }
      }
      for (final t in wanted) {
        if (existingTimes.containsKey(t)) continue;
        final schedule = MedicationSchedule.create(
          medicationId: medRef.id,
          time: t,
          startDate: startDate,
          daysOfWeek: daysOfWeek,
        );
        batch.set(_paths.schedules(familyId).doc(), schedule.toMap());
      }
      await batch.commit();
      return medRef.id;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// İlacı kullanımdan kaldırır: ilaç ve saatleri pasifleşir, geçmiş kalır.
  /// Yaşlının "sil" düğmesi bunu kullanmalıdır.
  Future<void> deactivateMedication(String familyId, String medicationId) async {
    try {
      final schedules = await getSchedulesOf(familyId, medicationId);
      final batch = _db.batch()
        ..update(_paths.medications(familyId).doc(medicationId), {
          'active': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      for (final s in schedules) {
        batch.update(_paths.schedules(familyId).doc(s.id), {'active': false});
      }
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// İlacı ve bütün saatlerini kalıcı olarak siler (sadece aile üyesi).
  /// Alım geçmişi silinmez; kayıtlardaki `medicationName` sayesinde görünür.
  Future<void> deleteMedication(String familyId, String medicationId) async {
    try {
      final q = await _paths
          .schedules(familyId)
          .where('medicationId', isEqualTo: medicationId)
          .get();
      final batch = _db.batch();
      for (final d in q.docs) {
        batch.delete(d.reference);
      }
      batch.delete(_paths.medications(familyId).doc(medicationId));
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// İlacın fotoğraf yolunu günceller (8. adımda PhotoService kullanır).
  Future<void> setPhotoPath(
      String familyId, String medicationId, String? photoPath) async {
    try {
      await _paths.medications(familyId).doc(medicationId).update({
        'photoPath': photoPath,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Map<String, dynamic> _newMedicationMap(Medication m, String uid) =>
      m.copyWith(createdBy: uid, active: true).toMap()
        ..['createdAt'] = FieldValue.serverTimestamp()
        ..['updatedAt'] = FieldValue.serverTimestamp();
}
