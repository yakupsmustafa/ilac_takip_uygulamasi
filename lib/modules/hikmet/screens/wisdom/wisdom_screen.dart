import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/tts_service.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';

class WisdomScreen extends StatefulWidget {
  const WisdomScreen({super.key});

  @override
  State<WisdomScreen> createState() => _WisdomScreenState();
}

class _WisdomScreenState extends State<WisdomScreen> {
  int _currentIndex = 0;

  final List<Map<String, String>> _wisdoms = [
    {
      'title': 'Günde 8 Bardak Su İçmeyi Unutmayınız',
      'category': 'Sağlık Tavsiyesi',
      'content': 'Yaş ilerledikçe susama hissi azalabilir. Bu nedenle susamayı beklemeden günde en az 6-8 bardak su tüketmek böbreklerinizi, kalbinizi ve hafızanızı korur.',
      'icon': 'water_drop',
    },
    {
      'title': 'Günün Hikmeti: Gönül Hoşluğu',
      'category': 'Ruh Sağlığı',
      'content': 'Gülümsemek ve bir dostla halleşmek ömrü uzatır, kalbe şifa verir. Bugün sevdiğiniz bir yakınınızı veya eski bir dostunuzu telefonla arayıp hatırını sorunuz.',
      'icon': 'favorite',
    },
    {
      'title': 'Sabah Güneşi ve D Vitamini',
      'category': 'Kemik Sağlığı',
      'content': 'Kemik sağlığınız ve dinç uyanmak için sabah saatlerinde balkonda veya bahçede 15-20 dakika güneş ışığı alınız. Temiz hava ciğerlerinize ferahlık verir.',
      'icon': 'wb_sunny',
    },
    {
      'title': 'Hafif Adımlarla Yürüyüş',
      'category': 'Fiziksel Zindelik',
      'content': 'Dizlerinizi ve eklemlerinizi zorlamadan ev içinde veya düz bir yolda 15 dakikalık hafif tempolu yürüyüş tansiyonunuzu dengeler ve uykunuzu derinleştirir.',
      'icon': 'directions_walk',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final item = _wisdoms[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hikmet Köşesi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 32),
            onPressed: () {
              final text = '${item['title']}. ${item['content']}';
              TtsService().speak(context, text);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            const SemanticHeader(
              title: 'Günün Bilgeliği ve Sağlık Öğüdü',
              subtitle: 'Aşağıdaki kartı okuyabilir veya Sesli Dinle butonuna basabilirsiniz',
            ),

            const SizedBox(height: 16),

            // Hikmet Kartı (Geniş, Yüksek Kontrastlı, Şık)
            Semantics(
              label:
                  '${item['category']}: ${item['title']}. ${item['content']}',
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E1E1E)
                      : const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFFFD600)
                        : AppColors.purpleCard,
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      offset: Offset(0, 4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kategori Etiketi
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(
                          Icons.lightbulb_rounded,
                          color: isDark
                              ? const Color(0xFFFFD600)
                              : AppColors.purpleCard,
                          size: 32,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          item['category']!.toUpperCase(),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: isDark
                                ? const Color(0xFFFFD600)
                                : AppColors.purpleCard,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Başlık
                    Text(
                      item['title']!,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                        height: 1.3,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // İçerik
                    Text(
                      item['content']!,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Colors.white70
                            : const Color(0xFF312E81),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Sesli Dinle Butonu (TTS)
            AccessibleButton(
              label: 'BU YAZIYI SESLİ DİNLE',
              icon: Icons.record_voice_over_rounded,
              backgroundColor: isDark
                  ? const Color(0xFFFFD600)
                  : AppColors.purpleCard,
              textColor: isDark ? Colors.black : Colors.white,
              onPressed: () {
                final text = '${item['title']}. ${item['content']}';
                TtsService().speak(context, text);
              },
            ),

            const SizedBox(height: 14),

            // Sıradaki Hikmet Butonu
            AccessibleButton(
              label: 'BAŞKA BİR TAVSİYE GÖSTER',
              icon: Icons.skip_next_rounded,
              backgroundColor: isDark
                  ? const Color(0xFF263238)
                  : const Color(0xFFECEFF1),
              textColor: isDark ? Colors.white : Colors.black87,
              borderColor: isDark ? const Color(0xFFFFD600) : Colors.black54,
              onPressed: () {
                setState(() {
                  _currentIndex = (_currentIndex + 1) % _wisdoms.length;
                });
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
