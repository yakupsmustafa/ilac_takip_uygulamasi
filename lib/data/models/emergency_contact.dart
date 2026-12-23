import 'formats.dart';

/// `families/{familyId}/emergencyContacts/{contactId}` — acil durum kişisi
/// (DATA_MODEL.md 3.6). Hikmet'in `EmergencyContact` modeliyle aynı alanlar.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    this.isPrimary = false,
    this.createdAt,
  });

  final String id;
  final String name;

  /// Yakınlık (ör. "Oğlum", "Komşu", "Doktor").
  final String relationship;

  /// Sadece rakamlar (ve başta isteğe bağlı +).
  final String phoneNumber;
  final bool isPrimary;
  final DateTime? createdAt;

  /// Boşluk, tire, parantez gibi karakterleri temizler: "0555 123 45 67" →
  /// "05551234567".
  static String normalizePhone(String raw) {
    final trimmed = raw.trim();
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return trimmed.startsWith('+') ? '+$digits' : digits;
  }

  factory EmergencyContact.fromMap(String id, Map<String, dynamic> map) =>
      EmergencyContact(
        id: id,
        name: (map['name'] as String?) ?? '',
        relationship: (map['relationship'] as String?) ?? '',
        phoneNumber: (map['phoneNumber'] as String?) ?? '',
        isPrimary: (map['isPrimary'] as bool?) ?? false,
        createdAt: Formats.toDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() {
    final phone = normalizePhone(phoneNumber);
    if (name.trim().isEmpty) throw ArgumentError('name boş olamaz');
    if (name.trim().length > 100) {
      throw ArgumentError('name en fazla 100 karakter olabilir');
    }
    if (relationship.trim().length > 50) {
      throw ArgumentError('relationship en fazla 50 karakter olabilir');
    }
    final digitCount = phone.replaceAll('+', '').length;
    if (digitCount < 7 || digitCount > 15) {
      throw ArgumentError('phoneNumber geçersiz: $phoneNumber');
    }
    return {
      'name': name.trim(),
      'relationship': relationship.trim(),
      'phoneNumber': phone,
      'isPrimary': isPrimary,
      'createdAt': Formats.timestampOrServer(createdAt),
    };
  }

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? relationship,
    String? phoneNumber,
    bool? isPrimary,
    DateTime? createdAt,
  }) =>
      EmergencyContact(
        id: id ?? this.id,
        name: name ?? this.name,
        relationship: relationship ?? this.relationship,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        isPrimary: isPrimary ?? this.isPrimary,
        createdAt: createdAt ?? this.createdAt,
      );
}
