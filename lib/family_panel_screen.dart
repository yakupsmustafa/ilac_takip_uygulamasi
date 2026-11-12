import 'package:flutter/material.dart';
import 'add_medication_screen.dart';
import 'medication_model.dart';

class FamilyPanelScreen extends StatefulWidget {
  const FamilyPanelScreen({super.key});

  @override
  State<FamilyPanelScreen> createState() => _FamilyPanelScreenState();
}

class _FamilyPanelScreenState extends State<FamilyPanelScreen> {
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
          stream: MedicationRepository.instance.getMedicationsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(
                  child: Text('Veriler yüklenirken bir hata oluştu.'));
            }

            final medications = snapshot.data ?? [];
            final takenCount = medications.where((m) => m.isTakenToday).length;

            final List<UsageLog> allHistoryLogs = [];
            for (final med in medications) {
              allHistoryLogs.addAll(med.history);
            }
            allHistoryLogs.sort((a, b) => b.timestamp.compareTo(a.timestamp));

            return Column(
              children: [
                _buildSummaryBanner(medications.length, takenCount),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildMedicationCardsTab(context, medications),
                      _buildUsageHistoryTab(allHistoryLogs),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const AddMedicationScreen()),
            );
          },
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Yeni İlaç Ekle',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  // Kompakt Üst Özet Paneli (Sayfanın yarısını kaplamaz, yazılar taşmaz)
  Widget _buildSummaryBanner(int totalCount, int takenCount) {
    final pendingCount = totalCount - takenCount;
    final double adherenceRatio =
        totalCount == 0 ? 0.0 : (takenCount / totalCount);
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
                'Bugün Alınan',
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
                        'Günlük Zamanında Alınma Oranı',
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
                        Color(0xFF6EE7B7)),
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
      String title, String count, IconData icon, Color accentColor) {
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

  
  Widget _buildFilterRow({
    required String currentFilter,
    required int totalCount,
    required ValueChanged<String> onFilterChanged,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          const Text(
            'Filtre:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.black54,
            ),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Tümü ($totalCount)',
            selected: currentFilter == 'Tümü',
            onSelected: () => onFilterChanged('Tümü'),
          ),
          const SizedBox(width: 6),
          _buildFilterChip(
            label: 'Bekleyenler',
            selected: currentFilter == 'Bekleyenler',
            onSelected: () => onFilterChanged('Bekleyenler'),
          ),
          const SizedBox(width: 6),
          _buildFilterChip(
            label: 'Alınanlar',
            selected: currentFilter == 'Alınanlar',
            onSelected: () => onFilterChanged('Alınanlar'),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationCardsTab(
      BuildContext context, List<Medication> medications) {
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
                'Sağ alttaki "Yeni İlaç Ekle" butonuna dokunarak ilk ilaç kartını oluşturabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = medications.where((m) {
      if (_cardFilter == 'Bekleyenler') return !m.isTakenToday;
      if (_cardFilter == 'Alınanlar') return m.isTakenToday;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilterRow(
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
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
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
                            _buildStatusBadge(med.isTakenToday),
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
                              horizontal: 10, vertical: 6),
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
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.notifications_outlined,
                                        size: 13, color: kPrimaryColor),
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
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Text(
                                'SKT: ${med.expiryDate}',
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    onPressed: () {
                      MedicationRepository.instance
                          .toggleMedicationTaken(med.id);
                    },
                    icon: Icon(
                      med.isTakenToday
                          ? Icons.replay_rounded
                          : Icons.check_rounded,
                      size: 17,
                    ),
                    label: Text(
                        med.isTakenToday ? 'Bekliyor Yap' : 'Alındı İşaretle'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: med.isTakenToday
                          ? Colors.grey.shade200
                          : const Color(0xFF2E7D32),
                      foregroundColor:
                          med.isTakenToday ? Colors.black87 : Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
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

  Widget _buildStatusBadge(bool isTaken) {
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
            isTaken ? 'Alındı' : 'Bekleniyor',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color:
                  isTaken ? const Color(0xFF15803D) : const Color(0xFFB45309),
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
      if (_historyFilter == 'Bekleyenler') return !log.isTaken;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilterRow(
          currentFilter: _historyFilter,
          totalCount: logs.length,
          onFilterChanged: (val) => setState(() => _historyFilter = val),
        ),
        Expanded(
          child: filteredLogs.isEmpty
              ? const Center(
                  child: Text('Seçilen filtreye uygun geçmiş kaydı yok.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 10),
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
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
                          log.isTaken ? 'ALINDI' : 'BEKLİYOR',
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
                              builder: (context) =>
                                  AddMedicationScreen(existingMedication: med),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined,
                            color: kPrimaryColor),
                        tooltip: 'İlacı Düzenle',
                      ),
                      IconButton(
                        onPressed: () {
                          MedicationRepository.instance
                              .deleteMedication(med.id);
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.redAccent),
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
                          'Son Kullanma Tarihi (SKT): ${med.expiryDate}',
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
                            Icon(Icons.notes_rounded,
                                size: 16, color: kPrimaryColor),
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
                        .map((t) => Chip(
                              avatar: const Icon(Icons.notifications_outlined,
                                  size: 18, color: kPrimaryColor),
                              label: Text(t),
                              backgroundColor:
                                  kPrimaryColor.withValues(alpha: 0.12),
                            ))
                        .toList(),
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Bu İlaca Ait Kullanım Geçmişi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ...med.history.map(
                    (h) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        h.isTaken ? Icons.check_circle : Icons.schedule,
                        color: h.isTaken ? Colors.green : Colors.orange,
                      ),
                      title: Text(h.actionTime),
                      subtitle: Text('Planlanan Saat: ${h.scheduledTime}'),
                      trailing: Text(
                        h.isTaken ? 'Alındı' : 'Bekleniyor',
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