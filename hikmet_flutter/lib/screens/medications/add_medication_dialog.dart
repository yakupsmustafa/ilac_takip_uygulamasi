import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/medication_reminder.dart';
import '../../widgets/accessible_button.dart';

class AddMedicationDialog extends StatefulWidget {
  final Function(MedicationReminder) onSave;

  const AddMedicationDialog({super.key, required this.onSave});

  @override
  State<AddMedicationDialog> createState() => _AddMedicationDialogState();
}

class _AddMedicationDialogState extends State<AddMedicationDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _visualDescController = TextEditingController();
  int _selectedHour = 8;
  int _selectedMinute = 30;
  String _selectedPurpose = 'Tansiyon İçin';
  String _selectedTimeSlot = 'Sabah';
  String _selectedMeal = 'Aç karnına';
  String _selectedColor = 'Kırmızı';
  String _selectedShape = 'Yuvarlak Tablet';
  String _selectedDosage = '1 Tablet';
  int _expiryYear = DateTime.now().year + 2;
  int _expiryMonth = 12;
  bool _notifyFamily = true;

  final List<String> _purposes = [
    'Tansiyon İçin',
    'Şeker İçin',
    'Kalp İçin',
    'Mide Yanması İçin',
    'Ağrı Kesici',
    'Kolesterol İçin',
    'Kemik & Vitamin',
  ];

  final List<String> _colors = ['Kırmızı', 'Mavi', 'Sarı', 'Yeşil', 'Beyaz', 'Mor'];
  final List<String> _shapes = ['Yuvarlak Tablet', 'Kapsül', 'Şurup', 'Damla'];

  @override
  void initState() {
    super.initState();
    _visualDescController.text = 'Kırmızı kutudaki beyaz yuvarlak hap';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _visualDescController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        top: 24,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: isDark ? const Color(0xFFFFD600) : Colors.black,
          width: 3,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Başlık
            Semantics(
              header: true,
              child: Text(
                'Yeni İlaç Hatırlatıcısı Ekle',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: isDark ? const Color(0xFFFFD600) : Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'İlacınızı karıştırmamak için renk ve kutu özelliklerini seçiniz',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 16),

            // 1. İlaç Adı
            Text(
              'İlaç Adı:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
              decoration: InputDecoration(
                hintText: 'Örn: Sabah Tansiyon İlacı',
                filled: true,
                fillColor: isDark ? Colors.black : const Color(0xFFF1F5F9),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark ? const Color(0xFFFFD600) : Colors.black54,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Ne İçin Kullanılıyor? (Büyük Çipler)
            Text(
              'Bu İlaç Ne İçin? (Hastalık / Şikayet):',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _purposes.map((p) {
                final isSelected = _selectedPurpose == p;
                return ChoiceChip(
                  label: Text(p, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  selected: isSelected,
                  selectedColor: isDark ? const Color(0xFFFFD600) : const Color(0xFF0D47A1),
                  labelStyle: TextStyle(
                    color: isSelected
                        ? (isDark ? Colors.black : Colors.white)
                        : (isDark ? Colors.white : Colors.black87),
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedPurpose = p);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // 3. Günün Hangi Vakti?
            Text(
              'Günün Hangi Vaktinde İçilecek?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildSlotChip('🌅 Sabah', 'Sabah', 8, 30),
                const SizedBox(width: 6),
                _buildSlotChip('☀️ Öğle', 'Öğle', 12, 30),
                const SizedBox(width: 6),
                _buildSlotChip('🌆 Akşam', 'Akşam', 20, 0),
                const SizedBox(width: 6),
                _buildSlotChip('🌙 Gece', 'Gece', 22, 30),
              ],
            ),

            const SizedBox(height: 16),

            // 4. İlaç Kutusu / Hap Görsel Özelliği
            Text(
              'Kutu ve Hap Rengi (Karışıklığı Önler):',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _colors.map((c) {
                final isSelected = _selectedColor == c;
                return ChoiceChip(
                  label: Text('$c Kutu', style: const TextStyle(fontWeight: FontWeight.bold)),
                  selected: isSelected,
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _selectedColor = c;
                        _visualDescController.text = '$c kutudaki $_selectedShape';
                      });
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // 5. Son Kullanma Tarihi (SKT / EXP)
            Text(
              'Son Kullanma Tarihi (Kutudaki SKT):',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? const Color(0xFFFFD600) : Colors.black45,
                  width: 2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$_expiryMonth / $_expiryYear',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: isDark ? const Color(0xFFFFD600) : Colors.black,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle, size: 32),
                        onPressed: () => setState(() => _expiryYear = (_expiryYear - 1).clamp(2023, 2035)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle, size: 32),
                        onPressed: () => setState(() => _expiryYear = (_expiryYear + 1).clamp(2023, 2035)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 6. Aileye Haber Ver Anahtarı
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'İlacı içtiğimde aileme (çocuklarıma) SMS taslağı hazırlansın',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              value: _notifyFamily,
              activeColor: const Color(0xFFFFD600),
              checkColor: Colors.black,
              onChanged: (val) {
                if (val != null) setState(() => _notifyFamily = val);
              },
            ),

            const SizedBox(height: 24),

            // Kaydet Butonu
            AccessibleButton(
              label: 'BU İLACI GÜVENLE KAYDET',
              icon: Icons.check_circle_rounded,
              onPressed: () {
                final name = _nameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lütfen bir ilaç adı giriniz')),
                  );
                  return;
                }

                final newMed = MedicationReminder(
                  id: 'med_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  purpose: _selectedPurpose,
                  dosage: _selectedDosage,
                  hour: _selectedHour,
                  minute: _selectedMinute,
                  timeSlot: _selectedTimeSlot,
                  mealRelation: _selectedMeal,
                  colorTag: _selectedColor,
                  pillShape: _selectedShape,
                  visualDescription: _visualDescController.text,
                  expiryDate: DateTime(_expiryYear, _expiryMonth, 28),
                  notifyFamilyOnTaken: _notifyFamily,
                );

                widget.onSave(newMed);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotChip(String label, String slotName, int hour, int minute) {
    final isSelected = _selectedTimeSlot == slotName;
    return Expanded(
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        selected: isSelected,
        onSelected: (val) {
          if (val) {
            setState(() {
              _selectedTimeSlot = slotName;
              _selectedHour = hour;
              _selectedMinute = minute;
            });
          }
        },
      ),
    );
  }
}
