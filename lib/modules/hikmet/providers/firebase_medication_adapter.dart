import '../../../data/models/models.dart';
import '../../../data/repositories/intake_repository.dart';
import '../models/medication_reminder.dart';

class FirebaseMedicationAdapter {
  static MedicationReminder fromDose(DoseItem dose) {
    final med = dose.medication;
    final schedule = dose.schedule;

    DateTime? expiryDate;

    if (med.expiryMonth != null) {
      final parts = med.expiryMonth!.split('-');
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);

      if (year != null && month != null) {
        expiryDate = DateTime(year, month + 1, 0);
      }
    }

    return MedicationReminder(
      id: IntakeLog.docIdFor(schedule.id, dose.dayKey),
      name: med.displayName,
      purpose: med.purpose ?? 'Belirtilmedi',
      dosage: med.dosage ?? 'Belirtilmedi',
      hour: schedule.hour,
      minute: schedule.minute,
      timeSlot: schedule.timeSlot.label,
      mealRelation: med.mealRelation?.label ?? 'Belirtilmedi',
      colorTag: med.colorTag?.label ?? 'Belirtilmedi',
      pillShape: med.pillShape?.label ?? 'Belirtilmedi',
      visualDescription: med.visualDescription ?? 'Belirtilmedi',
      expiryDate: expiryDate,
      doseStatus: dose.status.name,
      isTaken: dose.status == DoseStatus.taken,
      takenAt: dose.status == DoseStatus.taken ? dose.log?.takenAt : null,
      notifyFamilyOnTaken: med.notifyFamilyOnTaken,
      note: med.note,
    );
  }
}
