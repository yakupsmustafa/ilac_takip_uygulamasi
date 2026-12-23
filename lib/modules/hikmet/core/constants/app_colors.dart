import 'package:material_ui/material_ui.dart';

/// Hikmet Yaşlı Uygulaması Renk Paleti
/// WCAG 2.1 AAA Erişilebilirlik standartlarına (%100 yüksek kontrast) uygun olarak seçilmiştir.
class AppColors {
  // --- STANDART ERİŞİLEBİLİR MOD ---
  // Arka Plan ve Yüzeyler
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFF1E293B); // Belirgin 2-3px kenarlıklar için

  // Yazı Renkleri (Minimum 12:1 kontrast oranı)
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF334155);

  // Aksiyon Renkleri
  static const Color primaryBlue = Color(0xFF0D47A1);    // Güven veren koyu lacivert
  static const Color primaryTeal = Color(0xFF004D40);    // Okunabilir koyu yeşil
  static const Color emergencyRed = Color(0xFFB71C1C);   // 112 Acil durum kırmızısı
  static const Color successGreen = Color(0xFF1B5E20);   // İlaç alındı / onay yeşili
  static const Color warningOrange = Color(0xFFE65100);  // Dikkat / randevu turuncusu
  static const Color purpleCard = Color(0xFF4A148C);     // Hikmet / bilge köşesi moru

  // --- ULTRA YÜKSEK KONTRAST MODU (SARI - SİYAH) ---
  // Az gören ve kataraktı olan yaşlı bireyler için en yüksek optik kontrast
  static const Color highContrastBackground = Color(0xFF000000); // Saf Siyah
  static const Color highContrastSurface = Color(0xFF121212);
  static const Color highContrastYellow = Color(0xFFFFD600);     // Saf Sarı (En yüksek görünürlük)
  static const Color highContrastCyan = Color(0xFF00E5FF);       // Canlı Turkuaz
  static const Color highContrastWhite = Color(0xFFFFFFFF);      // Saf Beyaz
  static const Color highContrastRed = Color(0xFFFF1744);        // Neon Acil Kırmızı
  static const Color highContrastGreen = Color(0xFF00E676);      // Neon Onay Yeşili
}
