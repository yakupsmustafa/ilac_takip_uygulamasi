import 'package:material_ui/material_ui.dart';

import '../../data/services/auth_service.dart';
import '../../data/services/service_exception.dart';
import 'auth_widgets.dart';

/// Aile üyesi: e-posta ve şifre ile giriş / kayıt.
class FamilyAuthScreen extends StatefulWidget {
  const FamilyAuthScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<FamilyAuthScreen> createState() => _FamilyAuthScreenState();
}

class _FamilyAuthScreenState extends State<FamilyAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AuthService _auth = widget.authService ?? AuthService();

  bool _registerMode = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_registerMode) {
        await _auth.registerFamilyMember(
          email: _email.text,
          password: _password.text,
          displayName: _name.text,
        );
      } else {
        await _auth.signInFamilyMember(
            email: _email.text, password: _password.text);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = ServiceException.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      showMessage(context, 'Önce e-posta adresinizi yazın.');
      return;
    }
    try {
      await _auth.sendPasswordReset(_email.text);
      if (mounted) {
        showMessage(context, 'Şifre sıfırlama bağlantısı e-postanıza gönderildi.');
      }
    } catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    const fieldStyle = TextStyle(fontSize: 20);
    return AuthPage(
      title: _registerMode ? 'Aile üyesi kaydı' : 'Aile üyesi girişi',
      children: [
        Form(
          key: _formKey,
          onChanged: () {
            if (_error != null) setState(() => _error = null);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_registerMode) ...[
                TextFormField(
                  controller: _name,
                  style: fieldStyle,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Adınız', border: OutlineInputBorder()),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Adınızı yazın.' : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _email,
                style: fieldStyle,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                    labelText: 'E-posta', border: OutlineInputBorder()),
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Geçerli bir e-posta yazın.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                style: fieldStyle,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Şifre',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: _hidePassword ? 'Şifreyi göster' : 'Şifreyi gizle',
                    icon: Icon(_hidePassword
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded),
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: (v) => (v == null || v.length < 6)
                    ? 'Şifre en az 6 karakter olmalı.'
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(_error!,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.error)),
          ),
        ],
        const SizedBox(height: 24),
        BigButton(
          label: _registerMode ? 'Kayıt ol' : 'Giriş yap',
          busy: _busy,
          onPressed: _submit,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                    _registerMode = !_registerMode;
                    _error = null;
                  }),
          child: Text(
            _registerMode
                ? 'Zaten hesabım var, giriş yap'
                : 'Hesabım yok, kayıt ol',
            style: const TextStyle(fontSize: 18),
          ),
        ),
        if (!_registerMode)
          TextButton(
            onPressed: _busy ? null : _resetPassword,
            child: const Text('Şifremi unuttum', style: TextStyle(fontSize: 16)),
          ),
      ],
    );
  }
}
