import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../ocr/brand_evidence.dart';
import '../../../../data/models/medication.dart';
import '../../../joud/features/speech/speech_builder.dart';
import '../../../../ocr/ocr_client.dart';
import '../../../joud/core/models/drug_match.dart';
import '../../../joud/features/drug_match/drug_match_service.dart';
import '../../../joud/features/drug_match/turkish_text.dart';
import '../../core/services/tts_service.dart';

String? spokenBrand(String text, List<DrugMatch> matches) {
  if (matches.isEmpty) return null;
  final first = matches.first;
  final brand = first.drug.brand.trim();
  final key = normalize(brand);
  if (key.isEmpty || first.drug.suspended || !first.isConfident ||
      !' ${normalize(text)} '.contains(' $key ')) {
    return null;
  }
  for (final other in matches.skip(1)) {
    if (normalize(other.drug.brand) != key &&
        showBrandScore(other.score, first.score)) {
      return null;
    }
  }
  return brand;
}

String readingName(String brand, String text, Iterable<Medication> cards) {
  final key = normalize(brand);
  final fallback = SpeechBuilder.toSpokenCase(brand);
  final candidates = cards.where((card) {
    final official = card.officialName?.trim() ?? '';
    return card.active && official.isNotEmpty &&
        (normalize(official) == key || normalize(extractBrand(official)) == key);
  }).toList();
  if (candidates.length != 1) return fallback;
  final card = candidates.single;
  final name = card.customName.trim();
  if (name.isEmpty) return fallback;
  final official = card.officialName!;
  final strength = SpeechBuilder.spokenDose(official);
  if (strength != null && strength != SpeechBuilder.spokenDose(text)) {
    return fallback;
  }
  if (strength == null && normalize(official) != key &&
      RegExp(r'\d').hasMatch(official) &&
      !' ${normalize(text)} '.contains(' ${normalize(official)} ')) {
    return fallback;
  }
  return SpeechBuilder.toSpokenCase(name);
}

typedef LoadCards = Future<List<Medication>> Function();

Future<String?> _readBrand(Uint8List bytes, LoadCards? loadCards) async {
  if (OcrClient.base.isEmpty) throw StateError('OCR');
  final text = (await OcrClient.scan(bytes)).text;
  if (text.isEmpty) return null;
  final service = await DrugMatchService.create();
  final brand = spokenBrand(text, await service.matchDrug(brandEvidence(text)));
  if (brand == null) return null;
  var cards = const <Medication>[];
  if (loadCards != null) {
    try {
      cards = await loadCards().timeout(const Duration(seconds: 4));
    } catch (_) {
      // Kayıt doğrulanamadığında yalnızca kutuda görülen markayı oku.
    }
  }
  return readingName(brand, text, cards);
}

class MagnifierScreen extends StatefulWidget {
  const MagnifierScreen({
    super.key,
    this.loadCards,
    this.readBrand = _readBrand,
    this.speak,
  });

  final LoadCards? loadCards;
  final Future<String?> Function(Uint8List, LoadCards?) readBrand;
  final Future<void> Function(String)? speak;

  @override
  State<MagnifierScreen> createState() => _MagnifierScreenState();
}

class _MagnifierScreenState extends State<MagnifierScreen> {
  bool _busy = false;
  String? _lastName;

  Future<void> _say(String name) =>
      widget.speak?.call(name) ?? TtsService().speak(context, name);

  Future<void> _repeat() async {
    final name = _lastName;
    if (name == null || _busy) return;
    setState(() => _busy = true);
    try {
      await _say(name);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _choose(ImageSource source) async {
    if (_busy) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _busy = true);
    var failure = 'Fotoğraf açılamadı. İzinleri kontrol edin.';
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 88,
      );
      if (file == null || !mounted) return;
      // Yeni fotoğraf okunamazsa önceki kutunun adı tekrarlanmamalı.
      setState(() => _lastName = null);
      if (await file.length() > OcrClient.maxBytes) {
        _message('Fotoğraf çok büyük. Yeniden çekin.');
        return;
      }
      failure = 'Kutu okunamadı. Bağlantıyı kontrol edin.';
      final brand = await widget.readBrand(await file.readAsBytes(), widget.loadCards);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (brand == null) {
        _message('İlaç adı okunamadı. Kutunun ön yüzünü tekrar çekin.');
        return;
      }
      setState(() => _lastName = brand);
      await _say(brand);
    } catch (_) {
      _message(failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget action(ImageSource source, IconData icon, String label) {
      final camera = source == ImageSource.camera;
      return FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: dark
              ? (camera ? const Color(0xFFFFD600) : Colors.white)
              : (camera ? const Color(0xFF1047A0) : const Color(0xFF00695C)),
          foregroundColor: dark ? Colors.black : Colors.white,
          minimumSize: const Size(double.infinity, 152),
          padding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
        onPressed: _busy ? null : () => _choose(source),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 50),
            const SizedBox(height: 12),
            Text(label, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const FittedBox(child: Text('İlaç Adını Dinle'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_lastName != null) ...[
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 88),
                        backgroundColor: const Color(0xFFFFD600),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      onPressed: _busy ? null : _repeat,
                      icon: const Icon(Icons.volume_up_rounded, size: 36),
                      label: const Text('Tekrar dinle',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 20),
                  ],
                  action(ImageSource.camera, Icons.camera_alt_rounded,
                      'İlacın fotoğrafını çek'),
                  const SizedBox(height: 20),
                  action(ImageSource.gallery, Icons.photo_library_rounded,
                      'Galeriden seç'),
                  if (_busy && _lastName == null) ...[
                    const SizedBox(height: 16),
                    const CircularProgressIndicator(semanticsLabel: 'Kutu okunuyor'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
