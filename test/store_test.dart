import 'package:dar_noujoum/data/models.dart';
import 'package:dar_noujoum/data/seed.dart';
import 'package:dar_noujoum/data/storage.dart';
import 'package:dar_noujoum/data/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  late MemoryStorage mem;
  late Store s;
  var now = DateTime(2027, 3, 26, 10); // le passage à l'heure d'été tombe pendant les séjours
  DateTime d(int n) => addDays(dayOf(now), n);

  setUpAll(() => initializeDateFormatting('fr'));
  setUp(() async {
    now = DateTime(2027, 3, 26, 10);
    mem = MemoryStorage();
    s = Store(mem, clock: () => now);
    await s.load();
  });

  Future<void> client() async => expect(await s.signIn(DemoAccess.clientEmail, DemoAccess.clientPassword), isNull);
  Future<void> admin() async => expect(await s.signIn(DemoAccess.adminEmail, DemoAccess.adminPassword), isNull);
  Future<(Booking?, String?)> ask(List<String> rooms, int a, int b, {int guests = 1}) {
    s.draft.roomIds
      ..clear()
      ..addAll(rooms);
    s.setDates(d(a), d(b));
    s.setGuests(guests);
    return s.requestBooking(extras: {}, name: 'Test', phone: '0600000000');
  }

  test('les données de démonstration ne contiennent aucun chevauchement', () {
    for (final a in s.bookings.where((b) => b.blocks)) {
      for (final b in s.bookings.where((b) => b.blocks && b.id != a.id)) {
        final shared = a.roomIds.toSet().intersection(b.roomIds.toSet());
        expect(shared.isNotEmpty && a.overlaps(b.checkIn, b.checkOut), isFalse, reason: '${a.id} / ${b.id}');
      }
    }
  });

  test('connexion : mauvais mot de passe refusé, mot de passe jamais stocké en clair', () async {
    expect(await s.signIn(DemoAccess.adminEmail, 'faux'), isNotNull);
    expect(s.me, isNull);
    await admin();
    expect(s.isAdmin, isTrue);
    expect(mem.data.values.join(), isNot(contains(DemoAccess.adminPassword)));
  });

  test('inscription : e-mail unique, et pas de second administrateur', () async {
    expect(await s.signUp(name: 'A', email: ' CLIENT@noujoum.test ', phone: '1', password: 'x'), isNotNull);
    expect(await s.signUp(name: 'A', email: 'a@a.test', phone: '1', password: 'x', role: Role.admin), isNotNull);
    expect(await s.signUp(name: 'A', email: 'a@a.test', phone: '1', password: 'x'), isNull);
    expect(s.me!.role, Role.client);
  });

  test('réserver plusieurs chambres, puis approbation', () async {
    await client();
    final (b, err) = await ask(['r1', 'r2'], 60, 63, guests: 4);
    expect(err, isNull);
    expect(b!.nights, 3);
    expect(b.total, (620 + 680) * 3);
    expect(b.phase(now), Phase.attente);
    await admin();
    expect(s.unread, greaterThan(0));
    expect(await s.approve(b.id), isNull);
    expect(await s.approve(b.id), isNotNull);
    await client();
    expect(s.myNotices.first.title, 'Séjour approuvé');
  });

  test('une demande en attente bloque les dates, un refus les libère', () async {
    await client();
    final (b, _) = await ask(['r1'], 60, 63);
    expect((await ask(['r1'], 62, 64)).$2, contains('n’est plus libre'));
    expect((await ask(['r1'], 63, 65)).$2, isNull, reason: 'le jour du départ est réservable');
    expect((await ask(['r1'], 58, 60)).$2, isNull, reason: 'partir le jour d’une arrivée');
    await admin();
    await s.refuse(b!.id, 'Travaux');
    expect(s.isFree('r1', d(60), d(63)), isTrue);
  });

  test('capacité, dates passées, chambre fermée, visiteur non connecté', () async {
    expect((await ask(['r1'], 60, 62)).$2, contains('Connectez-vous'));
    await client();
    expect((await ask(['r1'], 60, 62, guests: 3)).$2, contains('2 personnes'));
    expect((await ask(['r1'], -5, -3)).$2, contains('passée'));
    expect((await ask(['r1'], 60, 60)).$2, isNotNull);
    expect((await ask([], 60, 62)).$2, isNotNull);
    await s.saveRoom(s.room('r1')!..open = false);
    expect((await ask(['r1'], 60, 62)).$2, isNotNull);
  });

  test('annulation : possible avant l’arrivée, pas pendant le séjour', () async {
    await client();
    final (b, _) = await ask(['r1'], 60, 63);
    now = now.add(const Duration(days: 61));
    expect(await s.cancel(b!.id), contains('commencé'));
    now = now.subtract(const Duration(days: 10));
    expect(await s.cancel(b.id), isNull);
    expect(s.isFree('r1', b.checkIn, b.checkOut), isTrue);
  });

  test('les données survivent au redémarrage, les demandes périmées expirent', () async {
    await client();
    final (b, _) = await ask(['r1'], 60, 63);
    final again = Store(mem, clock: () => now);
    await again.load();
    expect(again.me!.email, DemoAccess.clientEmail);
    expect(again.bookings.length, s.bookings.length);
    final later = Store(mem, clock: () => now.add(const Duration(days: 70)));
    await later.load();
    final x = later.bookings.firstWhere((e) => e.id == b!.id);
    expect(x.status, Status.refused);
    expect(x.reason, contains('expiré'));
  });

  test('des données abîmées sont mises de côté, pas perdues', () async {
    mem.data['noujoum.v3'] = '{cassé';
    final x = Store(mem, clock: () => now);
    await x.load();
    expect(x.rooms, isNotEmpty);
    expect(mem.data['noujoum.v3.illisible'], '{cassé');
  });

  test('on ne supprime pas une chambre réservée, ni une maison non vide', () async {
    await admin();
    expect(await s.deleteRoom('r2'), isNotNull);
    expect(await s.deleteHouse('h1'), isNotNull);
    final free = Room.fromJson(s.room('r2')!.toJson()..['id'] = 'rx');
    await s.saveRoom(free);
    expect(await s.deleteRoom('rx'), isNull);
  });

  test('avis : seulement après le séjour, une seule fois', () async {
    await client();
    final past = s.myBookings.firstWhere((b) => b.checkIn == d(-12));
    final next = s.myBookings.firstWhere((b) => b.checkIn == d(9));
    expect(s.canReview(next), isFalse);
    expect(s.canReview(past), isTrue);
    await s.addReview(past, 5, 'Super');
    expect(s.canReview(past), isFalse);
  });

  test('nuits comptées juste au changement d’heure', () {
    expect(nightsBetween(DateTime(2027, 3, 27), DateTime(2027, 3, 29)), 2);
    expect(addDays(DateTime(2027, 10, 30), 2), DateTime(2027, 11, 1));
  });
}
