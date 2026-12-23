import 'dart:async';
import 'dart:io' show Platform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../providers/elder_session_provider.dart';
import '../../../../data/repositories/medications_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/services/tts_service.dart';
import '../../core/services/notification_service.dart';
import '../../models/medication_reminder.dart';
import '../../providers/firebase_mark_taken_provider.dart';
import '../../providers/firebase_daily_doses_provider.dart';
import '../../providers/firebase_medications_provider.dart';
import '../../providers/firebase_health_records_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/accessible_card.dart';
import '../medications/medications_screen.dart';
import '../emergency/emergency_screen.dart';
import '../health/health_screen.dart';
import '../settings/settings_screen.dart';
import '../magnifier/magnifier_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final medicationsAsync = ref.watch(firebaseMedicationsProvider);
    final elderName = ref.watch(elderNameProvider).asData?.value ?? '';
    ref.listen(firebaseMedicationsProvider, (_, next) async {
      if (next.isLoading || next.hasError) return;
      if (kIsWeb || !Platform.isAndroid) return;
      try {
        await NotificationService().syncToday(
          next.asData?.value ?? const [],
          family: ref.read(elderFamilyIdProvider),
          uid: ref.read(elderUidProvider),
        );
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Alarm kurulamadı. İzinleri kontrol edin.',
            ),
          ),
        );
      }
    });

    final medicationsReady =
        !medicationsAsync.isLoading && !medicationsAsync.hasError;

    final medications = medicationsReady
        ? medicationsAsync.requireValue
        : <MedicationReminder>[];
    final healthRecordsAsync = ref.watch(firebaseHealthRecordsProvider);

    final healthSubtitle = healthRecordsAsync.when(
      loading: () => 'Sağlık kayıtları yükleniyor...',
      error: (error, stack) => 'Sağlık kayıtları yüklenemedi.',
      data: (records) {
        if (records.isEmpty) {
          return 'Tansiyon, nabız ve kan şekeri';
        }

        final latest = records.first;

        if (latest.summary.isEmpty) {
          return 'Ölçüm bilgisi bulunamadı';
        }

        return 'Son ölçüm: ${latest.summary}';
      },
    );
    ref.watch(settingsProvider);

    final now = DateTime.now();
    final String dateString = _formatTurkishDate(now);

    // İlaç durumu özeti
    final int totalMeds = medications.length;
    final int takenMeds = medications.where((m) => m.isTaken).length;
    final int pendingMeds = medications.where((m) => m.isPending).length;
    final int skippedMeds = medications.where((m) => m.isSkipped).length;
    final int missedMeds = medications.where((m) => m.isMissed).length;

    // Sıradaki alınacak ilk ilaç
    final MedicationReminder? nextMed = medications
        .cast<MedicationReminder?>()
        .firstWhere(
          (m) => m != null && m.isPending && !m.isExpired,
          orElse: () => null,
        );

    const emptyPlan = 'Bugün için planlanmış ilaç yok.';
    final summary = [
      if (takenMeds > 0) '$takenMeds alındı',
      if (pendingMeds > 0) '$pendingMeds bekliyor',
      if (missedMeds > 0) '$missedMeds gecikti',
      if (skippedMeds > 0) '$skippedMeds atlandı',
    ].join(', ');

    return Scaffold(
      bottomNavigationBar: nextMed == null ? null : DoseAlert(
        key: ValueKey((nextMed.id, nextMed.formattedTime)),
        time: nextMed.formattedTime,
        dueIn: DateTime(now.year, now.month, now.day, nextMed.hour, nextMed.minute).difference(now),
      ),
      appBar: AppBar(
        title: const Text(AppStrings.appName),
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
                    ? 'Sıradaki ilacınız: ${nextMed.spokenDescription}'
                    : takenMeds == totalMeds
                    ? ''
                    : pendingMeds > 0
                    ? 'Bekleyen ilaçların son kullanma tarihini kontrol edin.'
                    : 'İlaç listenizi kontrol edin.';
                final textToRead =
                    'Bugün $dateString. $summary. '
                    '$nextText';
                TtsService().speak(
                  context,
                  !medicationsReady
                      ? 'İlaç bilgileri şu anda kullanılamıyor.'
                      : medications.isEmpty
                      ? emptyPlan
                      : textToRead,
                );
              },
            ),
          ),
          // Hızlı Yüksek Kontrast Geçişi Butonu
          Semantics(
            label: isDark
                ? 'Açık temaya geç'
                : 'Yüksek kontrast sarı siyah moda geç',
            button: true,
            child: IconButton(
              icon: Icon(isDark ? Icons.light_mode : Icons.contrast, size: 32),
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
            if (elderName.isNotEmpty) ...[
              Semantics(
                header: true,
                child: Text(
                  elderName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(dateString, style: theme.textTheme.titleMedium),

            const SizedBox(height: 10),

            // SIRADAKİ İLAÇ BÜYÜK ODAK PANOSU (İLAÇ KARIŞIKLIĞINI ÖNLEYEN EN ÖNEMLİ KART)
            if (medicationsAsync.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (medicationsAsync.hasError)
              Column(
                children: [
                  const Text('İlaç bilgileri yüklenemedi.'),
                  TextButton(
                    onPressed: () {
                      ref.invalidate(firebaseDailyDosesProvider);
                      ref.invalidate(firebaseHealthRecordsProvider);
                    },
                    child: const Text('TEKRAR DENE'),
                  ),
                ],
              )
            else if (medications.isEmpty)
              const Text(
                emptyPlan,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              )
            else if (nextMed != null)
              _buildNextMedicationFocusCard(context, ref, nextMed, isDark)
            else if (takenMeds == totalMeds)
              _buildAllMedsTakenBanner(isDark)
            else
              Text(
                pendingMeds > 0
                    ? 'Bekleyen ilaçların son kullanma tarihini kontrol edin.'
                    : '$summary. İlaç listenizi kontrol edin.',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

            const SizedBox(height: 16),

            // 1. ACİL DURUM BUTONU (112 VE ÇOCUKLARIMI ARAMA)
            AccessibleCard(
              title: AppStrings.menuEmergency,
              subtitle: '112 veya yakınlarım',
              icon: Icons.emergency,
              cardColor: isDark ? const Color(0xFF970017) : const Color(0xFFBD1021),
              borderColor: isDark ? Colors.white : const Color(0xFF920016),
              foregroundColor: Colors.white,
              iconColor: Colors.white,
              semanticHint: AppStrings.menuEmergencyHint,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UncontrolledProviderScope(
                      container: ProviderScope.containerOf(
                        context,
                        listen: false,
                      ),
                      child: const EmergencyScreen(),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // 2. İLAÇLARIM VE HATIRLATICILAR (TAM LİSTE & VAKİTLER)
            AccessibleCard(
              title: AppStrings.menuMedications,
              subtitle: !medicationsReady
                  ? null
                  : medications.isEmpty
                  ? 'İlaç ve hatırlatıcı ekleyin'
                  : nextMed == null && pendingMeds == 0
                  ? 'İlaç saatlerini görün'
                  : summary,
              icon: Icons.medication_rounded,
              cardColor: isDark
                  ? const Color(0xFF14241B)
                  : const Color(0xFFE8F5E9),
              borderColor: isDark
                  ? const Color(0xFF00E676)
                  : AppColors.successGreen,
              iconColor: isDark
                  ? const Color(0xFF00E676)
                  : AppColors.successGreen,
              semanticHint: 'Tüm ilaç listenizi ve son kullanma tarihlerini görmek için dokunun.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UncontrolledProviderScope(
                      container: ProviderScope.containerOf(
                        context,
                        listen: false,
                      ),
                      child: const MedicationsScreen(),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // 3. Kutudan ilaç adı okuma
            AccessibleCard(
              title: 'İlaç Adını Dinle',
              icon: Icons.record_voice_over_rounded,
              cardColor: isDark
                  ? const Color(0xFF262208)
                  : const Color(0xFFFFFBEB),
              borderColor: isDark
                  ? const Color(0xFFFFD600)
                  : const Color(0xFFD97706),
              iconColor: isDark
                  ? const Color(0xFFFFD600)
                  : const Color(0xFFD97706),
              semanticHint: 'Kutunun fotoğrafını çekin veya galeriden seçin.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MagnifierScreen(
                      loadCards: () => MedicationsRepository().currentCards(
                        ref.read(elderFamilyIdProvider),
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // 4. SAĞLIK TAKİBİ (TANSİYON & ŞEKER)
            AccessibleCard(
              title: AppStrings.menuHealth,
              subtitle: healthSubtitle,
              icon: Icons.favorite_rounded,
              cardColor: isDark
                  ? const Color(0xFF132035)
                  : const Color(0xFFE3F2FD),
              borderColor: isDark
                  ? const Color(0xFF00E5FF)
                  : AppColors.primaryBlue,
              iconColor: isDark
                  ? const Color(0xFF00E5FF)
                  : AppColors.primaryBlue,
              semanticHint:
                  'Tansiyon ve sağlık kayıtlarınızı incelemek için dokunun.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => UncontrolledProviderScope(
                      container: ProviderScope.containerOf(
                        context,
                        listen: false,
                      ),
                      child: const HealthScreen(),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // 5. GÖRÜNÜM VE YAZI BOYUTU
            AccessibleCard(
              title: 'Yazı Boyutu ve Görünüm',
              subtitle: 'Yazıları büyütün veya gece modunu açın',
              icon: Icons.accessibility_new_rounded,
              cardColor: isDark
                  ? const Color(0xFF222222)
                  : const Color(0xFFF1F5F9),
              borderColor: isDark
                  ? const Color(0xFFFFD600)
                  : const Color(0xFF334155),
              iconColor: isDark
                  ? const Color(0xFFFFD600)
                  : const Color(0xFF334155),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),

            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 60),
                foregroundColor: theme.colorScheme.onSurface,
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Çıkış yap', style: TextStyle(fontSize: 21)),
              onPressed: () async {
                final leave = await showDialog<bool>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                    scrollable: true,
                    title: const Text('Çıkış yapılsın mı?'),
                    content: const Text(
                      'Hatırlatmalar duracak. Yeniden bağlanmak için '
                      'ailenizden yeni bir kod almanız gerekir.',
                      style: TextStyle(fontSize: 20),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: const Text('Evet, çıkış yap'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialog, false),
                        child: const Text('Vazgeç'),
                      ),
                    ],
                  ),
                );
                if (leave != true || !context.mounted) return;
                try {
                  await FirebaseAuth.instance.signOut();
                } catch (_) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Çıkış yapılamadı. Tekrar deneyin.')),
                  );
                }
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
      label: 'Sıradaki ilaç: ${med.spokenDescription}',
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
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  children: [
                    const Icon(
                      Icons.alarm,
                      color: AppColors.successGreen,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'SIRADAKİ İLACINIZ (${med.timeSlot.toUpperCase()})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: isDark
                            ? const Color(0xFF00E676)
                            : AppColors.successGreen,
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
              [med.purpose, med.visualDescription, med.note]
                  .whereType<String>()
                  .where((v) => v.isNotEmpty && v != 'Belirtilmedi')
                  .join(' • '),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? const Color(0xFFFFD600)
                    : const Color(0xFF15803D),
              ),
            ),

            const SizedBox(height: 14),

            // Tek Dokunuşla "İlacımı Aldım" Butonu
            ElevatedButton.icon(
              onPressed: () async {
                try {
                  await ref.read(firebaseMarkTakenProvider)(med.id);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Ilac alimi kaydedilemedi. Tekrar deneyiniz.',
                        ),
                      ),
                    );
                  }
                  return;
                }

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${med.name} alındı olarak kaydedildi. Şifalar dileriz.',
                    ),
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
                backgroundColor: isDark
                    ? const Color(0xFF00E676)
                    : AppColors.successGreen,
                foregroundColor: isDark ? Colors.black : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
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
          Icon(
            Icons.sentiment_very_satisfied_rounded,
            size: 36,
            color: AppColors.primaryBlue,
          ),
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
        'Ocak',
        'Şubat',
        'Mart',
        'Nisan',
        'Mayıs',
        'Haziran',
        'Temmuz',
        'Ağustos',
        'Eylül',
        'Ekim',
        'Kasım',
        'Aralık',
      ];
      const days = [
        'Pazartesi',
        'Salı',
        'Çarşamba',
        'Perşembe',
        'Cuma',
        'Cumartesi',
        'Pazar',
      ];
      final monthName = months[date.month - 1];
      final dayName = days[date.weekday - 1];
      return '${date.day} $monthName ${date.year}, $dayName';
    }
  }
}

/// Android'in geçici uyarısı kapansa da ana ekranda bekleyen saati göster.
class DoseAlert extends StatefulWidget {
  const DoseAlert({super.key, required this.time, required this.dueIn});
  final String time;
  final Duration dueIn;

  @override
  State<DoseAlert> createState() => _DoseAlertState();
}

class _DoseAlertState extends State<DoseAlert> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.dueIn > Duration.zero) {
      _timer = Timer(widget.dueIn, () => setState(() => _timer = null));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_timer != null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(8),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFFFD600),
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(64),
          ),
          icon: const Icon(Icons.alarm, size: 32),
          label: Text(
            '${widget.time} · İlaç saati\nİlaçlarımı göster',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MedicationsScreen()),
          ),
        ),
      ),
    );
  }
}
