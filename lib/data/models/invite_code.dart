import 'dart:math';

import 'enums.dart';
import 'formats.dart';

/// `inviteCodes/{code}` — davet kodu (DATA_MODEL.md 3.8).
///
/// 6 karakter, karışan karakterler (`0, O, 1, I, L`) yok; 24 saat geçerli,
/// tek kullanımlık.
class InviteCode {
  const InviteCode({
    required this.code,
    required this.familyId,
    required this.elderName,
    required this.type,
    required this.createdBy,
    required this.expiresAt,
    this.createdAt,
    this.usedBy,
    this.usedAt,
  });

  /// Kodda kullanılan karakterler (karışanlar çıkarıldı).
  static const String alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const int length = 6;
  static const Duration validFor = Duration(hours: 24);

  static final Random _random = Random.secure();
  static final RegExp _pattern = RegExp('^[$alphabet]{$length}\$');

  /// Rastgele yeni bir kod üretir (benzersizliği kaydederken kontrol edilir).
  static String generate() => List.generate(
        length,
        (_) => alphabet[_random.nextInt(alphabet.length)],
      ).join();

  /// Kullanıcının yazdığı kodu düzeltir: boşlukları atar, büyük harfe çevirir.
  /// Türkçe "i/ı" büyük harf sorunlarına karşı da güvenlidir (kodda I yok).
  static String normalize(String input) =>
      input.replaceAll(RegExp(r'\s'), '').toUpperCase();

  static bool isValidFormat(String code) => _pattern.hasMatch(code);

  /// Belge kimliği = kod.
  final String code;
  final String familyId;

  /// Yaşlının adı. Yaşlının telefonu henüz aileye bağlı olmadığı için aile
  /// kaydını okuyamaz; adı koddan öğrenir.
  final String elderName;
  final InviteType type;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime expiresAt;

  /// Kodu kullanan; kullanılmadıysa null.
  final String? usedBy;
  final DateTime? usedAt;

  bool get isUsed => usedBy != null;

  bool isExpired({DateTime? now}) => !(now ?? DateTime.now()).isBefore(expiresAt);

  /// Kullanılabilir mi? (kullanılmamış ve süresi dolmamış)
  bool isUsable({DateTime? now}) => !isUsed && !isExpired(now: now);

  factory InviteCode.fromMap(String code, Map<String, dynamic> map) =>
      InviteCode(
        code: code,
        familyId: (map['familyId'] as String?) ?? '',
        elderName: (map['elderName'] as String?) ?? '',
        type: InviteType.fromCode(map['type'] as String?) ?? InviteType.member,
        createdBy: (map['createdBy'] as String?) ?? '',
        createdAt: Formats.toDate(map['createdAt']),
        expiresAt: Formats.toDate(map['expiresAt']) ?? DateTime(1970),
        usedBy: map['usedBy'] as String?,
        usedAt: Formats.toDate(map['usedAt']),
      );

  Map<String, dynamic> toMap() {
    if (!isValidFormat(code)) throw ArgumentError('Geçersiz davet kodu: $code');
    if (familyId.isEmpty) throw ArgumentError('familyId boş olamaz');
    return {
      'familyId': familyId,
      'elderName': elderName,
      'type': type.code,
      'createdBy': createdBy,
      'createdAt': Formats.timestampOrServer(createdAt),
      'expiresAt': Formats.timestampOrServer(expiresAt),
      'usedBy': usedBy,
      'usedAt': Formats.timestampOrNull(usedAt),
    };
  }
}
