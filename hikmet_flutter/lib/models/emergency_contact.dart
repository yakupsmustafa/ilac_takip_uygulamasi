/// Acil Durumda Aranacak Kişi Modeli
class EmergencyContact {
  final String id;
  final String name;         // Ad Soyad (örn: Ahmet Bey)
  final String relationship; // Yakınlık (örn: Oğlum, Kızım, Komşu, Doktor)
  final String phoneNumber;  // Telefon Numarası
  final bool isPrimary;      // Öncelikli acil kişi

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    this.isPrimary = false,
  });

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? relationship,
    String? phoneNumber,
    bool? isPrimary,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isPrimary: isPrimary ?? this.isPrimary,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'relationship': relationship,
      'phoneNumber': phoneNumber,
      'isPrimary': isPrimary,
    };
  }

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String,
      name: json['name'] as String,
      relationship: json['relationship'] as String? ?? 'Yakınım',
      phoneNumber: json['phoneNumber'] as String,
      isPrimary: json['isPrimary'] as bool? ?? false,
    );
  }
}

