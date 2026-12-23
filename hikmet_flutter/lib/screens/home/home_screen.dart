import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/tts_service.dart';
import '../../models/medication_reminder.dart';
import '../../providers/medication_provider.dart';
import '../../providers/health_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/accessible_card.dart';
import '../../widgets/semantic_header.dart';
import '../medications/medications_screen.dart';
import '../emergency/emergency_screen.dart';
import '../health/health_screen.dart';
import '../wisdom/wisdom_screen.dart';
import '../settings/settings_screen.dart';
import '../magnifier/magnifier_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final medications = ref.watch(medicationProvider);
    final healthRecords = ref.watch(healthProvider);
    final settings = ref.watch(settingsProvider);

    final now = DateTime.now();
    final String dateString = _formatTurkishDate(now);

    // İlaç durumu özeti
    final int totalMeds = medications.length;
    final int takenMeds = medications.where((m) => m.isTaken).length;
    final int pendingMeds = totalMeds - takenMeds;

    // Sıradaki alınacak ilk ilaç
    final MedicationReminder? nextMed = medications.cast<MedicationReminder?>().firstWhere(
          (m) => m != null && !m.isTaken,
          orElse: () => null,
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hikmet Yaşlı Asistanı'),
        actions: [
          // Sayfayı Sesli Oku Butonu (TalkBack / TTS)
          Semantics(
            label: 'Ekranı sesli oku',
            hint: 'Bu ekrandaki tüm özet bilgileri sesli olarak dinlemek için dokunun',
            button: true,
            child: IconButton(
              icon: const Icon(Icons.volume_up_rounded, size: 34),
              onPressed: () {
                final nextText = nextMed != null
                    ? 'Sıradaki ilacınız: ${nextMed.formattedTime} saatinde ${nextMed.name}. ${nextMed.visualDescription}.'
                    : 'Bugün için bekleyen ilacınız kalmadı.';
                final textToRead =
                    'Hikmet uygulamasına hoş geldiniz. Bugün $dateString. '
                    '$totalMeds ilaçtan $takenMeds tanesi alındı, $pendingMeds tanesi bekliyor. '
                    '$nextText';
                TtsService().speak(textToRead);
              },
            ),
          ),
          // Hızlı Yüksek Kontrast Geçişi Butonu
          Semantics(
            label: isDark ? 'Açık temaya geç' : 'Yüksek kontrast sarı siyah moda geç',
            button: true,
            child: IconButton(
              icon: Icon(
                isDark ? Icons.light_mode : Icons.contrast,
                size: 32,
              ),
              onPressed: () {
                ref.read(settingsProvider.notifier).toggleHighContrast();
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // Selamlama ve Tarih Başlığı (Semantic Header)
            SemanticHeader(
              title: 'Hayırlı Günler',
              subtitle: dateString,
            ),

            const SizedBox(height: 10),

            // SIRADAKİ İLAÇ BÜYÜK ODAK PANOSU (İLAÇ KARIŞIKLIĞINI ÖNLEYEN EN ÖNEMLİ KART)
            if (nextMed != null)
              _buildNextMedicationFocusCard(context, ref, nextMed, isDark)
            else
              _buildAllMedsTakenBanner(isDark),

            const SizedBox(height: 16),

            // 1. ACİL DURUM BUTONU (112 VE ÇOCUKLARIMI ARAMA)
            AccessibleCard(
              title: 'Acil Durum (112 & Ailem)',
              subtitle: '112 Ambulans veya evlatlarınızı tek dokunuşla arayın',
              icon: Icons.emergency,
              cardColor: isDark ? const Color(0xFF2A0808) : const Color(0xFFFFEBEE),
              borderColor: isDark ? const Color(0xFFFF1744) : AppColors.emergencyRed,
              iconColor: isDark ? const Color(0xFFFF1744) : AppColors.emergencyRed,
              semanticHint: 'Acil durum sayfasına gider. 112 ambulansı aramak için dokunun.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EmergencyScreen()),
                );
              },
            ),

            const SizedBox(height: 16),

            // 2. İLAÇLARIM VE HATIRLATICILAR (TAM LİSTE & VAKİTLER)
            AccessibleCard(
              title: 'İlaçlarım ve Hatırlatıcılar',
              subtitle: '$totalMeds ilaçtan $takenMeds alındı, $pendingMeds bekliyor',
              icon: Icons.medication_rounded,
              cardColor: isDark ? const Color(0xFF14241B) : const Color(0xFFE8F5E9),
              borderColor: isDark ? const Color(0xFF00E676) : AppColors.successGreen,
              iconColor: isDark ? const Color(0xFF00E676) : AppColors.successGreen,
              semanticHint: 'Tüm ilaç listenizi ve son kullanma tarihlerini görmek için dokunun.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MedicationsScreen()),
                );
              },
            ),

            const SizedBox(height: 16),

            // 3. İLAÇ KUTUSU BÜYÜTECİ VE IŞIK (GÖZLÜĞÜ OLMAYAN YAŞLILAR İÇİN)
            AccessibleCard(
              title: 'İlaç Kutusu Büyüteci',
              subtitle: 'Gözlüksüz kutu okuma ve son kullanma tarihi kontrolü',
              icon: Icons.zoom_in_rounded,
              cardColor: isDark ? const Color(0xFF262208) : const Color(0xFFFFFBEB),
              borderColor: isDark ? const Color(0xFFFFD600) : const Color(0xFFD97706),
              iconColor: isDark ? const Color(0xFFFFD600) : const Color(0xFFD97706),
              semanticHint: 'İlaç kutusundaki yazıları ve son kullanma tarihini büyütmek için dokunun.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MagnifierScreen()),
                );
              },
            ),

            const SizedBox(height: 16),

            // 4. SAĞLIK TAKİBİ (TANSİYON & ŞEKER)
            AccessibleCard(
              title: 'Sağlık Takibim (Tansiyon)',
              subtitle: healthRecords.isNotEmpty
                  ? 'Son Tansiyon: ${healthRecords.first.systolic}/${healthRecords.first.diastolic} mmHg'
                  : 'Henüz ölçüm kaydedilmedi',
              icon: Icons.favorite_rounded,
              cardColor: isDark ? const Color(0xFF132035) : const Color(0xFFE3F2FD),
              borderColor: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
              iconColor: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
              semanticHint: 'Tansiyon ve sağlık kayıtlarınızı incelemek için dokunun.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HealthScreen()),
                );
              },
            ),

            const SizedBox(height: 16),

            // 5. GÜNÜN HİKMETİ
            AccessibleCard(
              title: 'Günün Hikmeti ve Tavsiyeler',
              subtitle: 'Günün sağlık ipuçları ve sesli tavsiyeler',
              icon: Icons.auto_stories_rounded,
              cardColor: isDark ? const Color(0xFF23132B) : const Color(0xFFF3E5F5),
              borderColor: isDark ? const Color(0xFFFFD600) : AppColors.purpleCard,
              iconColor: isDark ? const Color(0xFFFFD600) : AppColors.purpleCard,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WisdomScreen()),
                );
              },
            ),

            const SizedBox(height: 16),

            // 6. GÖRÜNÜM VE YAZI BOYUTU
            AccessibleCard(
              title: 'Yazı Boyutu ve Görünüm',
              subtitle: 'Yazıları büyüt veya sarı-siyah kontrasta geç',
              icon: Icons.accessibility_new_rounded,
              cardColor: isDark ? const Color(0xFF222222) : const Color(0xFFF1F5F9),
              borderColor: isDark ? const Color(0xFFFFD600) : const Color(0xFF334155),
              iconColor: isDark ? const Color(0xFFFFD600) : const Color(0xFF334155),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  /// Sıradaki ilacı gösteren dev odak paneli (İlaç karışıklığını sıfıra indirir)
  Widget _buildNextMedicationFocusCard(
    BuildContext context,
    WidgetRef ref,
    MedicationReminder med,
    bool isDark,
  ) {
    return Semantics(
      label: 'Sıradaki ilaç: ${med.formattedTime} saatinde ${med.name}. '
          'Görünüm: ${med.visualDescription}. ${med.purpose}.',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2818) : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark ? const Color(0xFF00E676) : AppColors.successGreen,
            width: 3.5,
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.alarm, color: AppColors.successGreen, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      'SIRADAKİ İLACINIZ (${med.timeSlot.toUpperCase()})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isDark ? const Color(0xFF00E676) : AppColors.successGreen,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                Text(
                  med.formattedTime,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: isDark ? const Color(0xFFFFD600) : Colors.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // İlaç Adı
            Text(
              med.name,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 4),

            // Amaç ve Görünüm Tarifi (Gözlük takmayan yaşlı için net anlatım)
            Text(
              '${med.purpose} • ${med.visualDescription}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFFFFD600) : const Color(0xFF15803D),
              ),
            ),

            const SizedBox(height: 14),

            // Tek Dokunuşla "İlacımı Aldım" Butonu
            ElevatedButton.icon(
              onPressed: () {
                ref.read(medicationProvider.notifier).toggleTaken(med.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${med.name} alındı olarak kaydedildi. Şifalar dileriz.'),
                    backgroundColor: AppColors.successGreen,
                  ),
                );
              },
              icon: const Icon(Icons.check_circle_rounded, size: 30),
              label: const Text(
                'BU İLACI ŞİMDİ İÇTİM',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: isDark ? const Color(0xFF00E676) : AppColors.successGreen,
                foregroundColor: isDark ? Colors.black : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllMedsTakenBanner(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B2838) : const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
          width: 2.5,
        ),
      ),
      child: const Row(
        children: [
          Icon(Icons.sentiment_very_satisfied_rounded, size: 36, color: AppColors.primaryBlue),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Tebrikler! Bugün için planlanan tüm ilaçlarınızı aldınız.',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTurkishDate(DateTime date) {
    try {
      return DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(date);
    } catch (_) {
      const months = [
        'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
        'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
      ];
      const days = [
        'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'
      ];
      final monthName = months[date.month - 1];
      final dayName = days[date.weekday - 1];
      return '${date.day} $monthName ${date.year}, $dayName';
    }
  }
}
