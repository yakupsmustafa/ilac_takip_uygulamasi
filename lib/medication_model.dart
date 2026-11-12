import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class UsageLog {
  final String id;
  final String medicationId;
  final String medicationName;
  final String scheduledTime;
  final String actionTime;
  final bool isTaken;
  final int timestamp;

  UsageLog({
    required this.id,
    required this.medicationId,
    required this.medicationName,
    required this.scheduledTime,
    required this.actionTime,
    required this.isTaken,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'medicationId': medicationId,
      'medicationName': medicationName,
      'scheduledTime': scheduledTime,
      'actionTime': actionTime,
      'isTaken': isTaken,
      'timestamp': timestamp,
    };
  }

  factory UsageLog.fromMap(Map<String, dynamic> map) {
    return UsageLog(
      id: map['id'] ?? '',
      medicationId: map['medicationId'] ?? '',
      medicationName: map['medicationName'] ?? '',
      scheduledTime: map['scheduledTime'] ?? '',
      actionTime: map['actionTime'] ?? '',
      isTaken: map['isTaken'] ?? false,
      timestamp: map['timestamp'] ?? 0,
    );
  }
}

class Medication {
  final String id;
  final String officialName;
  final String customName;
  final String usageNote;
  final List<String> times;
  final String expiryDate;
  final String? imageBase64;
  final bool isTakenToday;
  final List<UsageLog> history;

  Medication({
    required this.id,
    required this.officialName,
    required this.customName,
    required this.usageNote,
    required this.times,
    this.expiryDate = '12/2027',
    this.imageBase64,
    this.isTakenToday = false,
    this.history = const [],
  });

  Uint8List? get imageBytes {
    if (imageBase64 == null || imageBase64!.isEmpty) return null;
    try {
      return base64Decode(imageBase64!);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'officialName': officialName,
      'customName': customName,
      'usageNote': usageNote,
      'times': times,
      'expiryDate': expiryDate,
      'imageBase64': imageBase64,
      'isTakenToday': isTakenToday,
      'history': history.map((h) => h.toMap()).toList(),
      'createdAt': DateTime.now().toIso8601String(),
    };
  }

  factory Medication.fromMap(Map<String, dynamic> map, String documentId) {
    var historyList = (map['history'] as List<dynamic>? ?? [])
        .map((item) => UsageLog.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    return Medication(
      id: documentId,
      officialName: map['officialName'] ?? '',
      customName: map['customName'] ?? '',
      usageNote: map['usageNote'] ?? 'Tok Karnına',
      times: List<String>.from(map['times'] ?? []),
      expiryDate: map['expiryDate'] ?? '12/2027',
      imageBase64: map['imageBase64'],
      isTakenToday: map['isTakenToday'] ?? false,
      history: historyList,
    );
  }
}

class MedicationRepository {
  static final MedicationRepository instance = MedicationRepository._internal();
  MedicationRepository._internal() {
    _streamController.add(_localMedications);
  }

  final StreamController<List<Medication>> _streamController =
      StreamController<List<Medication>>.broadcast();

  
  final List<Medication> _localMedications = [];

  bool get isFirebaseInitialized => Firebase.apps.isNotEmpty;

  Stream<List<Medication>> getMedicationsStream() {
    if (isFirebaseInitialized) {
      return FirebaseFirestore.instance
          .collection('medications')
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => Medication.fromMap(doc.data(), doc.id))
              .toList());
    } else {
      Future.microtask(
          () => _streamController.add(List.from(_localMedications)));
      return _streamController.stream;
    }
  }

  Future<void> addOrUpdateMedication(Medication medication,
      {bool isEdit = false}) async {
    if (isFirebaseInitialized) {
      if (isEdit) {
        await FirebaseFirestore.instance
            .collection('medications')
            .doc(medication.id)
            .update(medication.toMap());
      } else {
        await FirebaseFirestore.instance
            .collection('medications')
            .add(medication.toMap());
      }
    } else {
      if (isEdit) {
        final index =
            _localMedications.indexWhere((m) => m.id == medication.id);
        if (index != -1) {
          _localMedications[index] = medication;
        }
      } else {
        _localMedications.insert(0, medication);
      }
      _streamController.add(List.from(_localMedications));
    }
  }

  Future<void> toggleMedicationTaken(String medicationId) async {
    final now = DateTime.now();
    final formattedNow =
        'Bugün ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    if (isFirebaseInitialized) {
      final docRef = FirebaseFirestore.instance
          .collection('medications')
          .doc(medicationId);
      final doc = await docRef.get();
      if (doc.exists && doc.data() != null) {
        final med = Medication.fromMap(doc.data()!, doc.id);
        final newStatus = !med.isTakenToday;

        final updatedHistory = List<UsageLog>.from(med.history);
        if (updatedHistory.isNotEmpty &&
            updatedHistory.first.actionTime.startsWith('Bugün')) {
          updatedHistory[0] = UsageLog(
            id: updatedHistory.first.id,
            medicationId: med.id,
            medicationName: med.customName,
            scheduledTime: med.times.isNotEmpty ? med.times.first : '--:--',
            actionTime:
                newStatus ? formattedNow : '$formattedNow (Beklemeye Alındı)',
            isTaken: newStatus,
            timestamp: now.millisecondsSinceEpoch,
          );
        } else {
          updatedHistory.insert(
            0,
            UsageLog(
              id: now.millisecondsSinceEpoch.toString(),
              medicationId: med.id,
              medicationName: med.customName,
              scheduledTime: med.times.isNotEmpty ? med.times.first : '--:--',
              actionTime: formattedNow,
              isTaken: newStatus,
              timestamp: now.millisecondsSinceEpoch,
            ),
          );
        }

        await docRef.update({
          'isTakenToday': newStatus,
          'history': updatedHistory.map((e) => e.toMap()).toList(),
        });
      }
    } else {
      final index = _localMedications.indexWhere((m) => m.id == medicationId);
      if (index != -1) {
        final old = _localMedications[index];
        final newStatus = !old.isTakenToday;

        final updatedHistory = List<UsageLog>.from(old.history);
        if (updatedHistory.isNotEmpty &&
            updatedHistory.first.actionTime.startsWith('Bugün')) {
          updatedHistory[0] = UsageLog(
            id: updatedHistory.first.id,
            medicationId: old.id,
            medicationName: old.customName,
            scheduledTime: old.times.isNotEmpty ? old.times.first : '--:--',
            actionTime:
                newStatus ? formattedNow : '$formattedNow (Beklemeye Alındı)',
            isTaken: newStatus,
            timestamp: now.millisecondsSinceEpoch,
          );
        } else {
          updatedHistory.insert(
            0,
            UsageLog(
              id: now.millisecondsSinceEpoch.toString(),
              medicationId: old.id,
              medicationName: old.customName,
              scheduledTime: old.times.isNotEmpty ? old.times.first : '--:--',
              actionTime: formattedNow,
              isTaken: newStatus,
              timestamp: now.millisecondsSinceEpoch,
            ),
          );
        }

        _localMedications[index] = Medication(
          id: old.id,
          officialName: old.officialName,
          customName: old.customName,
          usageNote: old.usageNote,
          times: old.times,
          expiryDate: old.expiryDate,
          imageBase64: old.imageBase64,
          isTakenToday: newStatus,
          history: updatedHistory,
        );
        _streamController.add(List.from(_localMedications));
      }
    }
  }

  Future<void> deleteMedication(String medicationId) async {
    if (isFirebaseInitialized) {
      await FirebaseFirestore.instance
          .collection('medications')
          .doc(medicationId)
          .delete();
    } else {
      _localMedications.removeWhere((m) => m.id == medicationId);
      _streamController.add(List.from(_localMedications));
    }
  }
}