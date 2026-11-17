import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/tts_service.dart';
import '../../models/emergency_contact.dart';
import '../../providers/emergency_provider.dart';
import '../../widgets/accessible_button.dart';
import '../../widgets/semantic_header.dart';

class EmergencyScreen extends ConsumerWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final contacts = ref.watch(emergencyProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? Colors.black : AppColors.emergencyRed,
        title: const Text('Acil Durum'),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded, size: 32),
            onPressed: () {
              TtsService().speak(
                'Acil durum ekranındasınız. '
                'Kırmızı büyük butona basarak doğrudan 112 Acil Ambulans servisini arayabilir '
                'veya kayıtlı yakınlarınızı tek dokunuşla arayabilirsiniz.',
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // 1. DEVASA 112 AMBULANS BUTONU
            Semantics(
              label: '112 Acil Servisi Doğrudan Ara. Hayati tehlike durumlarında ambulans çağırır.',
              button: true,
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: (isDark ? const Color(0xFFFF1744) : AppColors.emergencyRed)
                          .withOpacity(0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    _show112ConfirmationDialog(context, ref);
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 90),
                    backgroundColor: isDark ? const Color(0xFFFF1744) : AppColors.emergencyRed,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.phone_in_talk_rounded, size: 44, color: Colors.white),
                      SizedBox(width: 16),
                      Text(
                        '112 ACİL SERVİSİ ARA',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 112 Açıklama Notu
            Text(
              '⚠️ Kalp sıkışması, baygınlık, düşme ve nefes darlığı gibi durumlarda hemen 112 butonuna basınız.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFFFFD600) : AppColors.emergencyRed,
              ),
            ),

            const SizedBox(height: 24),

            const SemanticHeader(
              title: 'Acil Durum Yakınlarım',
              subtitle: 'Aramak istediğiniz yakınınızın üzerindeki ara butonuna dokununuz',
            ),

            const SizedBox(height: 8),

            if (contacts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Henüz kayıtlı bir yakınınız yok.',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ),
              )
            else
              ...contacts.map((contact) => _buildContactCard(context, ref, contact, isDark)),

            const SizedBox(height: 16),

            // Yeni Yakın Ekle Butonu
            AccessibleButton(
              label: 'YENİ ACİL KİŞİ EKLE',
              icon: Icons.person_add_alt_1_rounded,
              backgroundColor: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
              textColor: isDark ? Colors.black : Colors.white,
              onPressed: () {
                _showAddContactDialog(context, ref, isDark);
              },
            ),

            const SizedBox(height: 16),

            // Tek Dokunuşla Acil Durum SMS Gönderme
            AccessibleButton(
              label: 'YAKINLARIMA ACİL MESAJ GÖNDER',
              icon: Icons.sms_rounded,
              backgroundColor: isDark ? const Color(0xFF263238) : const Color(0xFFECEFF1),
              textColor: isDark ? Colors.white : Colors.black87,
              borderColor: isDark ? const Color(0xFFFFD600) : Colors.black54,
              semanticHint: 'Kayıtlı yakınlarınıza yardıma ihtiyacım var konulu acil SMS taslağı açar',
              onPressed: () async {
                if (contacts.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Kayıtlı acil durum yakınınız bulunmuyor.')),
                  );
                  return;
                }
                final primary = contacts.firstWhere((c) => c.isPrimary, orElse: () => contacts.first);
                final Uri smsUri = Uri(
                  scheme: 'sms',
                  path: primary.phoneNumber,
                  queryParameters: {
                    'body': 'Acil durumdayım, yardıma ihtiyacım var! Lütfen hemen beni ara.',
                  },
                );
                if (await canLaunchUrl(smsUri)) {
                  await launchUrl(smsUri);
                }
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(
    BuildContext context,
    WidgetRef ref,
    EmergencyContact contact,
    bool isDark,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: contact.isPrimary
              ? (isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue)
              : (isDark ? Colors.white54 : Colors.black45),
          width: contact.isPrimary ? 3 : 2,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
            foregroundColor: isDark ? Colors.black : Colors.white,
            child: Text(
              contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      contact.name,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    if (contact.isPrimary) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFFFFD600) : AppColors.primaryBlue,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Öncelikli',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${contact.relationship} • ${contact.phoneNumber}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          // Hemen Ara Butonu (Büyük yeşil telefon butonu)
          ElevatedButton(
            onPressed: () {
              ref.read(emergencyProvider.notifier).makeCall(contact.phoneNumber);
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(64, 56),
              backgroundColor: isDark ? const Color(0xFF00E676) : AppColors.successGreen,
              foregroundColor: isDark ? Colors.black : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Row(
              children: [
                Icon(Icons.call, size: 28),
                SizedBox(width: 6),
                Text('ARA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _show112ConfirmationDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          '112 Acil Servis Aranıyor',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.emergencyRed),
        ),
        content: const Text(
          '112 Ambulans ve Acil Çağrı Merkezi aranmak üzeredir. Onaylıyor musunuz?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İPTAL', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(emergencyProvider.notifier).call112();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emergencyRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('EVET, ARA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAddContactDialog(BuildContext context, WidgetRef ref, bool isDark) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String relationship = 'Oğlum';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            top: 24,
            left: 20,
            right: 20,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: isDark ? const Color(0xFFFFD600) : Colors.black, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Yeni Acil Yakın Ekle',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: isDark ? const Color(0xFFFFD600) : Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  labelText: 'Telefon Numarası (05xx...)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: relationship,
                items: ['Oğlum', 'Kızım', 'Eşim', 'Komşum', 'Doktorum', 'Akrabam']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setModalState(() => relationship = val);
                },
                decoration: const InputDecoration(
                  labelText: 'Yakınlık Derecesi',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              AccessibleButton(
                label: 'KİŞİYİ KAYDET',
                icon: Icons.check,
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  final phone = phoneCtrl.text.trim();
                  if (name.isNotEmpty && phone.isNotEmpty) {
                    final newContact = EmergencyContact(
                      id: 'contact_${DateTime.now().millisecondsSinceEpoch}',
                      name: name,
                      relationship: relationship,
                      phoneNumber: phone,
                    );
                    ref.read(emergencyProvider.notifier).addContact(newContact);
                    Navigator.pop(ctx);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

