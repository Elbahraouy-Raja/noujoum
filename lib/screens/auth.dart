import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/models.dart';
import '../data/seed.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/photo.dart';
import '../widgets/ui.dart';
import 'admin/shell.dart';
import '../widgets/icons.dart';

/// Demande une connexion ; renvoie `true` si l'utilisateur est connecté ensuite.
Future<bool> askLogin(BuildContext context, String why) async {
  await Navigator.push(context, SoftRoute(AuthScreen(why: why)));
  return context.mounted && context.read.me != null;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.why, this.adminSetup = false});
  final String? why;

  /// Premier lancement sans démonstration : créer le compte administrateur.
  final bool adminSetup;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _mail = TextEditingController(), _phone = TextEditingController(), _pass = TextEditingController();
  late bool _new = widget.adminSetup;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _mail, _phone, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _go() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final s = context.read;
    final err = _new
        ? await s.signUp(
            name: _name.text,
            email: _mail.text,
            phone: _phone.text,
            password: _pass.text,
            role: widget.adminSetup ? Role.admin : Role.client,
          )
        : await s.signIn(_mail.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return toast(context, err, error: true);
    TextInput.finishAutofillContext();
    if (s.isAdmin) {
      Navigator.pushAndRemoveUntil(context, SoftRoute(const AdminShell()), (_) => false);
    } else {
      Navigator.pop(context);
      toast(context, 'Bienvenue ${s.me!.firstName}');
    }
  }

  void _demo(String mail, String pass) {
    setState(() => _new = false);
    _mail.text = mail;
    _pass.text = pass;
    WidgetsBinding.instance.addPostFrameCallback((_) => _go());
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion(
      value: overlayOnDark,
      child: Scaffold(
        backgroundColor: C.fond,
        body: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: 290 + top,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const Photo('assets/photos/riad_1.jpg'),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00341027), Color(0xE0200A18)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 22,
                      bottom: 46,
                      child: Row(
                        children: [
                          const LogoMark(size: 46, inverse: true),
                          const SizedBox(width: 12),
                          Text(Config.appName, style: T.h1.copyWith(color: C.blanc)),
                        ],
                      ),
                    ),
                    if (Navigator.canPop(context))
                      Positioned(
                        left: 16,
                        top: top + 8,
                        child: RoundBtn(Ico.close, label: 'Fermer', onTap: () => Navigator.pop(context)),
                      ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -24),
                child: Container(
                  decoration: const BoxDecoration(
                    color: C.fond,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  padding: const EdgeInsets.fromLTRB(22, 30, 22, 20),
                  child: AutofillGroup(
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedSwitcher(
                            duration: M.mid,
                            layoutBuilder: (c, p) => Stack(alignment: Alignment.centerLeft, children: [...p, ?c]),
                            child: Text(
                              widget.adminSetup
                                  ? 'Compte administrateur'
                                  : _new
                                  ? 'Créer un compte'
                                  : 'Se connecter',
                              key: ValueKey(_new),
                              style: T.h1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.adminSetup
                                ? 'Ce compte gère les maisons, les chambres et les demandes. Il se crée une seule fois.'
                                : widget.why ?? 'Pour réserver et suivre vos séjours.',
                            style: T.body.copyWith(color: C.gris),
                          ),
                          const SizedBox(height: 22),
                          AnimatedSize(
                            duration: M.mid,
                            curve: M.out,
                            alignment: Alignment.topCenter,
                            child: !_new
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Column(
                                      children: [
                                        Field(
                                          controller: _name,
                                          label: 'Nom complet',
                                          validator: needText,
                                          caps: TextCapitalization.words,
                                          autofill: const [AutofillHints.name],
                                        ),
                                        Field(
                                          controller: _phone,
                                          label: 'Téléphone',
                                          validator: needPhone,
                                          type: TextInputType.phone,
                                          autofill: const [AutofillHints.telephoneNumber],
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          Field(
                            controller: _mail,
                            label: 'E-mail',
                            validator: needMail,
                            type: TextInputType.emailAddress,
                            autofill: const [AutofillHints.email],
                          ),
                          Field(
                            controller: _pass,
                            label: 'Mot de passe',
                            secret: true,
                            validator: _new ? needPassword : needText,
                            autofill: [_new ? AutofillHints.newPassword : AutofillHints.password],
                          ),
                          const SizedBox(height: 4),
                          Btn(_new ? 'Créer mon compte' : 'Se connecter', busy: _busy, onTap: _go),
                          const SizedBox(height: 8),
                          if (!widget.adminSetup)
                            Center(
                              child: TextButton(
                                onPressed: () => setState(() => _new = !_new),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Text(
                                    _new ? 'J’ai déjà un compte' : 'Je n’ai pas encore de compte',
                                    style: T.strong.copyWith(color: C.accent),
                                  ),
                                ),
                              ),
                            ),
                          if (Config.demoMode && !_new) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: C.nappe, borderRadius: BorderRadius.circular(16)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Essayer l’application', style: T.h3.copyWith(color: C.encre)),
                                  const SizedBox(height: 4),
                                  const Text('Entrez en un geste avec un compte de démonstration.', style: T.small),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Btn(
                                          'Client',
                                          dense: true,
                                          tone: Tone.dark,
                                          onTap: _busy ? null : () => _demo(DemoAccess.clientEmail, DemoAccess.clientPassword),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Btn(
                                          'Admin',
                                          dense: true,
                                          onTap: _busy ? null : () => _demo(DemoAccess.adminEmail, DemoAccess.adminPassword),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
