import 'package:material_ui/material_ui.dart';

import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import '../account.dart';
import 'bookings.dart';
import 'checkout.dart';
import 'favorites.dart';
import 'home.dart';
import '../../widgets/icons.dart';

class NavItem {
  const NavItem(this.icon, this.active, this.label, {this.badge = 0});
  final IconData icon, active;
  final String label;
  final int badge;
}

/// Barre de navigation blanche ; l'onglet actif prend la couleur d'accent.
class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.items, required this.index, required this.onTap});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.15,
    child: Container(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: C.blanc,
        border: Border(top: BorderSide(color: C.ligne)),
      ),
      child: SizedBox(
        height: 66,
        child: Row(
          children: [
            for (final (i, it) in items.indexed)
              Expanded(
                child: Pressable(
                  label: it.badge > 0 ? '${it.label}, ${it.badge}' : it.label,
                  selected: i == index,
                  scale: .92,
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: M.mid,
                        curve: M.out,
                        height: 30,
                        width: i == index ? 58 : 44,
                        decoration: BoxDecoration(color: i == index ? C.accent : C.blanc, borderRadius: BorderRadius.circular(16)),
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Icon(i == index ? it.active : it.icon, size: 22, color: i == index ? C.blanc : C.gris),
                            if (it.badge > 0) Positioned(right: 1, top: -4, child: CountDot(it.badge, size: 18)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        it.label,
                        maxLines: 1,
                        style: T.small.copyWith(
                          fontSize: 11.5,
                          height: 1.2,
                          fontWeight: i == index ? FontWeight.w600 : FontWeight.w500,
                          color: i == index ? C.accent : C.gris,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Pages gardées en mémoire ; seule la page visible s'anime.
class TabStack extends StatelessWidget {
  const TabStack({super.key, required this.index, required this.children});
  final int index;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (final (i, c) in children.indexed)
        Offstage(
          offstage: i != index,
          child: TickerMode(
            enabled: i == index,
            child: AnimatedOpacity(opacity: i == index ? 1 : 0, duration: const Duration(milliseconds: 220), child: c),
          ),
        ),
    ],
  );
}

class ClientShell extends StatefulWidget {
  const ClientShell({super.key, this.tab = 0});
  final int tab;
  @override
  State<ClientShell> createState() => ClientShellState();
}

class ClientShellState extends State<ClientShell> {
  late int _tab = widget.tab;
  void go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final next = s.myBookings.where((b) => b.blocks && b.checkOut.isAfter(s.today)).length;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (did, _) => did ? null : go(0),
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: TabStack(
                index: _tab,
                children: [
                  const HomeScreen(),
                  FavoritesScreen(onExplore: () => go(0)),
                  BookingsScreen(onExplore: () => go(0)),
                  const AccountScreen(),
                ],
              ),
            ),
            const DraftBar(),
            NavBar(
              index: _tab,
              onTap: go,
              items: [
                const NavItem(Ico.search, Ico.search, 'Explorer'),
                const NavItem(Ico.heartOutline, Ico.heart, 'Favoris'),
                NavItem(Ico.briefcaseOutline, Ico.briefcase, 'Séjours', badge: next),
                const NavItem(Ico.personCircleOutline, Ico.personCircle, 'Compte'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Résumé des chambres choisies ; monte dès la première sélection.
class DraftBar extends StatelessWidget {
  const DraftBar({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store, d = s.draft;
    return AnimatedSize(
      duration: M.mid,
      curve: M.out,
      alignment: Alignment.topCenter,
      child: d.roomIds.isEmpty
          ? const SizedBox(width: double.infinity)
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
              decoration: const BoxDecoration(
                color: C.blanc,
                border: Border(top: BorderSide(color: C.ligne)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        d.hasDates
                            ? CountText(s.quote(d.roomIds, d.nights, d.guests, {}), style: T.h3)
                            : Text(plural(d.roomIds.length, 'chambre choisie', 'chambres choisies'), style: T.h3),
                        const SizedBox(height: 2),
                        Text(
                          d.hasDates ? '${plural(d.roomIds.length, 'chambre')}, ${plural(d.nights, 'nuit')}' : 'Il reste à choisir les dates',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T.small,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Btn(
                    'Continuer',
                    dense: true,
                    expand: false,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen())),
                  ),
                ],
              ),
            ),
    );
  }
}
