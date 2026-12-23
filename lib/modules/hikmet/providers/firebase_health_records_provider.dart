import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/health_record.dart';
import '../../../data/repositories/care_repositories.dart';
import 'elder_session_provider.dart';

final firebaseHealthRecordsProvider =
    StreamProvider.autoDispose<List<HealthRecord>>(
  (ref) {
    final familyId = ref.watch(elderFamilyIdProvider);

    if (familyId.trim().isEmpty) {
      throw StateError('Aile kimligi bos olamaz.');
    }

    return HealthRecordsRepository().watchRecords(familyId);
  },
  dependencies: [elderFamilyIdProvider],
);
