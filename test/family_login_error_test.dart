import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its/data/models/models.dart';
import 'package:its/data/services/auth_service.dart';
import 'package:its/data/services/service_exception.dart';
import 'package:its/screens/auth/family_auth_screen.dart';

class _RejectedLogin extends Fake implements AuthService {
  @override
  Future<AppUser> signInFamilyMember({
    required String email,
    required String password,
  }) async {
    throw const ServiceException('wrong-password', 'E-posta veya şifre hatalı.');
  }
}

void main() {
  testWidgets('Giriş hatası düzeltilene kadar formda görünür', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: FamilyAuthScreen(authService: _RejectedLogin())),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'a@example.test');
    await tester.enterText(fields.last, 'abcdef');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 8));
    final error = find.text('E-posta veya şifre hatalı.');
    expect(error, findsOneWidget);
    expect(tester.getTopLeft(error).dy,
        lessThan(tester.getTopLeft(find.text('Giriş yap')).dy));
    await tester.enterText(fields.last, 'abcdefg');
    await tester.pump();
    expect(error, findsNothing);
  });
}
