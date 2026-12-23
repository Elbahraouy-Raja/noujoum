import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'admin/shell.dart';
import 'auth.dart';
import 'client/shell.dart';

/// Ouverture : le logo apparaît pendant le chargement des données.
class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final s = context.read;
    final still = MediaQuery.disableAnimationsOf(context);
    await Future.wait([s.load(), if (still) Future.value() else _c.forward().orCancel.catchError((_) {})]);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      SoftRoute(
        s.isAdmin
            ? const AdminShell()
            : s.needsAdminSetup
            ? const AuthScreen(adminSetup: true)
            : const ClientShell(),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: overlayOnDark,
    child: Scaffold(
      backgroundColor: C.accent,
      body: Center(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _c, curve: const Interval(0, .5)),
          child: ScaleTransition(
            scale: Tween(begin: .9, end: 1.0).animate(CurvedAnimation(parent: _c, curve: M.out)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LogoMark(size: 92, inverse: true),
                const SizedBox(height: 18),
                Text(Config.appName, style: T.hero.copyWith(fontSize: 40, color: C.blanc)),
                const SizedBox(height: 4),
                Text(Config.tagline, style: T.body.copyWith(color: C.accentDoux)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
