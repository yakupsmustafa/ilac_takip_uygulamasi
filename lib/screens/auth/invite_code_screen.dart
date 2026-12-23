import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../data/models/models.dart';
import 'auth_widgets.dart';

/// Üretilen davet kodunu büyük harflerle gösterir.
class InviteCodeScreen extends StatelessWidget {
  const InviteCodeScreen({super.key, required this.invite, required this.elderName});

  final InviteCode invite;
  final String elderName;

  @override
  Widget build(BuildContext context) {
    final isElder = invite.type == InviteType.elder;
    final expires = invite.expiresAt;
    final expiresText =
        '${expires.day.toString().padLeft(2, '0')}.${expires.month.toString().padLeft(2, '0')}.${expires.year} '
        '${Formats.time(expires.hour, expires.minute)}';
    return AuthPage(
      title: isElder ? 'Yaşlının telefonu için kod' : 'Aile üyesi davet kodu',
      children: [
        Text(
          isElder
              ? '$elderName adlı yaşlının telefonunda uygulamayı açın, "Yaşlıyım" seçin ve bu kodu yazın:'
              : 'Davet etmek istediğiniz kişi kendi hesabıyla giriş yapıp "Koda katıl" bölümüne bu kodu yazsın:',
          style: const TextStyle(fontSize: 20),
        ),
        const SizedBox(height: 32),
        // Ekran okuyucu kodu harf harf okusun diye ayrı bir etiket verilir.
        // (Kopyalamak için alttaki "Kodu kopyala" düğmesi kullanılır.)
        Text(
          invite.code,
          textAlign: TextAlign.center,
          semanticsLabel: 'Kod: ${invite.code.split('').join(' ')}',
          style: const TextStyle(
              fontSize: 56, fontWeight: FontWeight.bold, letterSpacing: 12),
        ),
        const SizedBox(height: 16),
        Text('Son geçerlilik: $expiresText · Tek kullanımlık',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 32),
        BigButton(
          label: 'Kodu kopyala',
          icon: Icons.copy_rounded,
          outlined: true,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: invite.code));
            if (context.mounted) showMessage(context, 'Kod kopyalandı.');
          },
        ),
        const SizedBox(height: 16),
        BigButton(
          label: 'Tamam',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
