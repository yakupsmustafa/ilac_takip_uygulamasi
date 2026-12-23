import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/medication_reminder.dart';
import 'firebase_daily_doses_provider.dart';
import 'firebase_medication_adapter.dart';

final firebaseMedicationsProvider =
    Provider.autoDispose<AsyncValue<List<MedicationReminder>>>(
  (ref) {
    final doses = ref.watch(firebaseDailyDosesProvider);

    return doses.whenData(
      (items) => items
          .map(FirebaseMedicationAdapter.fromDose)
          .toList(),
    );
  },
  dependencies: [firebaseDailyDosesProvider],
);
