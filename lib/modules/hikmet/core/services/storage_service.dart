import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/medication_reminder.dart';
import '../../models/emergency_contact.dart';
import '../../models/health_record.dart';
import '../../models/app_settings.dart';

/// Yerel Çevrimdışı Depolama Servisi (SharedPreferences)
/// Yaşlı bireyin ilaç karışıklığını önlemek üzere görsel kimlik, vakit ve aile takip verilerini saklar.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  static const String _keyMedications = 'hikmet_medications';
  static const String _keyEmergencyContacts = 'hikmet_emergency_contacts';
  static const String _keyHealthRecords = 'hikmet_health_records';
  static const String _keySettings = 'hikmet_settings';

  late SharedPreferences _prefs;
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _prefs = await SharedPreferences.getInstance();
    _isInitialized = true;

  }

  // --- İLAÇLAR ---
  Future<void> saveMedications(List<MedicationReminder> meds) async {
    final list = meds.map((m) => m.toJson()).toList();
    await _prefs.setString(_keyMedications, jsonEncode(list));
  }

  List<MedicationReminder> loadMedications() {
    final raw = _prefs.getString(_keyMedications);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.map((e) => MedicationReminder.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  // --- ACİL KİŞİLER ---
  Future<void> saveEmergencyContacts(List<EmergencyContact> contacts) async {
    final list = contacts.map((c) => c.toJson()).toList();
    await _prefs.setString(_keyEmergencyContacts, jsonEncode(list));
  }

  List<EmergencyContact> loadEmergencyContacts() {
    final raw = _prefs.getString(_keyEmergencyContacts);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  // --- SAĞLIK KAYITLARI ---
  Future<void> saveHealthRecords(List<HealthRecord> records) async {
    final list = records.map((r) => r.toJson()).toList();
    await _prefs.setString(_keyHealthRecords, jsonEncode(list));
  }

  List<HealthRecord> loadHealthRecords() {
    final raw = _prefs.getString(_keyHealthRecords);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.map((e) => HealthRecord.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  // --- AYARLAR ---
  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_keySettings, jsonEncode(settings.toJson()));
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_keySettings);
    if (raw == null) return const AppSettings();
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(decoded);
    } catch (_) {
      return const AppSettings();
    }
  }
}
