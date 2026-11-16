import 'package:material_ui/material_ui.dart';

import 'auth_widgets.dart';
import 'elder_code_screen.dart';
import 'family_auth_screen.dart';

/// Uygulama ilk açıldığında: "Yaşlıyım" mı, "Aile üyesiyim" mi?
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      title: 'İlaç Takip',
      children: [
        const SizedBox(height: 24),
        const Icon(Icons.medication_rounded, size: 96),
        const SizedBox(height: 16),
        const Text('Hoş geldiniz',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Uygulamayı kim kullanacak?',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 22)),
        const SizedBox(height: 40),
        BigButton(
          label: 'Yaşlıyım',
          icon: Icons.elderly_rounded,
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ElderCodeScreen())),
        ),
        const SizedBox(height: 20),
        BigButton(
          label: 'Aile üyesiyim',
          icon: Icons.family_restroom_rounded,
          outlined: true,
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FamilyAuthScreen())),
        ),
      ],
    );
  }
}
