import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../models/app_settings.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Görünüm ve Ayarlar'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            const SemanticHeader(
              title: 'Yazı Boyutu',
              subtitle: 'Ekrandaki yazıların büyüklüğünü kendinize göre seçiniz',
            ),

            const SizedBox(height: 10),

            // 1. YAZI BOYUTU SEÇENEKLERİ
            _buildFontSizeSelector(context, ref, settings, isDark),

            const SizedBox(height: 16),

            // Yazı Boyutu Canlı Önizleme Kartı
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFFFFD600) : Colors.black45,
                  width: 2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Örnek Yazı Görünümü:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(
                    'Hikmet uygulaması, gözlerinizi yormayacak büyük ve net yazılar sunar.',
                    style: TextStyle(
                      fontSize: 20 * settings.textScaleFactor / 1.15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const SemanticHeader(
              title: 'Yüksek Kontrast Modu',
              subtitle: 'Katarakt ve görme zayıflığında en yüksek netlik',
            ),

            const SizedBox(height: 10),

            // 2. YÜKSEK KONTRAST GEÇİŞİ (SARI - SİYAH)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFFFFD600) : Colors.black,
                  width: 2.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.contrast,
                    size: 38,
                    color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sarı - Siyah Kontrast',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          settings.isHighContrast
                              ? 'Aktif: Siyah zemin üzerine sarı yazılar'
                              : 'Pasif: Standart aydınlık tema',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFFFFD600) : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: settings.isHighContrast,
                    activeColor: const Color(0xFFFFD600),
                    activeTrackColor: Colors.black,
                    onChanged: (val) {
                      ref.read(settingsProvider.notifier).setHighContrast(val);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const SemanticHeader(
              title: 'TalkBack Ekran Okuyucu Rehberi',
              subtitle: 'Görme engelli ve az gören bireyler için kullanım ipuçları',
            ),

            const SizedBox(height: 10),

            // 3. TALKBACK KULLANIM İPUÇLARI KARTI
            Semantics(
              label: 'TalkBack Rehberi. '
                  'Bir ögeyi seçmek için bir kez dokunun. '
                  'Etkinleştirmek için iki kez dokunun. '
                  'Sayfayı kaydırmak için iki parmağınızı birlikte kaydırın.',
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF15222E) : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    _buildTalkBackTip(
                      icon: Icons.touch_app,
                      title: 'Tek Dokunuş (Seçme)',
                      desc: 'Parmağınızı ekranda gezdirdiğinizde TalkBack butonun adını seslendirir.',
                      isDark: isDark,
                    ),
                    const Divider(height: 24, thickness: 1.5),
                    _buildTalkBackTip(
                      icon: Icons.double_arrow_rounded,
                      title: 'İki Kez Hızlı Dokunuş',
                      desc: 'Seçili butonu tıklar veya sayfayı açar.',
                      isDark: isDark,
                    ),
                    const Divider(height: 24, thickness: 1.5),
                    _buildTalkBackTip(
                      icon: Icons.swipe_vertical_rounded,
                      title: 'İki Parmakla Kaydırma',
                      desc: 'Sayfayı yukarı ve aşağı kaydırmak için iki parmağınızı aynı anda sürükleyin.',
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildFontSizeSelector(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
    bool isDark,
  ) {
    return Column(
      children: [
        _buildFontRadio(
          title: 'Büyük (Normal)',
          subtitle: 'Standart büyük yazı boyutu',
          selected: settings.fontSizeLevel == FontSizeLevel.normal,
          isDark: isDark,
          onTap: () => ref.read(settingsProvider.notifier).setFontSize(FontSizeLevel.normal),
        ),
        const SizedBox(height: 10),
        _buildFontRadio(
          title: 'Çok Büyük',
          subtitle: 'Gözlüksüz daha rahat okuma',
          selected: settings.fontSizeLevel == FontSizeLevel.large,
          isDark: isDark,
          onTap: () => ref.read(settingsProvider.notifier).setFontSize(FontSizeLevel.large),
        ),
        const SizedBox(height: 10),
        _buildFontRadio(
          title: 'Devasa (Maksimum)',
          subtitle: 'Katarakt ve az görenler için en büyük boyut',
          selected: settings.fontSizeLevel == FontSizeLevel.huge,
          isDark: isDark,
          onTap: () => ref.read(settingsProvider.notifier).setFontSize(FontSizeLevel.huge),
        ),
      ],
    );
  }

  Widget _buildFontRadio({
    required String title,
    required String subtitle,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final border = selected
        ? (isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue)
        : (isDark ? Colors.white30 : Colors.black26);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? const Color(0xFF282800) : const Color(0xFFE0F2FE))
              : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: selected ? 3 : 2),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 30,
              color: selected
                  ? (isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue)
                  : (isDark ? Colors.white60 : Colors.black54),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTalkBackTip({
    required IconData icon,
    required String title,
    required String desc,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 32,
          color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                desc,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.black87,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

