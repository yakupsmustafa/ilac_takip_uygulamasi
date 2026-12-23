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
    await _seedInitialDataIfEmpty();
  }

  /// İlk kurulumda yaşlı kullanıcının ilaçlarını karıştırmaması için görsel ve açıklamalı örnek veriler
  Future<void> _seedInitialDataIfEmpty() async {
    if (!_prefs.containsKey(_keyMedications)) {
      final initialMeds = [
        MedicationReminder(
          id: 'med_1',
          name: 'Sabah Tansiyon İlacı (Co-Diovan)',
          purpose: 'Tansiyonu Dengelemek İçin',
          dosage: '1 Tablet',
          hour: 8,
          minute: 30,
          timeSlot: 'Sabah',
          mealRelation: 'Aç karnına',
          colorTag: 'Kırmızı',
          pillShape: 'Yuvarlak Tablet',
          visualDescription: 'Kırmızı-beyaz kutudaki küçük pembe hap',
          expiryDate: DateTime.now().add(const Duration(days: 365)),
          isTaken: false,
          notifyFamilyOnTaken: true,
          note: 'Her sabah bir bardak ılık su ile alınacak.',
        ),
        MedicationReminder(
          id: 'med_2',
          name: 'Öğle Mide Koruyucu (Nexium)',
          purpose: 'Mide Yanmasını Önlemek İçin',
          dosage: '1 Kapsül',
          hour: 12,
          minute: 30,
          timeSlot: 'Öğle',
          mealRelation: 'Yemekten 30 dk önce',
          colorTag: 'Sarı',
          pillShape: 'Kapsül',
          visualDescription: 'Sarı kutudaki mor renkli sert kapsül',
          expiryDate: DateTime.now().add(const Duration(days: 200)),
          isTaken: false,
          notifyFamilyOnTaken: true,
          note: 'Öğle yemeğinden yarım saat önce.',
        ),
        MedicationReminder(
          id: 'med_3',
          name: 'Akşam Şeker İlacı (Glifor)',
          purpose: 'Kan Şekerini Düşürmek İçin',
          dosage: '1 Adet',
          hour: 20,
          minute: 0,
          timeSlot: 'Akşam',
          mealRelation: 'Tok karnına',
          colorTag: 'Mavi',
          pillShape: 'Oval Tablet',
          visualDescription: 'Mavi çizgili kutudaki büyük beyaz hap',
          expiryDate: DateTime.now().add(const Duration(days: 150)),
          isTaken: false,
          notifyFamilyOnTaken: true,
          note: 'Akşam yemeğinin hemen ardından.',
        ),
      ];
      await saveMedications(initialMeds);
    }

    if (!_prefs.containsKey(_keyEmergencyContacts)) {
      final initialContacts = [
        const EmergencyContact(
          id: 'contact_1',
          name: 'Ahmet Yılmaz',
          relationship: 'Oğlum (İlaç Takipçim)',
          phoneNumber: '05551234567',
          isPrimary: true,
        ),
        const EmergencyContact(
          id: 'contact_2',
          name: 'Ayşe Kaya',
          relationship: 'Kızım',
          phoneNumber: '05559876543',
          isPrimary: false,
        ),
      ];
      await saveEmergencyContacts(initialContacts);
    }

    if (!_prefs.containsKey(_keyHealthRecords)) {
      final initialRecords = [
        HealthRecord(
          id: 'health_1',
          timestamp: DateTime.now().subtract(const Duration(hours: 3)),
          systolic: 125,
          diastolic: 80,
          pulse: 74,
          bloodSugar: 110,
          note: 'Sabah kahvaltı öncesi ölçüm.',
        ),
      ];
      await saveHealthRecords(initialRecords);
    }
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
