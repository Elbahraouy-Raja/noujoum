import 'package:material_ui/material_ui.dart';

import '../../data/store.dart';
import '../account.dart';
import '../client/shell.dart';
import 'dashboard.dart';
import 'houses.dart';
import 'planning.dart';
import 'requests.dart';
import 'rooms.dart';
import '../../widgets/icons.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.tab = 0});
  final int tab;
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _tab = widget.tab;
  void go(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final s = context.store;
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
                  DashboardScreen(onRequests: () => go(1), onPlanning: () => go(2)),
                  const RequestsScreen(),
                  const PlanningScreen(),
                  const RoomsScreen(),
                  AccountScreen(
                    extra: [
                      MenuRow(
                        Ico.businessOutline,
                        'Mes maisons',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HousesScreen())),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            NavBar(
              index: _tab,
              onTap: go,
              items: [
                const NavItem(Ico.homeOutline, Ico.home, 'Accueil'),
                NavItem(Ico.fileTrayFullOutline, Ico.fileTrayFull, 'Demandes', badge: s.pending.length),
                const NavItem(Ico.calendarOutline, Ico.calendar, 'Planning'),
                const NavItem(Ico.bedOutline, Ico.bed, 'Chambres'),
                const NavItem(Ico.personCircleOutline, Ico.personCircle, 'Compte'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
