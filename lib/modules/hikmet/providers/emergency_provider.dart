import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';

import '../models/emergency_contact.dart';
import '../core/services/storage_service.dart';

Future<void> openSmsDraft(BuildContext context, Uri uri) async {
  try {
    if (await canLaunchUrl(uri) && await launchUrl(uri)) return;
  } catch (_) {
    // Platform hatası da aşağıdaki uyarıda gösterilir.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SMS taslağı açılamadı. Mesaj gönderilmedi.'),
      ),
    );
  }
}

final emergencyProvider =
    StateNotifierProvider<EmergencyNotifier, List<EmergencyContact>>((ref) {
      final storage = StorageService();
      return EmergencyNotifier(storage);
    });

class EmergencyNotifier extends StateNotifier<List<EmergencyContact>> {
  final StorageService _storage;

  EmergencyNotifier(this._storage) : super([]) {
    _load();
  }

  void _load() {
    state = _storage.loadEmergencyContacts();
  }

  Future<void> addContact(EmergencyContact contact) async {
    final updated = [...state, contact];
    state = updated;
    await _storage.saveEmergencyContacts(updated);
  }

  Future<void> removeContact(String id) async {
    final updated = state.where((c) => c.id != id).toList();
    state = updated;
    await _storage.saveEmergencyContacts(updated);
  }

  /// Telefon aramasını başlat
  Future<bool> makeCall(String phoneNumber) async {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'\s+'), '');
    final Uri callUri = Uri(scheme: 'tel', path: cleanNumber);
    try {
      if (await canLaunchUrl(callUri)) {
        return await launchUrl(callUri);
      }
    } catch (_) {}
    return false;
  }

  /// 112 Acil Ambulans Servisini Doğrudan Ara
  Future<bool> call112() async {
    return await makeCall('112');
  }
}
