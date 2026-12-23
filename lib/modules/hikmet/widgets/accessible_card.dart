import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Yaşlılar İçin Geniş Menü ve Bilgi Kartı
/// - Büyük kontrastlı simge ve metin
/// - Kolay algılanabilir 2.5px kalın kenarlık
/// - TalkBack Semantics desteği
class AccessibleCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color? cardColor;
  final Color? iconColor;
  final Color? borderColor;
  final Color? foregroundColor;
  final String? semanticHint;
  final Widget? trailing;

  const AccessibleCard({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.cardColor,
    this.iconColor,
    this.borderColor,
    this.foregroundColor,
    this.semanticHint,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final defaultBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final defaultBorder = isDark ? const Color(0xFFFFD600) : const Color(0xFF1E293B);
    final defaultIcon = isDark ? const Color(0xFFFFD600) : theme.primaryColor;
    final defaultText = isDark ? Colors.white : const Color(0xFF0F172A);
    final defaultSub = isDark ? const Color(0xFFE0E0E0) : const Color(0xFF475569);

    final bg = cardColor ?? defaultBg;
    final border = borderColor ?? defaultBorder;
    final iconC = iconColor ?? defaultIcon;

    final semanticText = subtitle != null ? '$title. $subtitle' : title;

    return Semantics(
      label: semanticText,
      hint: semanticHint ?? '$title sayfasına gitmek için iki kez dokunun',
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  offset: Offset(0, 3),
                  blurRadius: 5,
                ),
              ],
            ),
            child: Row(
              children: [
                // Büyük Belirgin İkon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black : iconC.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: border, width: 2),
                  ),
                  child: Icon(icon, color: iconC, size: 36),
                ),
                const SizedBox(width: 18),
                // Metin Alanı
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: foregroundColor ?? defaultText,
                          height: 1.25,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: foregroundColor ?? defaultSub,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // İlerleme veya İşlem Göstergesi
                trailing ??
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: foregroundColor ?? (isDark ? const Color(0xFFFFD600) : border),
                      size: 28,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
