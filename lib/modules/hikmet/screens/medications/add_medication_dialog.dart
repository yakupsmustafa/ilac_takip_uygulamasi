import 'package:material_ui/material_ui.dart';

import '../../models/medication_reminder.dart';
import '../../widgets/accessible_button.dart';

class AddMedicationDialog extends StatefulWidget {
  final Future<void> Function(MedicationReminder) onSave;

  const AddMedicationDialog({super.key, required this.onSave});

  @override
  State<AddMedicationDialog> createState() => _AddMedicationDialogState();
}

class _AddMedicationDialogState extends State<AddMedicationDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _visualDescController = TextEditingController();
  int _selectedHour = 8;
  int _selectedMinute = 30;
  String _selectedPurpose = 'Belirtilmedi';
  String _selectedTimeSlot = '';
  String _selectedMeal = 'Belirtilmedi';
  String _selectedColor = 'Belirtilmedi';
  String _selectedShape = 'Belirtilmedi';
  String _selectedDosage = 'Belirtilmedi';
  int _expiryYear = DateTime.now().year;
  bool _hasExpiry = false;
  bool _timeSelected = false;
  int _expiryMonth = DateTime.now().month;
  bool _notifyFamily = false;
  bool _isSaving = false;

  final List<String> _purposes = [
    'Tansiyon İçin',
    'Şeker İçin',
    'Kalp İçin',
    'Mide Yanması İçin',
    'Ağrı Kesici',
    'Kolesterol İçin',
    'Kemik & Vitamin',
  ];

  final List<String> _colors = [
    'Kırmızı',
    'Mavi',
    'Sarı',
    'Yeşil',
    'Beyaz',
    'Mor',
  ];
  final List<String> _shapes = ['Yuvarlak Tablet', 'Kapsül', 'Şurup', 'Damla'];

  @override
  void initState() {
    super.initState();
    _visualDescController.text = '';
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
      child: Material(
        color: Colors.transparent,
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
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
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
                    label: Text(
                      p,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: isDark
                        ? const Color(0xFFFFD600)
                        : const Color(0xFF0D47A1),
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
              Wrap(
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

              OutlinedButton.icon(
                icon: const Icon(Icons.access_time),
                label: Text(
                  _timeSelected
                      ? 'Saat: ${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}'
                      : 'Ilac saatini seciniz',
                ),
                onPressed: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: _selectedHour,
                      minute: _selectedMinute,
                    ),
                  );

                  if (time == null || !mounted) return;

                  setState(() {
                    _selectedHour = time.hour;
                    _selectedMinute = time.minute;
                    _timeSelected = true;

                    final h = time.hour;
                    _selectedTimeSlot = h >= 5 && h <= 10
                        ? 'Sabah'
                        : h >= 11 && h <= 15
                        ? 'Öğle'
                        : h >= 16 && h <= 20
                        ? 'Akşam'
                        : 'Gece';
                  });
                },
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
                    label: Text(
                      '$c Kutu',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _selectedColor = c;
                          _visualDescController.text =
                              '$c kutudaki $_selectedShape';
                        });
                      }
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              // Ilac dozu
              const Text(
                'İlaç Dozu:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              TextField(
                decoration: const InputDecoration(
                  hintText: 'Reçetede belirtilen doz',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  _selectedDosage = value.trim().isEmpty
                      ? 'Belirtilmedi'
                      : value.trim();
                },
              ),

              const SizedBox(height: 16),

              const Text(
                'Kullanım Şekli:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              Wrap(
                spacing: 8,
                children:
                    ['Belirtilmedi', 'Aç karnına', 'Tok karnına', 'Fark etmez']
                        .map(
                          (meal) => ChoiceChip(
                            label: Text(meal),
                            selected: _selectedMeal == meal,
                            onSelected: (value) {
                              if (value) {
                                setState(() => _selectedMeal = meal);
                              }
                            },
                          ),
                        )
                        .toList(),
              ),

              const SizedBox(height: 16),

              const Text(
                'İlacın Biçimi:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              Wrap(
                spacing: 8,
                children: ['Belirtilmedi', ..._shapes]
                    .map(
                      (shape) => ChoiceChip(
                        label: Text(shape),
                        selected: _selectedShape == shape,
                        onSelected: (value) {
                          if (value) {
                            setState(() {
                              _selectedShape = shape;
                              _visualDescController.text =
                                  _selectedColor == 'Belirtilmedi'
                                  ? shape
                                  : '$_selectedColor kutudaki $shape';
                            });
                          }
                        },
                      ),
                    )
                    .toList(),
              ),

              const SizedBox(height: 16),

              CheckboxListTile(
                title: const Text('Son kullanma tarihi biliniyor'),
                value: _hasExpiry,
                onChanged: (value) {
                  setState(() => _hasExpiry = value ?? false);
                },
              ),

              if (_hasExpiry)
                DropdownButton<int>(
                  value: _expiryMonth,
                  isExpanded: true,
                  items: List.generate(
                    12,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('Ay: ${i + 1}'),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _expiryMonth = value);
                    }
                  },
                ),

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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFFFFD600) : Colors.black45,
                    width: 2,
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      _hasExpiry
                          ? '$_expiryMonth / $_expiryYear'
                          : 'Belirtilmedi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: isDark ? const Color(0xFFFFD600) : Colors.black,
                      ),
                    ),
                    if (_hasExpiry)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle, size: 32),
                            onPressed: () => setState(
                              () => _expiryYear = (_expiryYear - 1).clamp(
                                2023,
                                2035,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle, size: 32),
                            onPressed: () => setState(
                              () => _expiryYear = (_expiryYear + 1).clamp(
                                2023,
                                2035,
                              ),
                            ),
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
                label: _isSaving ? 'KAYDEDILIYOR...' : 'ILACI KAYDET',
                icon: Icons.check_circle_rounded,
                onPressed: () async {
                  if (_isSaving) return;

                  final name = _nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Lütfen bir ilaç adı giriniz'),
                      ),
                    );
                    return;
                  }

                  if (!_timeSelected) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Lütfen ilaç saatini seçiniz.'),
                      ),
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
                    expiryDate: _hasExpiry
                        ? DateTime(_expiryYear, _expiryMonth + 1, 0)
                        : null,
                    notifyFamilyOnTaken: _notifyFamily,
                  );

                  setState(() => _isSaving = true);

                  try {
                    await widget.onSave(newMed);

                    if (!context.mounted) return;
                    Navigator.pop(context);
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ilac kaydedilemedi. Tekrar deneyiniz.'),
                      ),
                    );
                  } finally {
                    if (mounted) {
                      setState(() => _isSaving = false);
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlotChip(String label, String slotName, int hour, int minute) {
    final isSelected =
        _timeSelected && _selectedHour == hour && _selectedMinute == minute;
    return ChoiceChip(
      label: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
      ),
      selected: isSelected,
      onSelected: (val) {
        if (val) {
          setState(() {
            _selectedTimeSlot = slotName;
            _selectedHour = hour;
            _selectedMinute = minute;
            _timeSelected = true;
          });
        }
      },
    );
  }
}
