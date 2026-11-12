import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/tts_service.dart';
import '../../models/health_record.dart';
import '../../providers/health_provider.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  int _systolic = 120; // Büyük Tansiyon
  int _diastolic = 80; // Küçük Tansiyon
  int _pulse = 72;     // Nabız
  int _bloodSugar = 100; // Şeker (mg/dL)

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final records = ref.watch(healthProvider);
    final latest = records.isNotEmpty ? records.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sağlık Takibim'),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 32),
            onPressed: () {
              if (latest != null) {
                TtsService().speak(
                  'Son sağlık ölçümünüz: Büyük tansiyon ${latest.systolic}, '
                  'Küçük tansiyon ${latest.diastolic}, Nabız ${latest.pulse}. '
                  'Durum: ${latest.bloodPressureStatus}.',
                );
              } else {
                TtsService().speak('Kayıtlı tansiyon ölçümünüz bulunmuyor.');
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // Son Ölçüm Özeti Kartı
            if (latest != null)
              _buildLatestRecordCard(latest, isDark)
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFFFFD600) : Colors.black, width: 2),
                ),
                child: const Text(
                  'Henüz kayıtlı ölçüm yok. Aşağıdan yeni ölçüm kaydedebilirsiniz.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),

            const SizedBox(height: 24),

            const SemanticHeader(
              title: 'Yeni Ölçüm Ekle',
              subtitle: 'Artı ve eksi butonlarıyla tansiyon ve nabzınızı ayarlayınız',
            ),

            const SizedBox(height: 12),

            // Büyük Tansiyon Ayarlayıcı
            _buildNumberStepper(
              label: 'Büyük Tansiyon (Systolic)',
              value: _systolic,
              unit: 'mmHg',
              isDark: isDark,
              onDecrement: () => setState(() => _systolic = (_systolic - 5).clamp(70, 240)),
              onIncrement: () => setState(() => _systolic = (_systolic + 5).clamp(70, 240)),
            ),

            const SizedBox(height: 12),

            // Küçük Tansiyon Ayarlayıcı
            _buildNumberStepper(
              label: 'Küçük Tansiyon (Diastolic)',
              value: _diastolic,
              unit: 'mmHg',
              isDark: isDark,
              onDecrement: () => setState(() => _diastolic = (_diastolic - 5).clamp(40, 160)),
              onIncrement: () => setState(() => _diastolic = (_diastolic + 5).clamp(40, 160)),
            ),

            const SizedBox(height: 12),

            // Nabız Ayarlayıcı
            _buildNumberStepper(
              label: 'Nabız (Kalp Atışı)',
              value: _pulse,
              unit: 'atım/dk',
              isDark: isDark,
              onDecrement: () => setState(() => _pulse = (_pulse - 2).clamp(40, 180)),
              onIncrement: () => setState(() => _pulse = (_pulse + 2).clamp(40, 180)),
            ),

            const SizedBox(height: 20),

            // Ölçümü Kaydet Butonu
            AccessibleButton(
              label: 'BU ÖLÇÜMÜ KAYDET',
              icon: Icons.check_circle_rounded,
              backgroundColor: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
              textColor: isDark ? Colors.black : Colors.white,
              onPressed: () {
                final newRecord = HealthRecord(
                  id: 'health_${DateTime.now().millisecondsSinceEpoch}',
                  timestamp: DateTime.now(),
                  systolic: _systolic,
                  diastolic: _diastolic,
                  pulse: _pulse,
                  bloodSugar: _bloodSugar,
                  note: 'Manuel ölçüm',
                );

                ref.read(healthProvider.notifier).addRecord(newRecord);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ölçüm başarıyla kaydedildi.')),
                );
              },
            ),

            const SizedBox(height: 28),

            const SemanticHeader(
              title: 'Geçmiş Ölçümlerim',
              subtitle: 'En son yaptığınız ölçümler burada listelenir',
            ),

            const SizedBox(height: 10),

            ...records.map((rec) => _buildHistoryItem(rec, isDark)),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestRecordCard(HealthRecord record, bool isDark) {
    final isNormal = record.isNormal;
    final statusColor = isNormal
        ? (isDark ? const Color(0xFF00E676) : AppColors.successGreen)
        : (isDark ? const Color(0xFFFF1744) : AppColors.emergencyRed);

    final timeStr = _formatDate(record.timestamp);

    return Semantics(
      label: 'Son ölçüm: ${record.systolic} bölü ${record.diastolic} mmHg. '
          'Nabız ${record.pulse}. Durum: ${record.bloodPressureStatus}. Tarih: $timeStr.',
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161F28) : const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: statusColor, width: 3),
        ),
        child: Column(
          children: [
            Text(
              'SON ÖLÇÜM ($timeStr)',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    const Text('Tansiyon', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      '${record.systolic} / ${record.diastolic}',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: isDark ? const Color(0xFFFFD600) : Colors.black,
                      ),
                    ),
                    const Text('mmHg', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                ),
                Container(width: 2, height: 60, color: Colors.grey.shade400),
                Column(
                  children: [
                    const Text('Nabız', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      '${record.pulse}',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: isDark ? const Color(0xFF00E5FF) : AppColors.primaryBlue,
                      ),
                    ),
                    const Text('atım/dk', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusColor, width: 2),
              ),
              child: Text(
                record.bloodPressureStatus.toUpperCase(),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberStepper({
    required String label,
    required int value,
    required String unit,
    required bool isDark,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFFFFD600) : Colors.black, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Text(
                  '$value $unit',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
          // Eksi Butonu
          IconButton(
            icon: const Icon(Icons.remove_circle, size: 44),
            color: isDark ? const Color(0xFFFFD600) : Colors.black87,
            onPressed: onDecrement,
            tooltip: 'Azalt',
          ),
          const SizedBox(width: 8),
          // Artı Butonu
          IconButton(
            icon: const Icon(Icons.add_circle, size: 44),
            color: isDark ? const Color(0xFFFFD600) : Colors.black87,
            onPressed: onIncrement,
            tooltip: 'Arttır',
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(HealthRecord record, bool isDark) {
    final dateStr = _formatDate(record.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white38 : Colors.black26, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${record.systolic} / ${record.diastolic} mmHg',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              Text(
                dateStr,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
            ],
          ),
          Text(
            'Nabız: ${record.pulse}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    try {
      return DateFormat('d MMMM, HH:mm', 'tr_TR').format(date);
    } catch (_) {
      const months = [
        'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
        'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
      ];
      final month = months[date.month - 1];
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '${date.day} $month, $hour:$minute';
    }
  }
}

