import 'data/repositories/medication_photo_repository.dart';

import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import 'medication_model.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'medication_adapter.dart';
import 'data/repositories/medications_repository.dart';
import 'modules/joud/features/drug_match/drug_match_service.dart';
import 'modules/joud/core/models/drug_match.dart';
import 'ocr/ocr_client.dart';
import 'ocr/brand_evidence.dart';
import 'modules/joud/features/drug_match/drug_matcher.dart';
import 'ocr/scan_review.dart';

class AddMedicationScreen extends StatefulWidget {
  final Medication? existingMedication;
  final String familyId;

  const AddMedicationScreen({
    super.key,
    required this.familyId,
    this.existingMedication,
  });

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  static const Color kPrimaryColor = Color(0xFF2C5E58);

  int _currentStep = 0;

  late TextEditingController _customNameController;
  late TextEditingController _officialNameController;
  late TextEditingController _usageNoteController;

  String _selectedExpiryDate = '';
  final List<String> _usageOptions = [
    'Tok Karnına',
    'Aç Karnına',
    'Yemekle Birlikte',
    'Uyumadan Önce',
  ];

  int _selectedHour = 8;
  int _selectedMinute = 0;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  final List<String> _selectedTimes = [];
  Uint8List? _imageBytes;
  final ImagePicker _picker = ImagePicker();
  bool _scanning = false;
  bool _saving = false;
  bool _photoChanged = false;

  bool get isEditing => widget.existingMedication != null;

  @override
  void initState() {
    super.initState();
    final med = widget.existingMedication;
    _customNameController = TextEditingController(text: med?.customName ?? '');
    _officialNameController = TextEditingController(
      text: med?.officialName ?? '',
    );
    _usageNoteController = TextEditingController(text: med?.usageNote ?? '');

    _hourController = FixedExtentScrollController(initialItem: _selectedHour);
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );

    if (med != null) {
      _selectedExpiryDate = med.expiryDate;
      _selectedTimes.addAll(med.times);
      _imageBytes = med.imageBytes;
    }
  }

  @override
  void dispose() {
    _customNameController.dispose();
    _officialNameController.dispose();
    _usageNoteController.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      // Web seçicisi boyut değişmese de JPEG'i tekrar sıkıştırıyor.
      final photo = kIsWeb
          ? await _picker.pickImage(source: source)
          : await _picker.pickImage(
              source: source,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 92,
            );
      if (photo == null) return;
      if (await photo.length() > OcrClient.maxBytes) {
        _message('En fazla 5 MB boyutunda bir fotoğraf seçin.');
        return;
      }
      final bytes = await photo.readAsBytes();
      if (mounted) {
        setState(() {
          _imageBytes = bytes;
          _photoChanged = true;
        });
      }
    } catch (_) {
      _message(
        'Fotoğraf açılamadı. İzinleri kontrol edin veya elle devam edin.',
      );
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _scanPhoto() async {
    final bytes = _imageBytes;
    if (bytes == null || _scanning) return;
    setState(() => _scanning = true);
    try {
      final result = await OcrClient.scan(bytes);
      var names = <String>[];
      var catalogError = false;
      if (result.text.isNotEmpty) {
        try {
          final matcher = await DrugMatchService.create();
          final matches = await matcher.matchDrug(
            brandEvidence(result.text),
            barcode: DrugMatcher.extractBarcode(result.text),
          );
          names = matches
              .where(
                (m) =>
                    !m.drug.suspended &&
                    m.isConfident &&
                    showBrandScore(m.score, matches.first.score),
              )
              // Metinden marka bulmak tek başına dozu veya adedi kanıtlamaz.
              .map(
                (m) => m.source == MatchSource.barcode
                    ? m.drug.name
                    : m.drug.brand,
              )
              .toSet()
              .toList();
        } catch (_) {
          catalogError = true;
        }
      }
      if (!mounted ||
          bytes != _imageBytes ||
          _currentStep != 0 ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final selection = await showDialog<ScanSelection>(
        context: context,
        builder: (_) => ScanReview(
          result: result,
          names: names,
          catalogError: catalogError,
        ),
      );
      if (!mounted || selection == null || bytes != _imageBytes) return;
      setState(() {
        if (selection.name != null) {
          _officialNameController.text = selection.name!;
        }
        if (selection.expiry != null) _selectedExpiryDate = selection.expiry!;
        _currentStep = 1;
      });
    } catch (_) {
      _message(
        'Tarama tamamlanamadı. JPEG veya PNG fotoğrafla tekrar deneyin ya da elle devam edin.',
      );
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _pickExpiryDate() async {
    final today = DateTime.now();
    int selectedMonth = today.month;
    int selectedYear = today.year;

    final parts = _selectedExpiryDate.split('/');
    if (parts.length == 2) {
      selectedMonth = int.tryParse(parts[0]) ?? 12;
      selectedYear = int.tryParse(parts[1]) ?? 2027;
    }

    final List<String> turkishMonths = [
      '01 - Ocak',
      '02 - Şubat',
      '03 - Mart',
      '04 - Nisan',
      '05 - Mayıs',
      '06 - Haziran',
      '07 - Temmuz',
      '08 - Ağustos',
      '09 - Eylül',
      '10 - Ekim',
      '11 - Kasım',
      '12 - Aralık',
    ];

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              scrollable: true,
              title: const Text(
                'Son Kullanma Tarihi Seçin',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: selectedMonth,
                    decoration: InputDecoration(
                      labelText: 'Ay',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: List.generate(12, (index) {
                      return DropdownMenuItem(
                        value: index + 1,
                        child: Text(turkishMonths[index]),
                      );
                    }),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedMonth = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: selectedYear,
                    decoration: InputDecoration(
                      labelText: 'Yıl',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: List.generate(100, (index) {
                      final year = 2000 + index;
                      return DropdownMenuItem(
                        value: year,
                        child: Text('$year'),
                      );
                    }),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedYear = val);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                if (_selectedExpiryDate.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedExpiryDate = '');
                      Navigator.pop(context);
                    },
                    child: const Text('TARİHİ KALDIR'),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('İPTAL'),
                ),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _selectedExpiryDate =
                          '${selectedMonth.toString().padLeft(2, '0')}/$selectedYear';
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('ONAYLA'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addCurrentWheelTime() {
    final formatted =
        '${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}';
    if (!_selectedTimes.contains(formatted)) {
      setState(() {
        _selectedTimes.add(formatted);
        _selectedTimes.sort();
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$formatted saati zaten eklenmiş.'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() => _currentStep += 1);
    } else {
      _saveMedication();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep -= 1);
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _saveMedication() async {
    if (_saving) return;
    if (_customNameController.text.trim().isEmpty ||
        _officialNameController.text.trim().isEmpty) {
      setState(() => _currentStep = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen ilacın özel adını ve resmi adını girin!'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (_selectedTimes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen "Hatırlatıcı Ekle" butonuna basarak en az bir saat ekleyin!',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final String medId = isEditing ? widget.existingMedication!.id : '';
    final String usageNoteText = _usageNoteController.text.trim().isEmpty
        ? 'Kullanım notu belirtilmedi'
        : _usageNoteController.text.trim();
    final String expiryText = _selectedExpiryDate.isEmpty
        ? 'Belirtilmedi'
        : _selectedExpiryDate;

    final medication = Medication(
      id: medId,
      officialName: _officialNameController.text.trim(),
      customName: _customNameController.text.trim(),
      usageNote: usageNoteText,
      times: List.from(_selectedTimes),
      expiryDate: expiryText,
    );

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || widget.familyId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Oturum veya aile bilgisi bulunamadı!'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    setState(() => _saving = true);
    try {
      final bytes = _imageBytes;
      final photo = !_photoChanged || bytes == null
          ? null
          : await MedicationPhotoRepository.preparePhoto(bytes);
      if (!mounted) return;
      await MedicationsRepository().saveWithTimes(
        widget.familyId,
        MedicationAdapter.toFirebase(medication),
        medication.times,
        uid: user.uid,
        photo: photo,
        removePhoto: _photoChanged && bytes == null,
        familyFormOnly: true,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('İlaç kaydedilemedi: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? '${medication.customName} güncellendi!'
                : '${medication.customName} başarıyla kaydedildi!',
          ),
          backgroundColor: kPrimaryColor,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        toolbarHeight: 46,
        title: Text(
          isEditing ? 'İlaç Kartını Düzenle' : 'Yeni İlaç Kartı Oluştur',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildStepHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _buildCurrentStepContent(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: _buildBottomNavigationBar(),
      ),
    );
  }

  Widget _buildStepHeader() {
    final steps = ['1. Fotoğraf', '2. İlaç Bilgileri', '3. Saat Seçimi'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Row(
        children: List.generate(steps.length, (index) {
          final isActive = index == _currentStep;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Material(
                color: isActive
                    ? Colors.white
                    : Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() => _currentStep = index);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          index == 0
                              ? Icons.camera_alt_rounded
                              : index == 1
                              ? Icons.description_rounded
                              : Icons.access_time_filled_rounded,
                          size: 15,
                          color: isActive ? kPrimaryColor : Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              steps[index],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isActive ? kPrimaryColor : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1Photo();
      case 1:
        return _buildStep2Info();
      case 2:
      default:
        return _buildStep3TimesAndSummary();
    }
  }

  // ADIM 1: FOTOĞRAF EKLEME
  Widget _buildStep1Photo() {
    return Container(
      key: const ValueKey('step_0'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'İlaç Kutusu Fotoğrafı',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tek bir kutunun net fotoğrafını çekin veya seçin. Kaydederseniz fotoğraf aile kartında görünür. Kişisel bilgi içeren etiketleri kadraja almayın.',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 18),
          if (_imageBytes != null)
            Stack(
              alignment: Alignment.topRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    _imageBytes!,
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: CircleAvatar(
                    backgroundColor: Colors.black54,
                    child: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.white,
                      ),
                      onPressed: () => setState(() {
                        _imageBytes = null;
                        _photoChanged = true;
                      }),
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              height: 210,
              width: double.infinity,
              decoration: BoxDecoration(
                color: kPrimaryColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: kPrimaryColor.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_rounded,
                    size: 56,
                    color: kPrimaryColor,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Henüz fotoğraf seçilmedi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: kPrimaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_rounded, size: 18),
                  label: const Text('Kamerayla Çek'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: const Text('Galeriden Seç'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kPrimaryColor,
                    side: const BorderSide(color: kPrimaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_imageBytes != null) ...[
            const SizedBox(height: 12),
            if (OcrClient.base.isEmpty)
              const Text(
                'Tarama servisi ayarlanmamış. Bilgileri elle girebilirsiniz.',
              )
            else
              OutlinedButton.icon(
                onPressed: _scanning ? null : _scanPhoto,
                icon: const Icon(Icons.document_scanner_outlined),
                label: Text(_scanning ? 'Kutu okunuyor…' : 'Kutuyu tara'),
              ),
          ],
        ],
      ),
    );
  }

  // ADIM 2:
  Widget _buildStep2Info() {
    return Container(
      key: const ValueKey('step_1'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'İlaç Kimlik ve Kullanım Bilgileri',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'İlacın tanınmasını kolaylaştıracak özel adını, resmi adını ve kullanım notunu girin.',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _customNameController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'İlaca Verilen Özel Ad',
              hintText: 'Örn: Ağrı Kesici',
              prefixIcon: const Icon(
                Icons.bookmark_rounded,
                color: kPrimaryColor,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _officialNameController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Kutu Üzerindeki Resmi Adı',
              hintText: 'Örn: Parol 500 mg',
              prefixIcon: const Icon(
                Icons.medication_rounded,
                color: kPrimaryColor,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _pickExpiryDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Son Kullanma Tarihi',
                prefixIcon: const Icon(
                  Icons.event_available_rounded,
                  color: kPrimaryColor,
                ),
                suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _selectedExpiryDate.isEmpty
                    ? 'Tarih seçin (Örn: 12/2027)'
                    : _selectedExpiryDate,
                style: TextStyle(
                  fontWeight: _selectedExpiryDate.isEmpty
                      ? FontWeight.normal
                      : FontWeight.bold,
                  fontSize: 15,
                  color: _selectedExpiryDate.isEmpty
                      ? Colors.black45
                      : Colors.black87,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _usageNoteController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Kullanım Şekli veya Özel Not',
              alignLabelWithHint: true,

              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 24),
                child: Icon(Icons.edit_note_rounded, color: kPrimaryColor),
              ),
              suffixIcon: _usageNoteController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      tooltip: 'Metni Temizle',
                      onPressed: () {
                        setState(() => _usageNoteController.clear());
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Hızlı Seçim Kısayolları:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _usageOptions.map((option) {
              final isSelected = _usageNoteController.text.trim() == option;
              return ChoiceChip(
                label: Text(option),
                selected: isSelected,
                selectedColor: kPrimaryColor.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  color: isSelected ? kPrimaryColor : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (_) {
                  setState(() {
                    _usageNoteController.text = option;
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ADIM 3: HATIRLATICI SEÇİMİ VE DÜZENLİ KART ÖZETİ
  Widget _buildStep3TimesAndSummary() {
    final String currentPreview =
        '${_selectedHour.toString().padLeft(2, '0')}:${_selectedMinute.toString().padLeft(2, '0')}';

    return Container(
      key: const ValueKey('step_2'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hatırlatıcı Saatini Belirleyin',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Saat ve dakikayı seçtikten sonra "Hatırlatıcı Ekle" butonuna dokunun.',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 28,
                  ),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: kPrimaryColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    currentPreview,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: kPrimaryColor,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Saat',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 125,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: ListWheelScrollView.useDelegate(
                              controller: _hourController,
                              itemExtent: 40,
                              physics: const FixedExtentScrollPhysics(),
                              onSelectedItemChanged: (index) {
                                setState(() => _selectedHour = index);
                              },
                              childDelegate: ListWheelChildBuilderDelegate(
                                childCount: 24,
                                builder: (context, index) {
                                  final isSel = index == _selectedHour;
                                  return Center(
                                    child: Text(
                                      index.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        fontSize: isSel ? 22 : 16,
                                        fontWeight: isSel
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSel
                                            ? kPrimaryColor
                                            : Colors.black45,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        ':',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'Dakika',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 125,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: ListWheelScrollView.useDelegate(
                              controller: _minuteController,
                              itemExtent: 40,
                              physics: const FixedExtentScrollPhysics(),
                              onSelectedItemChanged: (index) {
                                setState(() => _selectedMinute = index);
                              },
                              childDelegate: ListWheelChildBuilderDelegate(
                                childCount: 60,
                                builder: (context, index) {
                                  final isSel = index == _selectedMinute;
                                  return Center(
                                    child: Text(
                                      index.toString().padLeft(2, '0'),
                                      style: TextStyle(
                                        fontSize: isSel ? 22 : 16,
                                        fontWeight: isSel
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSel
                                            ? kPrimaryColor
                                            : Colors.black45,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _addCurrentWheelTime,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text(
                      'Hatırlatıcı Ekle',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_selectedTimes.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Eklenen Hatırlatıcılar:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: _selectedTimes
                  .map(
                    (time) => Chip(
                      avatar: const Icon(
                        Icons.notifications_outlined,
                        size: 18,
                        color: kPrimaryColor,
                      ),
                      label: Text(
                        time,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: kPrimaryColor,
                        ),
                      ),
                      backgroundColor: kPrimaryColor.withValues(alpha: 0.12),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setState(() {
                          _selectedTimes.remove(time);
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
          const Divider(height: 28),
          const Text(
            'Oluşturulacak İlaç Kartı Özeti:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _imageBytes != null
                      ? Image.memory(
                          _imageBytes!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 56,
                          height: 56,
                          color: kPrimaryColor.withValues(alpha: 0.1),
                          child: const Icon(
                            Icons.medication_rounded,
                            color: kPrimaryColor,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _customNameController.text.isEmpty
                            ? 'Özel Ad Belirtilmedi'
                            : _customNameController.text,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Resmi Adı: ${_officialNameController.text.isEmpty ? "Belirtilmedi" : _officialNameController.text}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Kullanım / Not: ${_usageNoteController.text.isEmpty ? "Belirtilmedi" : _usageNoteController.text}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      Text(
                        'SKT: ${_selectedExpiryDate.isEmpty ? "Belirtilmedi" : _selectedExpiryDate}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selectedTimes.isEmpty
                            ? 'Henüz hatırlatıcı eklenmedi'
                            : 'Hatırlatıcılar: ${_selectedTimes.join(", ")}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _selectedTimes.isEmpty
                              ? Colors.redAccent
                              : kPrimaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : _previousStep,
              icon: Icon(
                _currentStep == 0
                    ? Icons.close_rounded
                    : Icons.arrow_back_rounded,
                size: 18,
              ),
              label: Text(_currentStep == 0 ? 'İptal' : 'Önceki Adım'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _saving || _scanning ? null : _nextStep,
              icon: Icon(
                _currentStep == 2
                    ? Icons.check_circle_outline_rounded
                    : Icons.arrow_forward_rounded,
                size: 18,
              ),
              label: Text(
                _currentStep == 2
                    ? (isEditing ? 'Değişiklikleri Kaydet' : 'İlacı Kaydet')
                    : 'Sonraki Aşamaya Geç',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
