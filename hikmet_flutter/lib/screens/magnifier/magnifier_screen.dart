import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/tts_service.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';

/// İlaç Kutusu Büyüteci ve Okuma Asistanı
/// Gözlüğü yanında olmayan veya kutudaki minik prospektüs yazılarını okuyamayan
/// yaşlı bireylerin ilaç kutularını güvenle incelemesi için tasarlanmıştır.
class MagnifierScreen extends StatefulWidget {
  const MagnifierScreen({super.key});

  @override
  State<MagnifierScreen> createState() => _MagnifierScreenState();
}

class _MagnifierScreenState extends State<MagnifierScreen> {
  double _zoomLevel = 2.0;
  bool _isHighContrastFilter = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İlaç Kutusu Büyüteci'),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 32),
            onPressed: () {
              TtsService().speak(
                'İlaç kutusu büyüteci ekranındasınız. '
                'Gözlüğünüz yanınızda olmadığında ilaç kutusundaki son kullanma tarihi ve '
                'küçük yazıları incelemek için aşağıdaki kontrolleri kullanabilirsiniz.',
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // Önemli Güvenlik Uyarısı
            Semantics(
              label: 'Güvenlik Uyarısı: Kutudaki son kullanma tarihini ve ilaç adını mutlaka doğrulayınız.',
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A1B00) : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFFFFD600) : const Color(0xFFD97706),
                    width: 2.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: isDark ? const Color(0xFFFFD600) : const Color(0xFFD97706),
                      size: 38,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'İlaç kutusunun üzerindeki son kullanma tarihini ve adını kontrol etmeden ilacı içmeyiniz.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Büyüteç Görsel Alanı (Simüle Edilmiş Yüksek Netlikli Odak Alanı)
            Semantics(
              label: 'Büyüteç odak penceresi. Şu anki büyütme ${_zoomLevel.toStringAsFixed(1)} kat.',
              child: Container(
                height: 260,
                decoration: BoxDecoration(
                  color: _isHighContrastFilter
                      ? Colors.black
                      : (isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF1F5F9)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                    width: 3.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.zoom_in_rounded,
                          size: 54,
                          color: _isHighContrastFilter
                              ? const Color(0xFFFFD600)
                              : (isDark ? Colors.white70 : AppColors.primaryBlue),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'SON KULLANMA TARİHİ (EXP)',
                          style: TextStyle(
                            fontSize: 14 * _zoomLevel,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            color: _isHighContrastFilter
                                ? const Color(0xFFFFD600)
                                : (isDark ? Colors.white : Colors.black),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '12 / 2027',
                          style: TextStyle(
                            fontSize: 22 * _zoomLevel,
                            fontWeight: FontWeight.w900,
                            color: _isHighContrastFilter
                                ? const Color(0xFF00E676)
                                : AppColors.successGreen,
                          ),
                        ),
                        Text(
                          '(Örnek Kutu Yazısı - ${_zoomLevel.toStringAsFixed(1)}x)',
                          style: TextStyle(
                            fontSize: 12 * _zoomLevel.clamp(1.0, 1.5),
                            fontWeight: FontWeight.bold,
                            color: _isHighContrastFilter
                                ? Colors.white70
                                : (isDark ? Colors.white60 : Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Büyütme Seviyesi Kontrolleri
            const SemanticHeader(
              title: 'Büyütme Ayarı',
              subtitle: 'Kutudaki yazıyı daha net görmek için büyütme butonlarına basınız',
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _buildZoomButton(label: '2x Büyüt', zoom: 1.8, isDark: isDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildZoomButton(label: '3x Büyüt', zoom: 2.4, isDark: isDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildZoomButton(label: '4x Devasa', zoom: 3.0, isDark: isDark),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Filtre Seçeneği (Sarı-Siyah Yüksek Kontrast)
            AccessibleButton(
              label: _isHighContrastFilter
                  ? 'FİLTREYİ KAPAT (STANDART)'
                  : 'SARI-SİYAH KONTRAST FİLTRESİ AÇ',
              icon: Icons.filter_b_and_w_rounded,
              backgroundColor: _isHighContrastFilter
                  ? (isDark ? const Color(0xFFFFD600) : Colors.black)
                  : (isDark ? const Color(0xFF263238) : const Color(0xFFE2E8F0)),
              textColor: _isHighContrastFilter
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark ? Colors.white : Colors.black87),
              onPressed: () {
                setState(() {
                  _isHighContrastFilter = !_isHighContrastFilter;
                });
              },
            ),

            const SizedBox(height: 24),

            // İlaç Kutusunu Okurken Dikkat Edilecek 4 Kural
            const SemanticHeader(
              title: 'İlaç Güvenlik Kontrol Listesi',
              subtitle: 'İlacı içmeden önce bu 4 noktayı mutlaka kontrol ediniz',
            ),

            const SizedBox(height: 10),

            _buildRuleCard(
              number: '1',
              title: 'Kutunun Adını Kontrol Edin',
              desc: 'İlaç kutusunun üzerindeki büyük yazıyı okuyun. Benzer isimli başka bir kutuyla karıştırmayın.',
              isDark: isDark,
            ),
            _buildRuleCard(
              number: '2',
              title: 'Son Kullanma Tarihine Bakın',
              desc: 'Kutunun yanındaki "SKT" veya "EXP" yazısını bulun. Tarihi geçmiş ilacı kesinlikle içmeyin!',
              isDark: isDark,
            ),
            _buildRuleCard(
              number: '3',
              title: 'Hapın Rengi ve Şekline Bakın',
              desc: 'Kutudan çıkardığınız hapın rengi her zamankinden farklıysa içmeyiniz, önce yakınınıza sorunuz.',
              isDark: isDark,
            ),
            _buildRuleCard(
              number: '4',
              title: 'Emin Değilseniz Ailenizi Arayın',
              desc: 'Tereddüt ediyorsanız acil durum ekranından tek tuşla evladınızı veya doktorunuzu arayın.',
              isDark: isDark,
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildZoomButton({
    required String label,
    required double zoom,
    required bool isDark,
  }) {
    final isSelected = (_zoomLevel - zoom).abs() < 0.2;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _zoomLevel = zoom;
        });
      },
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 56),
        backgroundColor: isSelected
            ? (isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue)
            : (isDark ? const Color(0xFF222222) : const Color(0xFFE2E8F0)),
        foregroundColor: isSelected
            ? (isDark ? Colors.black : Colors.white)
            : (isDark ? Colors.white : Colors.black87),
        side: BorderSide(
          color: isSelected
              ? (isDark ? Colors.white : Colors.black)
              : Colors.transparent,
          width: 2.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _buildRuleCard({
    required String number,
    required String title,
    required String desc,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFFFFD600) : const Color(0xFFCBD5E1),
          width: 2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
            foregroundColor: isDark ? Colors.black : Colors.white,
            child: Text(
              number,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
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
                const SizedBox(height: 4),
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
      ),
    );
  }
}

