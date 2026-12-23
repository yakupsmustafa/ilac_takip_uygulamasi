import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/medications_repository.dart';
import 'elder_session_provider.dart';
import 'firebase_daily_doses_provider.dart';

final firebaseDeactivateMedicationProvider =
    Provider<Future<void> Function(String)>((ref) {
  final familyId = ref.watch(elderFamilyIdProvider);

  return (String doseId) async {
    final doses = ref.read(firebaseDailyDosesProvider).requireValue;

    final dose = doses.firstWhere(
      (item) =>
          IntakeLog.docIdFor(item.schedule.id, item.dayKey) == doseId,
      orElse: () => throw StateError('Ilac bulunamadi.'),
    );

    await MedicationsRepository().deactivateMedication(
      familyId,
      dose.medication.id,
    );
  };
}, dependencies: [
  elderFamilyIdProvider,
  firebaseDailyDosesProvider,
]);
