import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/medications_repository.dart';
import '../models/medication_reminder.dart';
import 'elder_session_provider.dart';

T? findEnum<T extends CodedEnum>(List<T> values, String label) {
  for (final value in values) {
    if (value.label == label || value.code == label) {
      return value;
    }
  }
  return null;
}

final firebaseAddMedicationProvider =
    Provider<Future<void> Function(MedicationReminder)>((ref) {
  final familyId = ref.watch(elderFamilyIdProvider);
  final uid = ref.watch(elderUidProvider);

  return (MedicationReminder reminder) async {
    final expiry = reminder.expiryDate;

    final medication = Medication(
      id: '',
      customName: reminder.name.trim(),
      purpose: reminder.purpose,
      dosage: reminder.dosage,
      mealRelation: findEnum(
        MealRelation.values,
        reminder.mealRelation,
      ),
      colorTag: findEnum(
        ColorTag.values,
        reminder.colorTag,
      ),
      pillShape: reminder.pillShape == 'Yuvarlak Tablet'
          ? PillShape.yuvarlak
          : findEnum(PillShape.values, reminder.pillShape),
      visualDescription: reminder.visualDescription,
      expiryMonth: expiry == null
          ? null
          : '${expiry.year}-${expiry.month.toString().padLeft(2, '0')}',
      notifyFamilyOnTaken: reminder.notifyFamilyOnTaken,
      note: reminder.note,
      active: true,
      createdBy: uid,
    );

    await MedicationsRepository().saveWithTimes(
      familyId,
      medication,
      [reminder.formattedTime],
      uid: uid,
    );
  };
}, dependencies: [
  elderFamilyIdProvider,
  elderUidProvider,
]);
