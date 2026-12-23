import 'formats.dart';

/// `families/{familyId}` — bir yaşlının bakım grubu (DATA_MODEL.md 3.2).
class Family {
  const Family({
    required this.id,
    required this.elderName,
    required this.memberUids,
    required this.createdBy,
    this.elderUid,
    this.createdAt,
  });

  final String id;
  final String elderName;

  /// Yaşlının telefonu davet koduyla bağlanınca dolar.
  final String? elderUid;

  /// Bu yaşlıyı takip eden aile üyelerinin uid'leri.
  final List<String> memberUids;
  final String createdBy;
  final DateTime? createdAt;

  /// Yaşlının telefonu bağlandı mı?
  bool get hasElderDevice => elderUid != null;

  bool isMember(String uid) => memberUids.contains(uid);
  bool isElder(String uid) => elderUid == uid;

  factory Family.fromMap(String id, Map<String, dynamic> map) => Family(
        id: id,
        elderName: (map['elderName'] as String?) ?? '',
        elderUid: map['elderUid'] as String?,
        memberUids: List<String>.from(map['memberUids'] as List? ?? const []),
        createdBy: (map['createdBy'] as String?) ?? '',
        createdAt: Formats.toDate(map['createdAt']),
      );

  Map<String, dynamic> toMap() => {
        'elderName': elderName,
        'elderUid': elderUid,
        'memberUids': memberUids,
        'createdBy': createdBy,
        'createdAt': Formats.timestampOrServer(createdAt),
      };
}
