import 'package:material_ui/material_ui.dart';

import '../../data/services/service_exception.dart';

/// Giriş ekranlarında ortak kullanılan, büyük ve okunaklı bileşenler.
/// (Görünüm Hikmet'in tasarımına göre sonradan güzelleştirilebilir.)
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.outlined = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool busy;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            height: 28, width: 28, child: CircularProgressIndicator(strokeWidth: 3))
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 28), const SizedBox(width: 12)],
              Flexible(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              ),
            ],
          );
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(64)),
      shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    );
    final onTap = busy ? null : onPressed;
    return outlined
        ? OutlinedButton(onPressed: onTap, style: style, child: child)
        : FilledButton(onPressed: onTap, style: style, child: child);
  }
}

/// Hata ve bilgi mesajı göstermek için.
void showMessage(BuildContext context, Object errorOrText) {
  final text = errorOrText is ServiceException
      ? errorOrText.message
      : errorOrText is String
          ? errorOrText
          : ServiceException.from(errorOrText).message;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: const TextStyle(fontSize: 18)),
      duration: const Duration(seconds: 5),
    ));
}

/// Sayfa iskeleti: ortalanmış, en fazla 480 piksel genişlikte içerik.
class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.title, required this.children, this.actions});

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
