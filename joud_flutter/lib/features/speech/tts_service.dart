import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Konuşma hızı seçenekleri. Yaşlı kullanıcılar için varsayılan [slow].
///
/// flutter_tts ölçeğinde 0.5 = normal hız (Android'de 1.0x'e karşılık gelir).
/// 0.40 (0.8x) ile 0.50 arasındaki fark cihazda duyulmuyordu; yavaş hız
/// 0.30'a (yaklaşık 0.6x) çekildi. Kullanıcı denemesinde tekrar sorulacak.
enum SpeechRate {
  slow(0.30),
  normal(0.50);

  const SpeechRate(this.value);
  final double value;
}

/// Uygulamanın TEK sesli okuma servisi (Joud).
///
/// Ekipteki herkes (kamera taraması, hatırlatmalar, aile ekranı) bu servisi
/// kullanmalıdır. İki ayrı TTS örneği aynı anda konuşursa sesler karışır.
///
/// ```dart
/// final tts = TtsService.instance;
/// await tts.init();
/// if (!tts.isTurkishAvailable) { /* kullanıcıya Türkçe ses paketini kurmasını söyle */ }
/// await tts.speak(SpeechBuilder.scan(best: m, expiry: d).text);
/// ```
class TtsService {
  TtsService._();

  static final TtsService instance = TtsService._();

  static const String language = 'tr-TR';

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _turkishAvailable = false;
  SpeechRate _rate = SpeechRate.slow;

  final StreamController<bool> _speaking = StreamController<bool>.broadcast();

  /// Cihazda Türkçe ses var mı? `init()` sonrasında geçerlidir.
  ///
  /// false ise: Android'de "Ayarlar > Sistem > Diller > Metin okuma
  /// (Google TTS) > Türkçe ses verilerini yükle" yapılmalıdır.
  bool get isTurkishAvailable => _turkishAvailable;

  SpeechRate get rate => _rate;

  /// Konuşma başlayınca true, bitince/durunca false yayınlar
  /// (arayüzde "okunuyor" göstergesi için).
  Stream<bool> get speakingStream => _speaking.stream;

  /// Bir kez çağırmak yeterli; tekrar çağrılırsa bir şey yapmaz.
  Future<void> init() async {
    if (_initialized) return;
    try {
      final available = await _tts.isLanguageAvailable(language);
      _turkishAvailable = available == true || available == 1;
      await _tts.setLanguage(language);
      await _tts.setSpeechRate(_rate.value);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      // speak() konuşma bitene kadar beklesin (cümleleri sırayla okumak için).
      await _tts.awaitSpeakCompletion(true);
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // iOS: telefon sessizdeyken de okunsun.
        await _tts.setSharedInstance(true);
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [IosTextToSpeechAudioCategoryOptions.duckOthers],
        );
      }
      _tts.setStartHandler(() => _speaking.add(true));
      _tts.setCompletionHandler(() => _speaking.add(false));
      _tts.setCancelHandler(() => _speaking.add(false));
      _tts.setErrorHandler((_) => _speaking.add(false));
      _initialized = true;
    } catch (e) {
      debugPrint('TtsService.init hatası: $e');
      _turkishAvailable = false;
    }
  }

  /// Her speak/stop çağrısında artar; devam eden speakAll döngüsü
  /// numara değiştiyse kendini bırakır.
  int _generation = 0;

  /// Metni okur. O an okunan bir şey varsa önce onu durdurur.
  /// Okuma bitince tamamlanır.
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    await init();
    _generation++;
    await _tts.stop();
    await _tts.speak(text);
  }

  /// Cümleleri sırayla, aralarında kısa bir duraklamayla okur.
  /// Arada `stop()` ya da yeni bir `speak()` gelirse kalan cümleler okunmaz.
  Future<void> speakAll(List<String> sentences,
      {Duration pause = const Duration(milliseconds: 400)}) async {
    await init();
    final gen = ++_generation;
    await _tts.stop();
    for (var i = 0; i < sentences.length; i++) {
      if (gen != _generation) return;
      if (i > 0) await Future<void>.delayed(pause);
      if (gen != _generation) return;
      await _tts.speak(sentences[i]);
    }
  }

  /// Okumayı hemen durdurur.
  Future<void> stop() async {
    _generation++;
    await _tts.stop();
  }

  /// Konuşma hızını değiştirir (ayarlar ekranı için).
  Future<void> setRate(SpeechRate rate) async {
    _rate = rate;
    await init();
    await _tts.setSpeechRate(rate.value);
  }
}
