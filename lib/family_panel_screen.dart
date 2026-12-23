import 'dart:async';
import 'dart:convert';

import 'package:intl/intl.dart';

import 'data/repositories/medication_photo_repository.dart';

import 'package:material_ui/material_ui.dart';

import 'add_medication_screen.dart';
import 'medication_model.dart';
import 'medication_adapter.dart';
import 'data/repositories/intake_repository.dart';
import 'data/repositories/medications_repository.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'data/models/enums.dart';

class FamilyPanelScreen extends StatefulWidget {
  const FamilyPanelScreen({super.key, required this.familyId});

  final String familyId;
  @override
  State<FamilyPanelScreen> createState() => _FamilyPanelScreenState();
}

class _FamilyPanelScreenState extends State<FamilyPanelScreen> {
  late Stream<List<Medication>> _medications;
  late StreamSubscription<List<UsageLog>> _historySub;
  List<UsageLog>? _history;
  bool _historyError = false;
  final _photos = <String, ({DateTime? updated, String bytes})>{};
  Timer? _midnight;
  List<DoseItem> _dailyDoses = const [];

  @override
  void initState() {
    super.initState();

    _listenToday();
  }

  void _listenToday() {
    _medications = _watchFamilyMedications();
    _historySub = IntakeRepository()
        .watchHistory(widget.familyId)
        .map(
          (logs) => logs.map((log) {
            final time = log.takenAt?.toLocal();
            return UsageLog(
              id: log.docId,
              medicationId: log.medicationId,
              medicationName: log.medicationName,
              scheduledTime: '${log.scheduledDate} ${log.scheduledTime}',
              actionTime: time == null
                  ? 'Kaydediliyor'
                  : DateFormat('dd.MM.yyyy HH:mm').format(time),
              isTaken: log.status == IntakeStatus.taken,
              timestamp: time?.millisecondsSinceEpoch ?? 0,
            );
          }).toList(),
        )
        .listen(
          (logs) {
            if (mounted) {
              setState(() {
                _history = logs;
                _historyError = false;
              });
            }
          },
          onError: (Object _) {
            if (mounted) setState(() => _historyError = true);
          },
        );
    final now = DateTime.now();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        _historySub.cancel();
        setState(_listenToday);
      },
    );
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _historySub.cancel();
    super.dispose();
  }

  Future<void> _showDoseSelection(BuildContext context, Medication med) async {
    final medicationDoses = _dailyDoses
        .where((dose) => dose.medication.id == med.id)
        .toList();

    if (!context.mounted) return;

    if (medicationDoses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bugün için planlanmış ilaç saati bulunamadı.'),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(
                  med.customName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text('İşaretlemek istediğiniz dozu seçin'),
              ),
              ...medicationDoses.map((dose) {
                return ListTile(
                  leading: const Icon(Icons.access_time),
                  title: Text(dose.schedule.time),
                  enabled:
                      dose.status == DoseStatus.taken ||
                      (dose.status != DoseStatus.skipped &&
                          !dose.medication.isExpired()),
                  subtitle: Text(
                    dose.status == DoseStatus.taken
                        ? 'Alındı · Kaydı geri al'
                        : dose.medication.isExpired()
                        ? 'Son kullanma tarihi geçmiş'
                        : dose.status == DoseStatus.missed
                        ? 'Gecikti'
                        : dose.status.label,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final user = FirebaseAuth.instance.currentUser;

                    if (user == null) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        const SnackBar(content: Text('Oturum bulunamadı.')),
                      );
                      return;
                    }

                    try {
                      if (dose.status == DoseStatus.taken) {
                        await IntakeRepository().undo(
                          widget.familyId,
                          schedule: dose.schedule,
                          day: dose.scheduledAt,
                        );
                      } else {
                        await IntakeRepository().markTaken(
                          widget.familyId,
                          medication: dose.medication,
                          schedule: dose.schedule,
                          day: dose.scheduledAt,
                          uid: user.uid,
                          source: IntakeSource.family,
                        );
                      }

                      if (!sheetContext.mounted) return;

                      Navigator.pop(sheetContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('İlaç durumu başarıyla güncellendi.'),
                        ),
                      );
                    } catch (e) {
                      if (!sheetContext.mounted) return;

                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        SnackBar(
                          content: Text('İşlem başarısız: $e'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Stream<List<Medication>> _watchFamilyMedications() {
    if (widget.familyId.isEmpty) {
      return Stream.error(StateError('Aile kimliği bulunamadı.'));
    }

    return IntakeRepository()
        .watchDosesForDay(widget.familyId, DateTime.now())
        .asyncMap((doses) async {
          final medications = <String, Medication>{};
          _photos.removeWhere(
            (id, _) => !doses.any(
              (d) => d.medication.id == id && d.medication.photoPath != null,
            ),
          );

          for (final dose in doses) {
            final id = dose.medication.id;

            if (!medications.containsKey(id)) {
              if (dose.medication.photoPath != null &&
                  (!_photos.containsKey(id) ||
                      _photos[id]!.updated != dose.medication.updatedAt)) {
                _photos.remove(id);
                try {
                  final bytes = await MedicationPhotoRepository().getPhotoBytes(
                    widget.familyId,
                    id,
                  );
                  if (bytes != null) {
                    _photos[id] = (
                      updated: dose.medication.updatedAt,
                      bytes: base64Encode(bytes),
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Kutu fotoğrafı yüklenemedi.'),
                      ),
                    );
                  }
                }
              }
              medications[id] = MedicationAdapter.toYaman(
                dose.medication,
                times: [],
              );
            }

            final current = medications[id]!;

            medications[id] = MedicationAdapter.toYaman(
              dose.medication,
              times: [...current.times, dose.schedule.time],
              imageBase64: _photos[id]?.bytes,
              isTakenToday: current.times.isEmpty
                  ? dose.status == DoseStatus.taken
                  : current.isTakenToday && dose.status == DoseStatus.taken,
            );
          }

          _dailyDoses = doses;
          return medications.values.toList();
        });
  }

  static const Color kPrimaryColor = Color(0xFF2C5E58);
  static const Color kBackgroundColor = Color(0xFFF4F6F8);

  String _cardFilter = 'Tümü';
  String _historyFilter = 'Tümü';

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: kBackgroundColor,
        appBar: AppBar(
          toolbarHeight: 46,
          title: const Text(
            'İlaç Takip Sistemi',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: false,
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(42),
            child: TabBar(
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: [
                Tab(
                  height: 40,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.medication_liquid_rounded, size: 18),
                      SizedBox(width: 6),
                      Text('İlaç Kartları'),
                    ],
                  ),
                ),
                Tab(
                  height: 40,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history_edu_rounded, size: 18),
                      SizedBox(width: 6),
                      Text('Kullanım Geçmişi'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: StreamBuilder<List<Medication>>(
          stream: _medications,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(
                child: Text('Veriler yüklenirken bir hata oluştu.'),
              );
            }

            final medications = snapshot.data ?? [];
            final summary = DaySummary.of(_dailyDoses);

            return Column(
              children: [
                _buildSummaryBanner(medications.length, summary),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildMedicationCardsTab(context, medications),
                      if (_historyError)
                        const Center(child: Text('Geçmiş yüklenemedi.'))
                      else if (_history == null)
                        const Center(child: CircularProgressIndicator())
                      else
                        _buildUsageHistoryTab(_history!),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: FilledButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      AddMedicationScreen(familyId: widget.familyId),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: kPrimaryColor,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Yeni İlaç Ekle',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  // Kompakt Üst Özet Paneli (Sayfanın yarısını kaplamaz, yazılar taşmaz)
  Widget _buildSummaryBanner(int totalCount, DaySummary summary) {
    final takenCount = summary.taken;
    final pendingCount = summary.pending;
    final double adherenceRatio = summary.total == 0
        ? 0.0
        : (takenCount / summary.total);
    final int adherencePercent = (adherenceRatio * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatBox(
                'Toplam İlaç',
                '$totalCount',
                Icons.medical_information_rounded,
                const Color(0xFFD1FAE5),
              ),
              const SizedBox(width: 8),
              _buildStatBox(
                'Alınan Doz',
                '$takenCount',
                Icons.check_circle_rounded,
                const Color(0xFFA7F3D0),
              ),
              const SizedBox(width: 8),
              _buildStatBox(
                'Bekleyen Doz',
                '$pendingCount',
                Icons.schedule_rounded,
                const Color(0xFFFDE68A),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Flexible(
                      child: Text(
                        'Bugün alınan dozlar',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '%$adherencePercent Tamamlandı',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: adherenceRatio,
                    minHeight: 6,
                    backgroundColor: Colors.black26,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF6EE7B7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(
    String title,
    String count,
    IconData icon,
    Color accentColor,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accentColor, size: 18),
                const SizedBox(width: 6),
                Text(
                  count,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _cardStatuses = {
    'Bekleyenler': DoseStatus.pending,
    'Alınanlar': DoseStatus.taken,
    'Gecikenler': DoseStatus.missed,
    'Atlananlar': DoseStatus.skipped,
  };

  Widget _buildFilterRow({
    required Iterable<String> filters,
    required String currentFilter,
    required int totalCount,
    required ValueChanged<String> onFilterChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          const Text(
            'Filtre:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.black54,
            ),
          ),
          _buildFilterChip(
            label: 'Tümü ($totalCount)',
            selected: currentFilter == 'Tümü',
            onSelected: () => onFilterChanged('Tümü'),
          ),
          for (final label in filters)
            _buildFilterChip(
              label: label,
              selected: currentFilter == label,
              onSelected: () => onFilterChanged(label),
            ),
        ],
      ),
    );
  }

  Widget _buildMedicationCardsTab(
    BuildContext context,
    List<Medication> medications,
  ) {
    if (medications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: kPrimaryColor.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.medication_outlined,
                  size: 52,
                  color: kPrimaryColor,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Henüz İlaç Eklenmedi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Alttaki "Yeni İlaç Ekle" butonuna dokunarak ilk ilaç kartını oluşturabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    final status = _cardStatuses[_cardFilter];
    final matchingIds = _dailyDoses
        .where((dose) => dose.status == status)
        .map((dose) => dose.medication.id)
        .toSet();
    final filtered = status == null
        ? medications
        : medications.where((m) => matchingIds.contains(m.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilterRow(
          filters: _cardStatuses.keys,
          currentFilter: _cardFilter,
          totalCount: medications.length,
          onFilterChanged: (val) => setState(() => _cardFilter = val),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text('Seçilen filtreye uygun ilaç kartı bulunmuyor.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    return _buildMedicationCard(context, filtered[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      visualDensity: VisualDensity.compact,
      selectedColor: kPrimaryColor.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: selected ? kPrimaryColor : Colors.black87,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => onSelected(),
    );
  }

  // İlaç Kartı: Özel Ad, Resmi Ad ve Özel Not alanı ayrı satırlarda net görünür
  Widget _buildMedicationCard(BuildContext context, Medication med) {
    final imageBytes = med.imageBytes;

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showMedicationDetailsModal(context, med),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: imageBytes != null
                        ? Image.memory(
                            imageBytes,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 72,
                            height: 72,
                            color: kPrimaryColor.withValues(alpha: 0.08),
                            child: const Icon(
                              Icons.medication_rounded,
                              size: 36,
                              color: kPrimaryColor,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                med.customName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildStatusBadge(med),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Resmi Adı: ${med.officialName}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Kullanım Şekli / Özel Not Kutusu (Uzun yazılar taşmadan alt satıra iner)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            'Kullanım / Not: ${med.usageNote}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF334155),
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ...med.times.map(
                              (t) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.notifications_outlined,
                                      size: 13,
                                      color: kPrimaryColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      t,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Text(
                                'SKT: ${med.expiryDate.isEmpty ? "Belirtilmedi" : med.expiryDate}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 20),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => _showMedicationDetailsModal(context, med),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Detay ve Geçmiş'),
                    style: TextButton.styleFrom(
                      foregroundColor: kPrimaryColor,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _showDoseSelection(context, med);
                    },
                    icon: Icon(
                      med.isTakenToday
                          ? Icons.replay_rounded
                          : Icons.check_rounded,
                      size: 17,
                    ),
                    label: Text(
                      med.times.length > 1
                          ? 'Doz seç'
                          : med.isTakenToday
                          ? 'Alımı geri al'
                          : 'Alındı İşaretle',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: med.isTakenToday
                          ? Colors.grey.shade200
                          : const Color(0xFF2E7D32),
                      foregroundColor: med.isTakenToday
                          ? Colors.black87
                          : Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(Medication med) {
    final isTaken = med.isTakenToday;
    final statuses = _dailyDoses
        .where((d) => d.medication.id == med.id)
        .map((d) => d.status);
    final label = statuses.toSet().length > 1
        ? '${statuses.where((s) => s == DoseStatus.taken).length}/${statuses.length} alındı'
        : isTaken
        ? 'Alındı'
        : statuses.contains(DoseStatus.missed)
        ? 'Gecikti'
        : statuses.contains(DoseStatus.pending)
        ? 'Bekliyor'
        : 'Atlandı';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isTaken ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isTaken ? Icons.check_circle : Icons.pending_actions_rounded,
            size: 13,
            color: isTaken ? const Color(0xFF15803D) : const Color(0xFFB45309),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isTaken
                  ? const Color(0xFF15803D)
                  : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageHistoryTab(List<UsageLog> logs) {
    if (logs.isEmpty) {
      return const Center(
        child: Text(
          'Henüz kullanım geçmişi kaydı bulunmuyor.',
          style: TextStyle(fontSize: 15, color: Colors.black54),
        ),
      );
    }

    final filteredLogs = logs.where((log) {
      if (_historyFilter == 'Alınanlar') return log.isTaken;
      if (_historyFilter == 'Atlananlar') return !log.isTaken;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilterRow(
          currentFilter: _historyFilter,
          filters: const ['Atlananlar', 'Alınanlar'],
          totalCount: logs.length,
          onFilterChanged: (val) => setState(() => _historyFilter = val),
        ),
        Expanded(
          child: filteredLogs.isEmpty
              ? const Center(
                  child: Text('Seçilen filtreye uygun geçmiş kaydı yok.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 10),
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: log.isTaken
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEE2E2),
                          child: Icon(
                            log.isTaken
                                ? Icons.done_all_rounded
                                : Icons.warning_amber_rounded,
                            color: log.isTaken
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB91C1C),
                          ),
                        ),
                        title: Text(
                          log.medicationName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Planlanan Saat: ${log.scheduledTime}  •  İşlem: ${log.actionTime}',
                          style: const TextStyle(fontSize: 13),
                        ),
                        trailing: Text(
                          log.isTaken ? 'ALINDI' : 'ATLANDI',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: log.isTaken
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // Detay Penceresi: Özel Ad, Resmi Ad ve Geniş Özel Not Alanı Ayrı Kutularda
  void _showMedicationDetailsModal(BuildContext context, Medication med) {
    final imageBytes = med.imageBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tanımlanan Özel Ad',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black45,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              med.customName,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddMedicationScreen(
                                familyId: widget.familyId,
                                existingMedication: med,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: kPrimaryColor,
                        ),
                        tooltip: 'İlacı Düzenle',
                      ),
                      IconButton(
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('İlaç silinsin mi?'),
                              content: Text(
                                '${med.customName} ve hatırlatıcıları kaldırılacak. Geçmiş kayıtları korunacak.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Vazgeç'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Sil'),
                                ),
                              ],
                            ),
                          );
                          if (!context.mounted || confirmed != true) return;
                          try {
                            await MedicationsRepository().deleteMedication(
                              widget.familyId,
                              med.id,
                            );

                            if (!context.mounted) return;

                            Navigator.pop(context);
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('İlaç silinemedi: $e'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        tooltip: 'İlacı Sil',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Resmi Ad ve SKT Bilgisi
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kutu Üzerindeki Resmi Adı: ${med.officialName}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Son Kullanma Tarihi (SKT): ${med.expiryDate.isEmpty ? "Belirtilmedi" : med.expiryDate}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: kPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Özel Kullanım Notu Kutusu
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kPrimaryColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: kPrimaryColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.notes_rounded,
                              size: 16,
                              color: kPrimaryColor,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Kullanım Şekli / Özel Not:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: kPrimaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          med.usageNote,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF1E293B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (imageBytes != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        imageBytes,
                        height: 210,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: kPrimaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Text('Bu ilaç için fotoğraf yüklenmemiş.'),
                      ),
                    ),
                  const SizedBox(height: 18),
                  const Text(
                    'Belirlenen Hatırlatıcı Saatleri',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: med.times
                        .map(
                          (t) => Chip(
                            avatar: const Icon(
                              Icons.notifications_outlined,
                              size: 18,
                              color: kPrimaryColor,
                            ),
                            label: Text(t),
                            backgroundColor: kPrimaryColor.withValues(
                              alpha: 0.12,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Bu İlaca Ait Kullanım Geçmişi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  if (_historyError)
                    const Text('Geçmiş yüklenemedi.')
                  else if (_history == null)
                    const CircularProgressIndicator()
                  else if (!_history!.any((h) => h.medicationId == med.id))
                    const Text('Son 30 günde işlem kaydı yok.')
                  else
                    ..._history!
                        .where((h) => h.medicationId == med.id)
                        .map(
                          (h) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              h.isTaken ? Icons.check_circle : Icons.schedule,
                              color: h.isTaken ? Colors.green : Colors.orange,
                            ),
                            title: Text(h.actionTime),
                            subtitle: Text(
                              'Planlanan Saat: ${h.scheduledTime}',
                            ),
                            trailing: Text(
                              h.isTaken ? 'Alındı' : 'Atlandı',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: h.isTaken ? Colors.green : Colors.orange,
                              ),
                            ),
                          ),
                        ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
