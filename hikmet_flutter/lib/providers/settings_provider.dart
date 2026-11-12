import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_settings.dart';
import '../core/services/storage_service.dart';

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  final storage = StorageService();
  return SettingsNotifier(storage);
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  final StorageService _storage;

  SettingsNotifier(this._storage) : super(const AppSettings()) {
    _load();
  }

  void _load() {
    state = _storage.loadSettings();
  }

  Future<void> setFontSize(FontSizeLevel level) async {
    state = state.copyWith(fontSizeLevel: level);
    await _storage.saveSettings(state);
  }

  Future<void> toggleHighContrast() async {
    state = state.copyWith(isHighContrast: !state.isHighContrast);
    await _storage.saveSettings(state);
  }

  Future<void> setHighContrast(bool enabled) async {
    state = state.copyWith(isHighContrast: enabled);
    await _storage.saveSettings(state);
  }

  Future<void> toggleTts() async {
    state = state.copyWith(isTtsEnabled: !state.isTtsEnabled);
    await _storage.saveSettings(state);
  }
}

