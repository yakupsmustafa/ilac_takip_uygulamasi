import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/intake_repository.dart';
import 'elder_session_provider.dart';
import 'firebase_daily_doses_provider.dart';
import 'firebase_medication_adapter.dart';

final firebaseMarkTakenProvider =
    Provider<Future<void> Function(String)>((ref) {
  final familyId = ref.watch(elderFamilyIdProvider);
  final uid = ref.watch(elderUidProvider);

  final processingDoses = <String>{};

  return (String doseId) async {
    if (familyId.trim().isEmpty || uid.trim().isEmpty) {
      throw StateError('Oturum bilgileri eksik.');
    }

    if (!processingDoses.add(doseId)) {
      throw StateError('Bu doz için kayıt işlemi devam ediyor.');
    }

    try {
      final dosesAsync = ref.read(firebaseDailyDosesProvider);

      if (dosesAsync.isLoading || dosesAsync.hasError) {
        throw StateError('İlaç bilgileri şu anda kullanılamıyor.');
      }

      final doses = dosesAsync.requireValue;

      final dose = doses.firstWhere(
        (item) =>
            IntakeLog.docIdFor(item.schedule.id, item.dayKey) == doseId,
        orElse: () => throw StateError('İlaç dozu bulunamadı.'),
      );

      final now = DateTime.now();
      final scheduledAt = dose.scheduledAt;

      if (scheduledAt.year != now.year ||
          scheduledAt.month != now.month ||
          scheduledAt.day != now.day) {
        throw StateError('Bu doz bugüne ait değil.');
      }

      if (dose.status == DoseStatus.taken) {
        throw StateError('Bu doz zaten alındı olarak kaydedilmiş.');
      }

      if (dose.status == DoseStatus.skipped) {
        throw StateError('Atlanmış doz normal yöntemle kaydedilemez.');
      }

      final reminder = FirebaseMedicationAdapter.fromDose(dose);

      if (reminder.isExpired) {
        throw StateError('İlacın son kullanma tarihi geçmiş.');
      }

      await IntakeRepository().markTaken(
        familyId,
        medication: dose.medication,
        schedule: dose.schedule,
        day: dose.scheduledAt,
        uid: uid,
        source: IntakeSource.elder,
      );
    } finally {
      processingDoses.remove(doseId);
    }
  };
}, dependencies: [
  elderFamilyIdProvider,
  elderUidProvider,
  firebaseDailyDosesProvider,
]);
