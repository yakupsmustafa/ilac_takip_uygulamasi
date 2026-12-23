import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/health_record.dart';
import '../../../data/repositories/care_repositories.dart';
import 'elder_session_provider.dart';

final firebaseAddHealthRecordProvider =
    Provider<Future<void> Function(HealthRecord)>((ref) {
  final familyId = ref.watch(elderFamilyIdProvider);
  final uid = ref.watch(elderUidProvider);

  return (HealthRecord record) async {
    if (familyId.trim().isEmpty || uid.trim().isEmpty) {
      throw StateError('Oturum bilgileri eksik.');
    }

    final firebaseRecord = HealthRecord(
      id: '',
      measuredAt: record.measuredAt,
      recordedBy: uid,
      systolic: record.systolic,
      diastolic: record.diastolic,
      pulse: record.pulse,
      bloodSugar: record.bloodSugar,
      note: record.note,
    );

    await HealthRecordsRepository().addRecord(
      familyId,
      firebaseRecord,
    );
  };
}, dependencies: [
  elderFamilyIdProvider,
  elderUidProvider,
]);
