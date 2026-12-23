import 'package:dar_noujoum/data/models.dart';
import 'package:dar_noujoum/data/storage.dart';
import 'package:dar_noujoum/data/store.dart';
import 'package:dar_noujoum/main.dart';
import 'package:dar_noujoum/screens/client/checkout.dart';
import 'package:dar_noujoum/screens/client/home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers.dart';

/// Parcours complet dans la vraie interface, sur plusieurs tailles d'écran.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    await loadFonts();
  });

  // Les scènes s'animent en continu : on avance le temps au lieu d'attendre l'arrêt.
  Future<void> settle(WidgetTester t, [int n = 14]) async {
    for (var i = 0; i < n; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await settle(t, 3);
    await t.tap(f.first);
    await settle(t);
  }

  Future<Store> start(WidgetTester t, Size size, {double text = 1}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final s = Store(MemoryStorage(), clock: () => DateTime(2027, 1, 8, 20));
    await t.pumpWidget(App(store: s));
    await settle(t, 45);
    return s;
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  }

  for (final (size, text) in const [(Size(411, 890), 1.0), (Size(360, 640), 1.0), (Size(360, 720), 1.4)]) {
    testWidgets('réserver puis approuver, écran $size, texte x$text', (t) async {
      final s = await start(t, size, text: text);
      expect(find.text('Riad Noujoum'), findsWidgets);
      s.setDates(DateTime(2027, 3, 1), DateTime(2027, 3, 4));
      await settle(t);
      expect(find.text('9 chambres libres'), findsOneWidget);

      // Ouvrir la première chambre et réserver, sans compte
      final card = find.byType(ListingCard).first;
      await t.scrollUntilVisible(find.text('Chambre Arcade'), 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(card);
      await settle(t);
      await t.tapAt(t.getCenter(card));
      await settle(t);
      await tap(t, find.text('Réserver'));
      expect(find.byType(CheckoutScreen), findsOneWidget);
      await tap(t, find.text('Petit-déjeuner'));
      final fields = find.byType(EditableText);
      await t.enterText(fields.at(0), 'Test Client');
      await t.enterText(fields.at(1), '0612345678');
      await settle(t);
      await tap(t, find.text('Envoyer la demande'));
      expect(find.text('Essayer l’application'), findsOneWidget, reason: 'la connexion est demandée');
      await tap(t, find.text('Client'));
      await settle(t, 40);
      expect(find.text('Demande envoyée'), findsOneWidget);
      final b = s.bookings.last;
      expect(b.status, Status.pending);
      expect(b.total, (620 + 60 * 2) * 3);
      await tap(t, find.text('Suivre ma demande'));
      expect(find.text('Vos séjours'), findsOneWidget);

      // Passer côté admin
      await tap(t, find.text('Compte'));
      await tap(t, find.text('Se déconnecter'));
      await tap(t, find.text('Compte'));
      await tap(t, find.text('Se connecter ou créer un compte'));
      await tap(t, find.text('Admin'));
      await settle(t, 20);
      expect(find.textContaining('Ce soir'), findsOneWidget);
      for (final tab in ['Demandes', 'Planning', 'Chambres', 'Compte', 'Demandes']) {
        await tap(t, find.text(tab).last);
      }
      final n = s.pending.length;
      expect(n, 4);
      await tap(t, find.text('Approuver'));
      await settle(t, 45); // le message de confirmation disparaît
      expect(s.pending.length, n - 1);

      // Refuser demande un motif
      await tap(t, find.text('Refuser'));
      await tap(t, find.text('Refuser la demande'));
      expect(s.pending.length, n - 1, reason: 'aucun refus sans motif');
      await settle(t, 45);
      await tap(t, find.text('La maison est complète.'));
      await tap(t, find.text('Refuser la demande'));
      expect(s.pending.length, n - 2);
      await end(t);
    });
  }

  testWidgets('glisser une demande vers la droite l’approuve', (t) async {
    final s = await start(t, const Size(411, 890));
    await s.signIn('admin@noujoum.test', 'Admin-Demo-2026');
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(App(store: s));
    await settle(t, 45);
    await tap(t, find.text('Demandes'));
    final n = s.pending.length;
    final name = s.pending.first.guestName;
    await t.drag(find.text(name).last, const Offset(60, 0));
    await settle(t);
    expect(s.pending.length, n, reason: 'un petit geste ne décide rien');
    await t.drag(find.text(name).last, const Offset(200, 0));
    await settle(t);
    expect(s.pending.length, n - 1);
    await end(t);
  });
}
