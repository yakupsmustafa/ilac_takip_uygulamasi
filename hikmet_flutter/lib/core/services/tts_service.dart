import 'package:flutter_tts/flutter_tts.dart';

/// Sesli Okuma Servisi (Metinden Sese / Text-to-Speech)
/// Yaşlı bireylerin ekranı okumak yerine sesli olarak dinlemesini sağlar.
class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      await _flutterTts.setLanguage('tr-TR');
      await _flutterTts.setSpeechRate(0.42); // Yaşlılar için yavaş ve anlaşılır ton
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      _isInitialized = true;
    } catch (_) {
      // Platform bazlı hata olursa yutulur
    }
  }

  /// Verilen metni yüksek sesle ve anlaşılır şekilde oku
  Future<void> speak(String text) async {
    try {
      await initialize();
      await _flutterTts.stop();
      await _flutterTts.speak(text);
    } catch (_) {}
  }

  /// Sesli okumayı durdur
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (_) {}
  }
}

