import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../data/models/models.dart';
import '../../data/services/auth_service.dart';
import 'auth_widgets.dart';

/// Yaşlının telefonu: aile üyesinin verdiği 6 karakterlik kodu girer.
class ElderCodeScreen extends StatefulWidget {
  const ElderCodeScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<ElderCodeScreen> createState() => _ElderCodeScreenState();
}

class _ElderCodeScreenState extends State<ElderCodeScreen> {
  final _controller = TextEditingController();
  late final AuthService _auth = widget.authService ?? AuthService();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final code = InviteCode.normalize(_controller.text);
    if (!InviteCode.isValidFormat(code)) {
      showMessage(context, 'Kod 6 karakter olmalı. Lütfen kontrol edin.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _auth.signInElderWithCode(code);
      if (!mounted) return;
      // Giriş başarılı: eski hata mesajı kapatılır, ana ekrana dönülür.
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'Telefonu bağla',
      children: [
        const Text(
          'Aile üyenizin size verdiği 6 karakterlik kodu yazın.',
          style: TextStyle(fontSize: 22),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _controller,
          autofocus: true,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          maxLength: 7, // arada boşluk yazılabilir
          style: const TextStyle(
              fontSize: 40, fontWeight: FontWeight.bold, letterSpacing: 8),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 ]')),
          ],
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'K7M2QX',
            counterText: '',
          ),
          onSubmitted: (_) => _join(),
        ),
        const SizedBox(height: 24),
        BigButton(
          label: 'Bağlan',
          icon: Icons.link_rounded,
          busy: _busy,
          onPressed: _join,
        ),
        const SizedBox(height: 16),
        const Text(
          'Kodunuz yoksa aile üyenizden yeni bir kod isteyin. Kodlar 24 saat geçerlidir.',
          style: TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}
