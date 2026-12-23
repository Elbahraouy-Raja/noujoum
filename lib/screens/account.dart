import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'auth.dart';
import 'client/shell.dart';
import 'notices.dart';
import '../widgets/icons.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, this.extra = const []});

  /// Lignes ajoutées par l'espace administrateur.
  final List<Widget> extra;

  @override
  Widget build(BuildContext context) {
    final s = context.store, me = s.me;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            const Text('Compte', style: T.h1),
            const SizedBox(height: 22),
            Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: me == null ? C.nappe : C.accent,
                      child: me == null
                          ? const Icon(Ico.personOutline, color: C.gris, size: 30)
                          : Text(me.name.trim()[0].toUpperCase(), style: T.h1.copyWith(color: C.blanc)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(me?.name ?? 'Bienvenue', style: T.h2),
                          const SizedBox(height: 3),
                          Text(me?.email ?? 'Connectez-vous pour réserver et suivre vos séjours.', style: T.small.copyWith(fontSize: 14.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (me == null)
                  Btn('Se connecter ou créer un compte', onTap: () => askLogin(context, 'Pour réserver et suivre vos séjours.'))
                else ...[
                  ...extra,
                  if (extra.isEmpty)
                    MenuRow(
                      Ico.notificationsOutline,
                      'Notifications',
                      badge: s.unread,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen())),
                    ),
                  MenuRow(Ico.idCardOutline, 'Mes informations', onTap: () => _edit(context)),
                  MenuRow(Ico.keyOutline, 'Changer le mot de passe', onTap: () => _password(context)),
                  if (Config.demoMode)
                    MenuRow(
                      Ico.refreshOutline,
                      'Remettre la démonstration à zéro',
                      onTap: () async {
                        if (!await confirm(
                          context,
                          title: 'Tout remettre à zéro ?',
                          body: 'Vos réservations, chambres et comptes ajoutés sur ce téléphone seront effacés. Les données d’exemple reviennent.',
                          yes: 'Tout effacer',
                        )) {
                          return;
                        }
                        await s.resetDemo();
                        if (context.mounted) Navigator.pushAndRemoveUntil(context, SoftRoute(const ClientShell()), (_) => false);
                      },
                    ),
                  MenuRow(
                    Ico.logOutOutline,
                    'Se déconnecter',
                    danger: true,
                    onTap: () async {
                      await s.signOut();
                      if (context.mounted) Navigator.pushAndRemoveUntil(context, SoftRoute(const ClientShell()), (_) => false);
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context) {
    final s = context.read;
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: s.me!.name), phone = TextEditingController(text: s.me!.phone);
    showSheet(
      context,
      title: 'Mes informations',
      builder: (c) => Form(
        key: form,
        child: Column(
          children: [
            const SizedBox(height: 6),
            Field(controller: name, label: 'Nom complet', validator: needText, caps: TextCapitalization.words),
            Field(controller: phone, label: 'Téléphone', validator: needPhone, type: TextInputType.phone),
            Btn(
              'Enregistrer',
              onTap: () async {
                if (!form.currentState!.validate()) return;
                await s.updateMe(name: name.text, phone: phone.text);
                if (c.mounted) Navigator.pop(c);
                if (context.mounted) toast(context, 'Informations enregistrées.');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _password(BuildContext context) {
    final s = context.read;
    final form = GlobalKey<FormState>();
    final a = TextEditingController(), b = TextEditingController();
    showSheet(
      context,
      title: 'Changer le mot de passe',
      builder: (c) => Form(
        key: form,
        child: Column(
          children: [
            const SizedBox(height: 6),
            Field(controller: a, label: 'Mot de passe actuel', validator: needText, secret: true),
            Field(controller: b, label: 'Nouveau mot de passe', validator: needPassword, secret: true),
            Btn(
              'Changer le mot de passe',
              onTap: () async {
                if (!form.currentState!.validate()) return;
                final e = await s.changePassword(a.text, b.text);
                if (e != null) return c.mounted ? toast(c, e, error: true) : null;
                if (c.mounted) Navigator.pop(c);
                if (context.mounted) toast(context, 'Mot de passe changé.');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class MenuRow extends StatelessWidget {
  const MenuRow(this.icon, this.label, {super.key, required this.onTap, this.badge = 0, this.danger = false});
  final IconData icon;
  final String label;
  final int badge;
  final bool danger;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = danger ? C.rougeFonce : C.encre;
    return Pressable(
      scale: .98,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: C.ligne)),
        ),
        child: Row(
          children: [
            Icon(icon, color: c, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(label, style: T.body.copyWith(color: c)),
              ),
            ),
            if (badge > 0) CountDot(badge),
            if (!danger) const Icon(Ico.chevronForward, color: C.gris),
          ],
        ),
      ),
    );
  }
}
