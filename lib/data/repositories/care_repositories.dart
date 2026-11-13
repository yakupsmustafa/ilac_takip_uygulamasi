import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/service_exception.dart';
import 'family_paths.dart';

/// Acil durum kişileri (DATA_MODEL.md 3.6). Hikmet'in acil durum ekranı için.
class EmergencyContactsRepository {
  EmergencyContactsRepository({FirebaseFirestore? firestore})
      : _paths = FamilyPaths(firestore ?? FirebaseFirestore.instance);

  final FamilyPaths _paths;

  /// Öncelikli kişi en üstte, sonra ada göre.
  Stream<List<EmergencyContact>> watchContacts(String familyId) =>
      _paths.emergencyContacts(familyId).snapshots().map((q) => q.docs
          .map((d) => EmergencyContact.fromMap(d.id, d.data()))
          .toList()
        ..sort((a, b) {
          if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }));

  /// Yeni kişi ekler. [contact] öncelikliyse diğerlerinin önceliği kalkar.
  Future<String> addContact(String familyId, EmergencyContact contact) async {
    try {
      final ref = _paths.emergencyContacts(familyId).doc();
      final batch = _paths.db.batch()
        ..set(ref, contact.toMap());
      if (contact.isPrimary) await _clearOtherPrimaries(familyId, batch, ref.id);
      await batch.commit();
      return ref.id;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<void> updateContact(String familyId, EmergencyContact contact) async {
    if (contact.id.isEmpty) throw ArgumentError('Kişinin id değeri boş olamaz');
    try {
      final ref = _paths.emergencyContacts(familyId).doc(contact.id);
      final batch = _paths.db.batch()
        ..update(ref, forUpdate(contact.toMap(), touchUpdatedAt: false));
      if (contact.isPrimary) {
        await _clearOtherPrimaries(familyId, batch, contact.id);
      }
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Bu kişiyi öncelikli yapar (diğerlerinin önceliği kalkar).
  Future<void> setPrimary(String familyId, String contactId) async {
    try {
      final batch = _paths.db.batch()
        ..update(_paths.emergencyContacts(familyId).doc(contactId),
            {'isPrimary': true});
      await _clearOtherPrimaries(familyId, batch, contactId);
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<void> deleteContact(String familyId, String contactId) async {
    try {
      await _paths.emergencyContacts(familyId).doc(contactId).delete();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<void> _clearOtherPrimaries(
      String familyId, WriteBatch batch, String keepId) async {
    final q = await _paths
        .emergencyContacts(familyId)
        .where('isPrimary', isEqualTo: true)
        .get();
    for (final d in q.docs) {
      if (d.id != keepId) batch.update(d.reference, {'isPrimary': false});
    }
  }
}

/// Sağlık ölçümleri (DATA_MODEL.md 3.7). Hikmet'in sağlık takibi ekranı için.
class HealthRecordsRepository {
  HealthRecordsRepository({FirebaseFirestore? firestore})
      : _paths = FamilyPaths(firestore ?? FirebaseFirestore.instance);

  final FamilyPaths _paths;

  /// En yeni ölçüm en üstte; [limit] kadar.
  Stream<List<HealthRecord>> watchRecords(String familyId, {int limit = 50}) =>
      _paths
          .healthRecords(familyId)
          .orderBy('measuredAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((q) =>
              q.docs.map((d) => HealthRecord.fromMap(d.id, d.data())).toList());

  /// En son ölçüm (ana ekrandaki "Son tansiyon: 120/80" için).
  Stream<HealthRecord?> watchLatest(String familyId) =>
      watchRecords(familyId, limit: 1).map((l) => l.isEmpty ? null : l.first);

  Future<String> addRecord(String familyId, HealthRecord record) async {
    try {
      final ref = _paths.healthRecords(familyId).doc();
      await ref.set(record.toMap());
      return ref.id;
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<void> deleteRecord(String familyId, String recordId) async {
    try {
      await _paths.healthRecords(familyId).doc(recordId).delete();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }
}
