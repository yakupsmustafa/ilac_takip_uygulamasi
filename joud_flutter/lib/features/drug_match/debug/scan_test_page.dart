import 'package:material_ui/material_ui.dart';

import '../../../core/models/drug_match.dart';
import '../../speech/speech_builder.dart';
import '../../speech/tts_service.dart';
import '../drug_match_service.dart';

/// Joud'un test sayfası: OCR metnini elle girip eşleştirmeyi ve sesli
/// okumayı cihazda denemek için. Kamera/OCR (Yakup) hazır olunca bu
/// sayfanın yerini gerçek tarama ekranı alacak.
class ScanTestPage extends StatefulWidget {
  const ScanTestPage({super.key});

  @override
  State<ScanTestPage> createState() => _ScanTestPageState();
}

class _ScanTestPageState extends State<ScanTestPage> {
  final _ocrCtrl = TextEditingController();
  final _expiryCtrl = TextEditingController();
  final _tts = TtsService.instance;

  DrugMatchService? _service;
  List<DrugMatch> _matches = const [];
  ScanAnnouncement? _announcement;
  String? _error;
  bool _busy = false;
  int? _elapsedMs;
  bool? _turkishOk;

  static const _examples = <String, (String, String)>{
    'Arveles': ('ARVELES\n25 mg film kaplı tablet\nDeksketoprofen\n20 tablet', '03/2028'),
    'Parol (OCR hatalı)': ('PAR0L 500 mg\nTABLET\nParasetamol', '11/2026'),
    'Beloc Zok (SKT geçmiş)': ('Bel0c Z0k 50 mg\nKontrollü salımlı tablet', '08/2026'),
    'Belirsiz': ('ARVE 25\ntablet', ''),
  };

  @override
  void initState() {
    super.initState();
    _tts.init().then((_) {
      if (mounted) setState(() => _turkishOk = _tts.isTurkishAvailable);
    });
  }

  @override
  void dispose() {
    _ocrCtrl.dispose();
    _expiryCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  /// Test için basit SKT ayrıştırma: "03/2028", "3.2028", "31.03.2028".
  /// Sadece ay/yıl verilirse ayın son günü kullanılır.
  DateTime? _parseExpiry(String s) {
    final parts = s.trim().split(RegExp(r'[./\-\s]+')).map(int.tryParse).toList();
    if (parts.any((p) => p == null)) return null;
    if (parts.length == 2) return DateTime(parts[1]!, parts[0]! + 1, 0);
    if (parts.length == 3) return DateTime(parts[2]!, parts[1]!, parts[0]!);
    return null;
  }

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final service = _service ??= await DrugMatchService.create();
      final sw = Stopwatch()..start();
      final matches = await service.matchDrug(_ocrCtrl.text);
      sw.stop();
      final announcement = SpeechBuilder.scan(
        best: matches.isEmpty ? null : matches.first,
        expiry: _parseExpiry(_expiryCtrl.text),
        ocrText: _ocrCtrl.text,
      );
      setState(() {
        _matches = matches;
        _announcement = announcement;
        _elapsedMs = sw.elapsedMilliseconds;
      });
      await _tts.speakAll(announcement.sentences);
    } catch (e) {
      setState(() => _error = 'Hata: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Color _levelColor(AnnouncementLevel l) => switch (l) {
        AnnouncementLevel.info => Colors.green.shade700,
        AnnouncementLevel.warning => Colors.orange.shade800,
        AnnouncementLevel.danger => Colors.red.shade700,
      };

  @override
  Widget build(BuildContext context) {
    final big = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: const Text('Eşleştirme ve Sesli Okuma Testi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_turkishOk == false)
            Card(
              color: Colors.orange.shade100,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Cihazda Türkçe ses bulunamadı. Ayarlar > Sistem > Diller > '
                  'Metin okuma çıktısı > Google > Türkçe ses verilerini yükleyin.',
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final e in _examples.entries)
                ActionChip(
                  label: Text(e.key),
                  onPressed: () {
                    _ocrCtrl.text = e.value.$1;
                    _expiryCtrl.text = e.value.$2;
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ocrCtrl,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'OCR metni (kutudan okunan yazı)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _expiryCtrl,
            decoration: const InputDecoration(
              labelText: 'Son kullanma tarihi (örn. 03/2028) — boş bırakılabilir',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _run,
                  icon: const Icon(Icons.volume_up),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Eşleştir ve Oku', style: TextStyle(fontSize: 20)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: _tts.stop,
                iconSize: 32,
                icon: const Icon(Icons.stop),
                tooltip: 'Durdur',
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<SpeechRate>(
            segments: const [
              ButtonSegment(value: SpeechRate.slow, label: Text('Yavaş')),
              ButtonSegment(value: SpeechRate.normal, label: Text('Normal')),
            ],
            selected: {_tts.rate},
            onSelectionChanged: (s) async {
              await _tts.setRate(s.first);
              setState(() {});
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: TextStyle(color: Colors.red.shade700)),
          ],
          if (_announcement case final a?) ...[
            const SizedBox(height: 20),
            Card(
              color: _levelColor(a.level).withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in a.sentences)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(s, style: big?.copyWith(color: _levelColor(a.level))),
                      ),
                    if (a.needsConfirmation)
                      const Text('→ Kullanıcı onayı gerekli',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Adaylar (${_elapsedMs ?? '-'} ms):',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            for (final m in _matches)
              ListTile(
                dense: true,
                title: Text(m.drug.name),
                subtitle: Text(
                    'puan ${m.score.toStringAsFixed(2)} · ${m.source.name} · '
                    '"${m.matchedText}" · ${m.drug.barcode}'),
                trailing: Icon(
                  m.isConfident ? Icons.check_circle : Icons.help,
                  color: m.isConfident ? Colors.green : Colors.orange,
                ),
              ),
          ],
          const SizedBox(height: 24),
          const Text(SpeechBuilder.medicalDisclaimer,
              style: TextStyle(fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}
