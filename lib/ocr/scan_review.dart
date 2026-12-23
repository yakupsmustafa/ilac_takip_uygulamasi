import 'package:material_ui/material_ui.dart';

import '../data/models/formats.dart';
import '../modules/joud/features/speech/tts_service.dart';
import 'ocr_client.dart';

typedef ScanSelection = ({String? name, String? expiry});

class ScanReview extends StatefulWidget {
  const ScanReview({
    super.key,
    required this.result,
    required this.names,
    this.catalogError = false,
  });
  final OcrResult result;
  final List<String> names;
  final bool catalogError;

  @override
  State<ScanReview> createState() => _ScanReviewState();
}

class _ScanReviewState extends State<ScanReview> {
  String? name;
  bool useDate = false;
  bool reading = false;
  String? voiceError;

  Future<void> _read() async {
    setState(() {
      reading = true;
      voiceError = null;
    });
    try {
      final tts = TtsService.instance;
      await tts.init();
      if (!mounted) return;
      if (!tts.isTurkishAvailable) throw StateError('tr-TR');
      final date = widget.result.expiry;
      await tts.speak(
        [
          'Bunlar olası sonuçlardır. Lütfen kutuyla karşılaştırın.',
          if (widget.names.isEmpty) 'İlaç eşleşmesi bulunamadı.',
          for (final candidate in widget.names) 'Aday: $candidate.',
          if (date != null)
            'Olası son kullanma ayı: $date.'
          else
            'Son kullanma tarihi okunamadı.',
        ].join(' '),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => voiceError =
              'Türkçe ses açılamadı. Cihazın ses ayarlarını kontrol edin.',
        );
      }
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }

  @override
  void dispose() {
    if (reading) TtsService.instance.stop().catchError((Object _) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final date = widget.result.expiry;
    return AlertDialog(
      title: const Text('Kutuyla karşılaştırın'),
      scrollable: true,
      content: SizedBox(
        width: 410,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ad, doz ve paket adedini kontrol edin. Yalnızca doğruladığınız alanları seçin.',
            ),
            if (widget.names.isEmpty)
              Text(
                widget.catalogError
                    ? 'İlaç listesi açılamadı. Adı elle girin.'
                    : 'Eşleşme bulunamadı. Adı elle girin.',
              ),
            for (final candidate in widget.names)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(candidate),
                value: name == candidate,
                onChanged: (v) =>
                    setState(() => name = v == true ? candidate : null),
              ),
            if (date == null)
              const Text('Etiketli SKT okunamadı. Tarihi elle girin.')
            else
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('SKT adayı: $date'),
                subtitle: Formats.isExpired(Formats.expiryFromDisplay(date)!)
                    ? const Text(
                        'Bu tarih geçmiş.',
                        style: TextStyle(color: Colors.red),
                      )
                    : null,
                value: useDate,
                onChanged: (v) => setState(() => useDate = v == true),
              ),
            if (widget.result.text.isNotEmpty)
              Text('Okunan metin\n${widget.result.text}'),
            TextButton.icon(
              onPressed: reading ? null : _read,
              icon: const Icon(Icons.volume_up),
              label: const Text('Adayları dinle'),
            ),
            if (voiceError != null) Text(voiceError!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: name == null && !useDate
              ? null
              : () => Navigator.pop<ScanSelection>(context, (
                  name: name,
                  expiry: useDate ? date : null,
                )),
          child: const Text('Seçtiklerimi forma aktar'),
        ),
      ],
    );
  }
}
