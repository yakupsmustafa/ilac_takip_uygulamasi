import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/family_service.dart';
import 'family_home_screen.dart';
import 'role_select_screen.dart';

/// Oturum durumuna göre doğru ekranı açar:
/// - oturum yok → rol seçimi,
/// - aile üyesi → [familyHome] (verilmezse [FamilyHomeScreen]),
/// - yaşlı → [elderHome] (verilmezse basit bir karşılama ekranı).
///
/// Entegrasyonda `familyHome` ve `elderHome` yerine Yaman'ın ve Hikmet'in
/// ana ekranları verilecek.
class AuthGate extends StatelessWidget {
  AuthGate({
    super.key,
    AuthService? authService,
    FamilyService? familyService,
    this.familyHome,
    this.elderHome,
  }) : authService = authService ?? AuthService(),
       familyService = familyService ?? FamilyService();

  final AuthService authService;
  final FamilyService familyService;
  final Widget Function(BuildContext context, AppUser user)? familyHome;
  final Widget Function(BuildContext context, AppUser user, String familyId)?
  elderHome;

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (context, refresh) => StreamBuilder<User?>(
        stream: authService.authStateChanges(),
        builder: (context, authSnap) {
          if (authSnap.connectionState == ConnectionState.waiting) {
            return _Loading(authService, () => refresh(() {}), profile: false);
          }
          final fbUser = authSnap.data;
          if (fbUser == null) return const RoleSelectScreen();

          return StreamBuilder<AppUser?>(
            key: ValueKey(fbUser.uid),
            stream: authService.watchAppUser(fbUser.uid),
            builder: (context, userSnap) {
              if (userSnap.hasError) {
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Profil yüklenemedi. Tekrar giriş yapın.'),
                        TextButton(
                          onPressed: authService.signOut,
                          child: const Text('Çıkış yap'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final user = userSnap.data;
              // Profil kayıt/katılma sırasında birkaç an sonra oluşur.
              if (user == null) {
                return _Loading(authService, () => refresh(() {}));
              }
              if (user.isElder) {
                final familyId = user.familyIds.isEmpty
                    ? ''
                    : user.familyIds.first;
                return elderHome?.call(context, user, familyId) ??
                    _ElderWelcome(user: user, authService: authService);
              }
              return familyHome?.call(context, user) ??
                  FamilyHomeScreen(
                    user: user,
                    authService: authService,
                    familyService: familyService,
                  );
            },
          );
        },
      ),
    );
  }
}

class _Loading extends StatefulWidget {
  const _Loading(this.auth, this.retry, {this.profile = true});
  final AuthService auth;
  final VoidCallback retry;
  final bool profile;

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(seconds: 12),
      () => setState(() => _slow = true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: !_slow
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.profile ? 'Profil bekleniyor.' : 'Oturum bekleniyor.',
                ),
                TextButton(
                  onPressed: widget.retry,
                  child: const Text('Tekrar dene'),
                ),
                TextButton(
                  onPressed: widget.auth.signOut,
                  child: const Text('Çıkış yap'),
                ),
                const Text(
                  'Yaşlı oturumundan çıkarsanız yeni davet kodu gerekir.',
                ),
              ],
            ),
    ),
  );
}

/// Yaşlı ana ekranı yerine geçici karşılama (entegrasyonda Hikmet'in ekranı).
class _ElderWelcome extends StatelessWidget {
  const _ElderWelcome({required this.user, required this.authService});

  final AppUser user;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İlaç Takip')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 96,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              Text(
                'Hoş geldiniz, ${user.displayName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Telefonunuz ailenize bağlandı.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
