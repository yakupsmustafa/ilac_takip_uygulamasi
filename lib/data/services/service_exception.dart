import 'package:firebase_auth/firebase_auth.dart';

/// Servislerin fırlattığı, ekranda doğrudan gösterilebilecek hata.
///
/// [message] kullanıcıya gösterilecek Türkçe metindir; [code] hatanın türünü
/// programın ayırt edebilmesi içindir (ör. `invite-expired`).
class ServiceException implements Exception {
  const ServiceException(this.code, this.message, {this.cause});

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'ServiceException($code): $message';

  /// Firebase hatalarını Türkçe mesajlara çevirir.
  static ServiceException from(Object error) {
    if (error is ServiceException) return error;
    if (error is FirebaseAuthException) {
      return ServiceException(error.code, _authMessage(error.code),
          cause: error);
    }
    if (error is FirebaseException) {
      return ServiceException(error.code, _firestoreMessage(error.code),
          cause: error);
    }
    return ServiceException(
        'unknown', 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
        cause: error);
  }

  static String _authMessage(String code) => switch (code) {
        'invalid-email' => 'E-posta adresi geçersiz.',
        'email-already-in-use' => 'Bu e-posta adresiyle zaten bir hesap var.',
        'weak-password' => 'Şifre en az 6 karakter olmalı.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'E-posta veya şifre hatalı.',
        'user-disabled' => 'Bu hesap devre dışı bırakılmış.',
        'too-many-requests' =>
          'Çok fazla deneme yapıldı. Lütfen biraz sonra tekrar deneyin.',
        'network-request-failed' =>
          'İnternet bağlantısı yok. Bağlantınızı kontrol edin.',
        'operation-not-allowed' =>
          'Bu giriş yöntemi Firebase\'de açık değil.',
        _ => 'Giriş yapılırken bir hata oluştu.',
      };

  static String _firestoreMessage(String code) => switch (code) {
        'permission-denied' => 'Bu işlem için yetkiniz yok.',
        'unavailable' =>
          'Sunucuya ulaşılamıyor. İnternet bağlantınızı kontrol edin.',
        'not-found' => 'Kayıt bulunamadı.',
        _ => 'Veri kaydedilirken bir hata oluştu.',
      };
}
