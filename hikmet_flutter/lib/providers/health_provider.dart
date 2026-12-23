import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/health_record.dart';
import '../core/services/storage_service.dart';

final healthProvider =
    StateNotifierProvider<HealthNotifier, List<HealthRecord>>((ref) {
  final storage = StorageService();
  return HealthNotifier(storage);
});

class HealthNotifier extends StateNotifier<List<HealthRecord>> {
  final StorageService _storage;

  HealthNotifier(this._storage) : super([]) {
    _load();
  }

  void _load() {
    state = _storage.loadHealthRecords();
  }

  Future<void> addRecord(HealthRecord record) async {
    // En yeni kayıt en başta olacak şekilde ekle
    final updated = [record, ...state];
    state = updated;
    await _storage.saveHealthRecords(updated);
  }

  Future<void> deleteRecord(String id) async {
    final updated = state.where((r) => r.id != id).toList();
    state = updated;
    await _storage.saveHealthRecords(updated);
  }

  HealthRecord? get latestRecord => state.isNotEmpty ? state.first : null;
}

