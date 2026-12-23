import 'package:dar_noujoum/data/storage.dart';
import 'package:dar_noujoum/data/store.dart';
import 'package:dar_noujoum/main.dart';
import 'package:dar_noujoum/screens/auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadFonts();
  });

  testWidgets('sans démonstration : le premier lancement crée l’administrateur', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 900);
    addTearDown(t.view.reset);
    Future<void> settle() async {
      for (var i = 0; i < 25; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    final s = Store(MemoryStorage(), clock: () => DateTime(2027, 1, 8, 20));
    expect(s.needsAdminSetup, isTrue);
    await t.pumpWidget(App(store: s, home: const AuthScreen(adminSetup: true)));
    await settle();
    final f = find.byType(EditableText);
    await t.enterText(f.at(0), 'Ma Maison');
    await t.enterText(f.at(1), '0612345678');
    await t.enterText(f.at(2), 'moi@exemple.test');
    await t.enterText(f.at(3), 'motdepasse');
    await t.ensureVisible(find.text('Créer mon compte'));
    await settle();
    await t.tap(find.text('Créer mon compte'));
    await settle();
    expect(s.isAdmin, isTrue);
    expect(find.textContaining('Ce soir'), findsOneWidget);
    // Une application vide guide vers la première maison.
    await t.tap(find.text('Chambres').last);
    await settle();
    expect(find.text('Commencez par une maison'), findsOneWidget);
    await t.tap(find.text('Planning').last);
    await settle();
    expect(find.text('Pas encore de chambre'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
