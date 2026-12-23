import 'package:material_ui/material_ui.dart';

import '../../../joud/features/speech/tts_service.dart' as speech;

/// Tarama ve yaşlı ekranları aynı ses motorunu ve okuma sırasını kullanır.
class TtsService {
  final _engine = speech.TtsService.instance;

  Future<void> initialize() => _engine.init();
  Future<void> stop() => _engine.stop();

  Future<void> speak(BuildContext context, String text) async {
    try {
      await initialize().timeout(const Duration(seconds: 6));
      if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      if (!_engine.isTurkishAvailable) throw StateError('Türkçe ses yok');
      await _engine.speak(text);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sesli okuma başlatılamadı. Cihazın Türkçe metin okuma ayarlarını kontrol edin.',
          ),
        ),
      );
    }
  }
}
