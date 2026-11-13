import 'package:cloud_firestore/cloud_firestore.dart';

/// Bir ailenin alt koleksiyonlarına giden yollar (DATA_MODEL.md bölüm 2).
class FamilyPaths {
  const FamilyPaths(this.db);

  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> family(String familyId) =>
      db.collection('families').doc(familyId);

  CollectionReference<Map<String, dynamic>> medications(String familyId) =>
      family(familyId).collection('medications');

  CollectionReference<Map<String, dynamic>> medicationPhotos(String familyId) =>
      family(familyId).collection('medicationPhotos');

  CollectionReference<Map<String, dynamic>> schedules(String familyId) =>
      family(familyId).collection('schedules');

  CollectionReference<Map<String, dynamic>> intakeLogs(String familyId) =>
      family(familyId).collection('intakeLogs');

  CollectionReference<Map<String, dynamic>> emergencyContacts(String familyId) =>
      family(familyId).collection('emergencyContacts');

  CollectionReference<Map<String, dynamic>> healthRecords(String familyId) =>
      family(familyId).collection('healthRecords');
}

/// Güncellemede değiştirilmemesi gereken alanları çıkarır ve
/// `updatedAt`'i sunucu saatiyle yazar.
Map<String, dynamic> forUpdate(Map<String, dynamic> map,
    {bool touchUpdatedAt = true}) {
  final m = Map<String, dynamic>.from(map)
    ..remove('createdAt')
    ..remove('createdBy');
  if (touchUpdatedAt) m['updatedAt'] = FieldValue.serverTimestamp();
  return m;
}
