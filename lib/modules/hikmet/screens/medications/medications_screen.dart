import '../../models/emergency_contact.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/emergency_provider.dart' show openSmsDraft;
import '../../core/constants/app_colors.dart';

import '../../core/services/tts_service.dart';
import '../../models/medication_reminder.dart';
import '../../providers/firebase_deactivate_medication_provider.dart';
import '../../providers/firebase_medications_provider.dart';
import '../../providers/firebase_add_medication_provider.dart';
import '../../providers/firebase_mark_taken_provider.dart';
import '../../providers/firebase_emergency_contacts_provider.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';
import 'add_medication_dialog.dart';

class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final medicationsAsync = ref.watch(firebaseMedicationsProvider);

    if (medicationsAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (medicationsAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('İlaçlarım')),
        body: Center(
          child: TextButton(
            onPressed: () => ref.invalidate(firebaseMedicationsProvider),
            child: const Text('İlaçlar yüklenemedi. Tekrar dene'),
          ),
        ),
      );
    }

    final medications = medicationsAsync.requireValue;
    final contactsAsync = ref.watch(firebaseEmergencyContactsProvider);

    final contacts = contactsAsync.isLoading || contactsAsync.hasError
        ? <EmergencyContact>[]
        : contactsAsync.requireValue;

    return Scaffold(
      appBar: AppBar(
        title: const Text('İlaçlarım ve Hatırlatıcılar'),
        actions: [
          // Tüm listeyi seslendir
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 32),
            onPressed: () {
              if (medications.isEmpty) {
                TtsService().speak(
                  context,
                  'Kayıtlı ilacınız bulunmamaktadır.',
                );
              } else {
                final text = medications
                    .map((m) => m.spokenDescription)
                    .join(' ');
                TtsService().speak(context, 'İlaç listeniz: $text');
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            const Text(
              'İlaç bilgileriniz aile hesabınızla eşitlenir. '
              'Bildirim ve alarm özellikleri henüz test aşamasındadır.',
              style: TextStyle(fontSize: 16),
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
              ...medications.map(
                (med) =>
                    _buildMedicationCard(context, ref, med, isDark, contacts),
              ),

            const SizedBox(height: 24),

            // Yeni İlaç Ekle Butonu
            AccessibleButton(
              label: 'YENİ İLAÇ HATIRLATICISI EKLE',
              icon: Icons.add_alarm_rounded,
              backgroundColor: isDark
                  ? const Color(0xFFFFD600)
                  : AppColors.primaryTeal,
              textColor: isDark ? Colors.black : Colors.white,
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => AddMedicationDialog(
                    onSave: (newMed) async {
                      await ref.read(firebaseAddMedicationProvider)(newMed);

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('İlaç başarıyla kaydedildi.'),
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
    final statusColor = switch (med.effectiveStatus) {
      'taken' => isDark ? const Color(0xFF00E676) : AppColors.successGreen,
      'missed' => isDark ? Colors.orangeAccent : Colors.deepOrange,
      'skipped' => isDark ? Colors.white70 : Colors.grey.shade700,
      _ => isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
    };

    final cardBorder = isExpired ? AppColors.emergencyRed : statusColor;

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
            BoxShadow(
              color: Colors.black12,
              offset: Offset(0, 3),
              blurRadius: 6,
            ),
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
                    Icon(
                      Icons.dangerous_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Vakit ve Saat Rozeti
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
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
                          color: isDark
                              ? const Color(0xFFFFD600)
                              : AppColors.primaryBlue,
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
                SizedBox(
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
                      if (med.hasPurpose) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2B3A4A)
                                : const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            med.purpose,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? const Color(0xFF00E5FF)
                                  : AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Sesli Oku Butonu (Gözlüğü yanında olmayanlar için)
                IconButton(
                  icon: const Icon(Icons.volume_up_rounded, size: 34),
                  color: isDark
                      ? const Color(0xFFFFD600)
                      : AppColors.primaryBlue,
                  tooltip: 'İlacın Tarifini Sesli Dinle',
                  onPressed: () {
                    TtsService().speak(context, med.spokenDescription);
                  },
                ),

                // Silme Butonu
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 28),
                  color: isDark ? Colors.white54 : Colors.black45,
                  tooltip: 'İlacı Sil',
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('İlacı Pasifleştir'),
                        content: Text(
                          '${med.name} ilacının tüm kullanım saatleri pasifleştirilecek. Devam etmek istiyor musunuz?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Vazgeç'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Pasifleştir'),
                          ),
                        ],
                      ),
                    );

                    if (confirmed != true || !context.mounted) return;

                    try {
                      await ref.read(firebaseDeactivateMedicationProvider)(
                        med.id,
                      );

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('İlaç pasifleştirildi.')),
                      );
                    } catch (e) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('İşlem başarısız. Tekrar deneyiniz.'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: statusColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Durum: ${med.statusLabel.toUpperCase()}',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (med.isTaken && med.takenAt != null)
                    Text(
                      'Alınma zamanı: ${TimeOfDay.fromDateTime(med.takenAt!.toLocal()).format(context)}',
                    ),
                  if (med.expiryDate != null)
                    Text(
                      'SKT: ${med.expiryDate!.month.toString().padLeft(2, '0')}/${med.expiryDate!.year}',
                    ),
                  if (med.note?.isNotEmpty == true) Text('Not: ${med.note}'),
                ],
              ),
            ),

            if (med.details.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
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
                        med.details,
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
            ],
            const SizedBox(height: 14),

            // 4. "İlacı İçtim / İçmedim" Büyük Onay Butonu
            ElevatedButton.icon(
              onPressed: isExpired
                  ? () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'UYARI: Tarihi geçmiş ilacı alamazsınız!',
                          ),
                          backgroundColor: AppColors.emergencyRed,
                        ),
                      );
                    }
                  : (med.isTaken || med.isSkipped)
                  ? null
                  : () async {
                      try {
                        await ref.read(firebaseMarkTakenProvider)(med.id);

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('İlaç alımı kaydedildi.'),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kayıt başarısız. Tekrar deneyiniz.'),
                          ),
                        );
                      }
                    },
              icon: Icon(
                isExpired
                    ? Icons.warning_rounded
                    : switch (med.effectiveStatus) {
                        'taken' => Icons.check_circle_rounded,
                        'skipped' => Icons.block_rounded,
                        'missed' => Icons.access_time_rounded,
                        _ => Icons.radio_button_unchecked_rounded,
                      },
                size: 32,
              ),
              label: Text(
                isExpired
                    ? 'SON KULLANMA TARİHİ GEÇMİŞ'
                    : switch (med.effectiveStatus) {
                        'taken' => 'İLAÇ ALINDI',
                        'skipped' => 'İLAÇ ATLANDI',
                        'missed' => 'GECİKEN ALIMI KAYDET',
                        _ => 'İLACIMI ALDIM',
                      },
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 58),
                backgroundColor: (med.isTaken || med.isSkipped)
                    ? (isDark
                          ? const Color(0xFF00E676)
                          : AppColors.successGreen)
                    : (isDark
                          ? const Color(0xFF333333)
                          : const Color(0xFFE2E8F0)),
                foregroundColor: (med.isTaken || med.isSkipped)
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white : Colors.black87),
                side: BorderSide(color: cardBorder, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            // 5. Aileye Otomatik Haber Ver (Uzaktan Aile Takibi)
            if (med.isTaken &&
                med.notifyFamilyOnTaken &&
                contacts.isNotEmpty) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                icon: const Icon(Icons.send_rounded, size: 22),
                label: Text(
                  'Aileme SMS taslağı hazırla',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? const Color(0xFFFFD600)
                        : AppColors.primaryBlue,
                  ),
                ),
                onPressed: () async {
                  final primary = contacts.firstWhere(
                    (c) => c.isPrimary,
                    orElse: () => contacts.first,
                  );
                  final Uri smsUri = Uri(
                    scheme: 'sms',
                    path: primary.phoneNumber,
                    queryParameters: {'body': med.familyNotificationMessage},
                  );
                  await openSmsDraft(context, smsUri);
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
