import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/medication_reminder.dart';
import '../core/services/storage_service.dart';
import '../core/services/notification_service.dart';

final medicationProvider =
    StateNotifierProvider<MedicationNotifier, List<MedicationReminder>>((ref) {
  final storage = StorageService();
  final notification = NotificationService();
  return MedicationNotifier(storage, notification);
});

class MedicationNotifier extends StateNotifier<List<MedicationReminder>> {
  final StorageService _storage;
  final NotificationService _notification;

  MedicationNotifier(this._storage, this._notification) : super([]) {
    _load();
  }

  void _load() {
    final list = _storage.loadMedications();
    state = list;
    // Uygulama açılışında tüm hatırlatıcıların bildirimlerini yerel olarak güvenceye al
    _rescheduleAll(list);
  }

  Future<void> _rescheduleAll(List<MedicationReminder> list) async {
    for (final med in list) {
      await _notification.scheduleMedicationNotification(med);
    }
  }

  /// Yeni ilaç hatırlatıcısı ekle ve cihaza yerel internetsiz bildirim kur
  Future<void> addMedication(MedicationReminder reminder) async {
    final updated = [...state, reminder];
    state = updated;
    await _storage.saveMedications(updated);
    // İnternetsiz yerel zamanlanmış bildirim planla
    await _notification.scheduleMedicationNotification(reminder);
  }

  /// İlaç hatırlatıcısını güncelle
  Future<void> updateMedication(MedicationReminder updatedReminder) async {
    final updated = state.map((m) {
      return m.id == updatedReminder.id ? updatedReminder : m;
    }).toList();
    state = updated;
    await _storage.saveMedications(updated);
    // Bildirimi yenile
    await _notification.scheduleMedicationNotification(updatedReminder);
  }

  /// İlacı sil
  Future<void> deleteMedication(String id) async {
    final updated = state.where((m) => m.id != id).toList();
    state = updated;
    await _storage.saveMedications(updated);
    await _notification.cancelNotification(id);
  }

  /// "İlacı İçtim" durumunu tersine çevir
  Future<void> toggleTaken(String id) async {
    final updated = state.map((m) {
      if (m.id == id) {
        return m.copyWith(isTaken: !m.isTaken);
      }
      return m;
    }).toList();
    state = updated;
    await _storage.saveMedications(updated);
  }

  /// Yeni gün başladığında "alındı" durumlarını sıfırla
  Future<void> resetDailyTaken() async {
    final updated = state.map((m) => m.copyWith(isTaken: false)).toList();
    state = updated;
    await _storage.saveMedications(updated);
  }
}

