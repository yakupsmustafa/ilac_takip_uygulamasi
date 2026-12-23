import 'package:material_ui/material_ui.dart';

/// TalkBack Ekran Okuyucular İçin Başlık Olarak Tanımlı Widget
class SemanticHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const SemanticHeader({
    super.key,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      header: true,
      label: subtitle != null ? '$title. $subtitle' : title,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: isDark ? const Color(0xFFFFD600) : const Color(0xFF0F172A),
                letterSpacing: 0.3,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
