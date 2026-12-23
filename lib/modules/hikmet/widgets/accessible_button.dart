import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Yaşlılar İçin Erişilebilir Yüksek Kontrastlı Buton
/// - Minimum 64dp yükseklik (büyük dokunma alanı)
/// - Belirgin kalın kenarlık
/// - TalkBack Semantics etiket ve ipuçları
/// - Dokunulduğunda titreşimli (haptic) geri bildirim
class AccessibleButton extends StatelessWidget {
  final String label;
  final String? semanticHint;
  final IconData? icon;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final double minHeight;
  final bool isDangerous;

  const AccessibleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticHint,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.minHeight = 64.0,
    this.isDangerous = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final defaultBg = isDangerous
        ? (isDark ? const Color(0xFFFF1744) : const Color(0xFFB71C1C))
        : (isDark ? const Color(0xFFFFD600) : theme.primaryColor);

    final defaultText = isDangerous
        ? Colors.white
        : (isDark ? Colors.black : Colors.white);

    final defaultBorder = isDark ? Colors.white : Colors.black;

    final effectiveBg = backgroundColor ?? defaultBg;
    final effectiveText = textColor ?? defaultText;
    final effectiveBorder = borderColor ?? defaultBorder;

    return Semantics(
      label: label,
      hint: semanticHint ?? '$label butonunu etkinleştirmek için iki kez dokunun',
      button: true,
      enabled: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.mediumImpact();
            onPressed();
          },
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              color: effectiveBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: effectiveBorder, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  offset: Offset(0, 3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Container(
              constraints: BoxConstraints(minHeight: minHeight),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: effectiveText, size: 30),
                    const SizedBox(width: 14),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: effectiveText,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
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
  }
}
