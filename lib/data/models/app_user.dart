import 'enums.dart';
import 'formats.dart';

/// `users/{uid}` — kullanıcı profili (DATA_MODEL.md 3.1).
class AppUser {
  const AppUser({
    required this.uid,
    required this.role,
    required this.displayName,
    this.email,
    this.familyIds = const [],
    this.createdAt,
  });

  /// Belge kimliği = Firebase Authentication uid.
  final String uid;
  final UserRole role;
  final String displayName;

  /// Sadece aile üyelerinde.
  final String? email;

  /// Aile üyesi: takip ettiği aileler. Yaşlı: tek elemanlı liste.
  final List<String> familyIds;
  final DateTime? createdAt;

  bool get isElder => role == UserRole.elder;
  bool get isFamily => role == UserRole.family;

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) => AppUser(
        uid: uid,
        role: UserRole.fromCode(map['role'] as String?) ?? UserRole.family,
        displayName: (map['displayName'] as String?) ?? '',
        email: map['email'] as String?,
        familyIds: List<String>.from(map['familyIds'] as List? ?? const []),
        createdAt: Formats.toDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'role': role.code,
        'displayName': displayName,
        if (email != null) 'email': email,
        'familyIds': familyIds,
        'createdAt': Formats.timestampOrServer(createdAt),
      };
}
