import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/tts_service.dart';
import '../../models/medication_reminder.dart';
import '../../providers/medication_provider.dart';
import '../../providers/emergency_provider.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';
import 'add_medication_dialog.dart';

class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final medications = ref.watch(medicationProvider);
    final contacts = ref.watch(emergencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('İlaçlarım ve Hatırlatıcılar'),
        actions: [
          // Tüm listeyi seslendir
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 32),
            onPressed: () {
              if (medications.isEmpty) {
                TtsService().speak('Kayıtlı ilacınız bulunmamaktadır.');
              } else {
                final text = medications.map((m) => m.spokenDescription).join(' ');
                TtsService().speak('İlaç listeniz: $text');
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // İnternetsiz Yerel Güvence Bandı
            Semantics(
              label: 'Önemli bilgi: İlaç alarmlarınız telefonunuzun yerel saatine bağlıdır. İnternet kapalıyken de çalar.',
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B2838) : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
                    width: 2.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.offline_pin_rounded,
                      color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
                      size: 36,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'İnternetiniz olmasa bile ilaç alarmlarınız zamanında yüksek sesle çalacaktır.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0C4A6E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Anlık Bildirim Test Butonu
            AccessibleButton(
              label: 'Yerel Bildirimi Şimdi Test Et',
              icon: Icons.notifications_active_rounded,
              minHeight: 52,
              backgroundColor: isDark ? const Color(0xFF263238) : const Color(0xFFECEFF1),
              textColor: isDark ? const Color(0xFFFFD600) : Colors.black87,
              borderColor: isDark ? const Color(0xFFFFD600) : Colors.black45,
              onPressed: () async {
                await NotificationService().showInstantTestNotification(
                  title: 'İlaç Vakti Hatırlatması',
                  body: 'Sabah Tansiyon İlacı (Kırmızı kutu) - Yerel bildirim çalışıyor.',
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Test bildirimi cihazınıza gönderildi!'),
                    ),
                  );
                }
              },
            ),

            const SizedBox(height: 20),

            const SemanticHeader(
              title: 'Günlük İlaçlarım',
              subtitle: 'Karışıklığı önlemek için ilaç kutusu rengine ve vaktine dikkat ediniz',
            ),

            const SizedBox(height: 10),

            if (medications.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'Henüz kayıtlı bir ilaç yok.\nAşağıdaki butona dokunarak ilk ilacınızı ekleyebilirsiniz.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ),
              )
            else
              ...medications.map((med) => _buildMedicationCard(context, ref, med, isDark, contacts)),

            const SizedBox(height: 24),

            // Yeni İlaç Ekle Butonu
            AccessibleButton(
              label: 'YENİ İLAÇ HATIRLATICISI EKLE',
              icon: Icons.add_alarm_rounded,
              backgroundColor: isDark ? const Color(0xFFFFD600) : AppColors.primaryTeal,
              textColor: isDark ? Colors.black : Colors.white,
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AddMedicationDialog(
                    onSave: (newMed) {
                      ref.read(medicationProvider.notifier).addMedication(newMed);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${newMed.name} başarıyla eklendi ve alarmı kuruldu.'),
                        ),
                      );
                    },
                  ),
                );
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicationCard(
    BuildContext context,
    WidgetRef ref,
    MedicationReminder med,
    bool isDark,
    List<dynamic> contacts,
  ) {
    // Son kullanma tarihi geçmişse kırmızı ikaz
    final isExpired = med.isExpired;
    final cardBorder = isExpired
        ? (isDark ? const Color(0xFFFF1744) : AppColors.emergencyRed)
        : (med.isTaken
            ? (isDark ? const Color(0xFF00E676) : AppColors.successGreen)
            : (isDark ? const Color(0xFFFFD600) : Colors.black));

    return Semantics(
      label: med.spokenDescription,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isExpired
              ? (isDark ? const Color(0xFF330808) : const Color(0xFFFFEBEE))
              : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cardBorder, width: isExpired ? 4 : 3),
          boxShadow: const [
            BoxShadow(color: Colors.black12, offset: Offset(0, 3), blurRadius: 6),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. SON KULLANMA TARİHİ UYARISI (HAYATİ TEHLİKE ÖNLEME)
            if (isExpired) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.emergencyRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.dangerous_rounded, color: Colors.white, size: 30),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'DİKKAT: Bu ilacın son kullanma tarihi GEÇMİŞTİR! Asla içmeyiniz.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 2. Üst Satır: Vakit Rozeti + Saat + Silme
            Row(
              children: [
                // Vakit ve Saat Rozeti
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cardBorder, width: 2),
                  ),
                  child: Column(
                    children: [
                      Text(
                        med.timeSlot.toUpperCase(),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                        ),
                      ),
                      Text(
                        med.formattedTime,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // İlaç Adı ve Ne İçin Kullanıldığı
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        med.name,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Amaç Etiketi
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF2B3A4A) : const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          med.purpose,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Sesli Oku Butonu (Gözlüğü yanında olmayanlar için)
                IconButton(
                  icon: const Icon(Icons.volume_up_rounded, size: 34),
                  color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                  tooltip: 'İlacın Tarifini Sesli Dinle',
                  onPressed: () {
                    TtsService().speak(med.spokenDescription);
                  },
                ),

                // Silme Butonu
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 28),
                  color: isDark ? Colors.white54 : Colors.black45,
                  tooltip: 'İlacı Sil',
                  onPressed: () {
                    ref.read(medicationProvider.notifier).deleteMedication(med.id);
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 3. Görsel Tanımlama (Kutu Rengi ve Şekli) - Karışıklığı Önler
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black54 : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black26),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.palette_rounded,
                    size: 24,
                    color: _getColorTagColor(med.colorTag),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Görünüm: ${med.visualDescription} (${med.dosage} - ${med.mealRelation})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 4. "İlacı İçtim / İçmedim" Büyük Onay Butonu
            ElevatedButton.icon(
              onPressed: isExpired
                  ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('UYARI: Tarihi geçmiş ilacı alamazsınız!'),
                          backgroundColor: AppColors.emergencyRed,
                        ),
                      );
                    }
                  : () {
                      ref.read(medicationProvider.notifier).toggleTaken(med.id);
                    },
              icon: Icon(
                med.isTaken ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 32,
              ),
              label: Text(
                med.isTaken ? 'İLAÇ ALINDI (TEBRİKLER)' : 'İLAÇ HENÜZ ALINMADI (İÇTİM YAP)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 58),
                backgroundColor: med.isTaken
                    ? (isDark ? const Color(0xFF00E676) : AppColors.successGreen)
                    : (isDark ? const Color(0xFF333333) : const Color(0xFFE2E8F0)),
                foregroundColor: med.isTaken
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white : Colors.black87),
                side: BorderSide(color: cardBorder, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),

            // 5. Aileye Otomatik Haber Ver (Uzaktan Aile Takibi)
            if (med.isTaken && contacts.isNotEmpty) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                icon: const Icon(Icons.send_rounded, size: 22),
                label: Text(
                  'Aileme Haber Ver (SMS Gönder)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                  ),
                ),
                onPressed: () async {
                  final primary = contacts.first;
                  final Uri smsUri = Uri(
                    scheme: 'sms',
                    path: primary.phoneNumber,
                    queryParameters: {'body': med.familyNotificationMessage},
                  );
                  if (await canLaunchUrl(smsUri)) {
                    await launchUrl(smsUri);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getColorTagColor(String tag) {
    switch (tag.toLowerCase()) {
      case 'kırmızı':
        return Colors.red;
      case 'mavi':
        return Colors.blue;
      case 'sarı':
        return Colors.amber;
      case 'yeşil':
        return Colors.green;
      case 'mor':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}
