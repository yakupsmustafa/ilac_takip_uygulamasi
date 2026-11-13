import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/family_service.dart';
import 'auth_widgets.dart';
import 'invite_code_screen.dart';

/// Aile üyesinin giriş sonrası ekranı: takip ettiği yaşlılar, yaşlı ekleme,
/// davet kodları, koda katılma ve çıkış.
///
/// Not: Bu ekran backend işlemlerini denemek için yalın tutuldu. Entegrasyonda
/// her yaşlıya tıklanınca Yaman'ın aile paneli açılacak.
class FamilyHomeScreen extends StatelessWidget {
  const FamilyHomeScreen({
    super.key,
    required this.user,
    required this.authService,
    required this.familyService,
    this.onOpenFamily,
  });

  final AppUser user;
  final AuthService authService;
  final FamilyService familyService;

  /// Bir yaşlıya tıklanınca (entegrasyonda aile panelini açar).
  final void Function(Family family)? onOpenFamily;

  Future<String?> _askText(BuildContext context,
      {required String title, required String label, String? hint}) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(fontSize: 20),
          decoration: InputDecoration(labelText: label, hintText: hint),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: const Text('Tamam')),
        ],
      ),
    );
  }

  Future<void> _addElder(BuildContext context) async {
    final name = await _askText(context,
        title: 'Yaşlı ekle', label: 'Yaşlının adı', hint: 'Ör. Fatma Yılmaz');
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    try {
      final (family, invite) =
          await familyService.createFamily(uid: user.uid, elderName: name);
      if (!context.mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              InviteCodeScreen(invite: invite, elderName: family.elderName)));
    } catch (e) {
      if (context.mounted) showMessage(context, e);
    }
  }

  Future<void> _newCode(BuildContext context, Family family, InviteType type) async {
    try {
      final invite = await familyService.createInvite(
          uid: user.uid, familyId: family.id, type: type);
      if (!context.mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              InviteCodeScreen(invite: invite, elderName: family.elderName)));
    } catch (e) {
      if (context.mounted) showMessage(context, e);
    }
  }

  Future<void> _joinWithCode(BuildContext context) async {
    final code = await _askText(context,
        title: 'Koda katıl', label: 'Davet kodu', hint: 'Ör. P4R8ST');
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    try {
      await familyService.joinAsMember(uid: user.uid, code: code);
      if (context.mounted) showMessage(context, 'Aileye katıldınız.');
    } catch (e) {
      if (context.mounted) showMessage(context, e);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Family family) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yaşlıyı sil'),
        content: Text(
            '${family.elderName} ve bütün ilaç, saat ve geçmiş kayıtları kalıcı olarak silinecek. Bu işlem geri alınamaz.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Kalıcı olarak sil')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await familyService.deleteFamily(uid: user.uid, familyId: family.id);
    } catch (e) {
      if (context.mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Merhaba, ${user.displayName}'),
        actions: [
          IconButton(
            tooltip: 'Çıkış yap',
            icon: const Icon(Icons.logout_rounded),
            onPressed: authService.signOut,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addElder(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Yaşlı ekle'),
      ),
      body: StreamBuilder<List<Family>>(
        stream: familyService.watchFamiliesOfMember(user.uid),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(ServiceExceptionText.of(snap.error!)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final families = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              if (families.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Henüz takip ettiğiniz bir yaşlı yok. "Yaşlı ekle" ile başlayın '
                    'veya size verilen bir davet kodu varsa "Koda katıl"ı kullanın.',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              for (final f in families)
                Card(
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: const Icon(Icons.elderly_rounded, size: 40),
                    title: Text(f.elderName, style: const TextStyle(fontSize: 22)),
                    subtitle: Text(
                      f.hasElderDevice
                          ? 'Telefonu bağlı · ${f.memberUids.length} aile üyesi'
                          : 'Telefonu henüz bağlanmadı · ${f.memberUids.length} aile üyesi',
                      style: const TextStyle(fontSize: 16),
                    ),
                    onTap: onOpenFamily == null ? null : () => onOpenFamily!(f),
                    trailing: PopupMenuButton<String>(
                      tooltip: 'Seçenekler',
                      onSelected: (v) {
                        switch (v) {
                          case 'elder':
                            _newCode(context, f, InviteType.elder);
                          case 'member':
                            _newCode(context, f, InviteType.member);
                          case 'leave':
                            familyService
                                .leaveFamily(uid: user.uid, familyId: f.id)
                                .catchError((Object e) {
                              if (context.mounted) showMessage(context, e);
                            });
                          case 'delete':
                            _confirmDelete(context, f);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'elder',
                            child: Text('Yaşlının telefonu için yeni kod')),
                        PopupMenuItem(
                            value: 'member', child: Text('Aile üyesi davet et')),
                        PopupMenuItem(value: 'leave', child: Text('Takibi bırak')),
                        PopupMenuItem(value: 'delete', child: Text('Yaşlıyı sil')),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              BigButton(
                label: 'Koda katıl',
                icon: Icons.key_rounded,
                outlined: true,
                onPressed: () => _joinWithCode(context),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Stream hatalarını Türkçe metne çevirir.
class ServiceExceptionText {
  static String of(Object error) => error is Exception
      ? (error.toString().contains('permission-denied')
          ? 'Bu verileri görme yetkiniz yok.'
          : 'Veriler yüklenirken bir hata oluştu.')
      : 'Veriler yüklenirken bir hata oluştu.';
}
