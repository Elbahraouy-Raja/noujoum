import 'models.dart';
import 'store.dart';

/// Accès de démonstration. Ils n'existent que si `Config.demoMode` vaut `true`.
class DemoAccess {
  static const adminEmail = 'admin@noujoum.test';
  static const adminPassword = 'Admin-Demo-2026';
  static const clientEmail = 'client@noujoum.test';
  static const clientPassword = 'Client-Demo-2026';
}

void seedDemo(Store s) {
  final t = s.today;
  DateTime d(int n) => addDays(t, n);

  s.houses.addAll([
    House(
      id: 'h1',
      name: 'Riad Noujoum',
      city: 'Marrakech',
      address: 'Quartier de la médina, Marrakech',
      phone: '+212 500 000 001',
      story: 'Un riad au calme de la médina, avec son patio planté, son bassin et sa terrasse au soleil.',
      cover: 'assets/photos/riad_1.jpg',
    ),
    House(
      id: 'h2',
      name: 'Villa Palmier',
      city: 'Essaouira',
      address: 'Quartier de la plage, Essaouira',
      phone: '+212 500 000 002',
      story: 'Une villa lumineuse ouverte sur le jardin, avec une grande cuisine à partager.',
      cover: 'assets/photos/villa_1.jpg',
    ),
    House(
      id: 'h3',
      name: 'Maison Horizon',
      city: 'Rabat',
      address: 'Centre-ville, Rabat',
      phone: '+212 500 000 003',
      story: 'Des chambres modernes en ville, proches de la gare et des musées.',
      cover: 'assets/photos/horizon_1.jpg',
    ),
  ]);

  Room r(String id, String h, String name, RoomType type, int price, int capacity, int surface, List<String> photos, String text, Set<Amenity> a) =>
      Room(
        id: id,
        houseId: h,
        name: name,
        description: text,
        type: type,
        price: price,
        capacity: capacity,
        surface: surface, //
        amenities: {Amenity.wifi, ...a},
        photos: [for (final p in photos) 'assets/photos/$p.jpg'],
      );

  s.rooms.addAll([
    r(
      'r1',
      'h1',
      'Chambre Arcade',
      RoomType.double,
      620,
      2,
      22,
      ['arcade_1', 'arcade_2', 'riad_2'],
      'Un grand lit sous une arcade blanche, des touches de moutarde et une baignoire en pierre.',
      {Amenity.clim, Amenity.bain, Amenity.the},
    ),
    r(
      'r2',
      'h1',
      'Chambre Lanterne',
      RoomType.double,
      680,
      2,
      24,
      ['lanterne_1', 'lanterne_2', 'lanterne_3', 'riad_5'],
      'Lit en bois sculpté, murs en tadelakt et lumière douce des lanternes.',
      {Amenity.clim, Amenity.bain, Amenity.the, Amenity.coffre},
    ),
    r(
      'r3',
      'h1',
      'Chambre Médina',
      RoomType.twin,
      560,
      2,
      26,
      ['medina_1', 'medina_2', 'riad_6'],
      'Deux lits confortables, un coin salon et une salle de bain ouverte sur la verdure.',
      {Amenity.clim, Amenity.bain, Amenity.tv},
    ),
    r(
      'r4',
      'h1',
      'Suite du Patio',
      RoomType.family,
      980,
      3,
      45,
      ['patio_1', 'patio_2', 'riad_3', 'riad_4'],
      'Une suite spacieuse avec salon et tapis berbère, à deux pas du patio.',
      {Amenity.clim, Amenity.bain, Amenity.the, Amenity.vue},
    ),
    r(
      'r5',
      'h2',
      'Chambre Palmier',
      RoomType.double,
      540,
      2,
      20,
      ['palmier_1', 'palmier_2', 'villa_1'],
      'Une chambre blanche et apaisante, avec bureau et salle d’eau moderne.',
      {Amenity.bureau, Amenity.bain},
    ),
    r(
      'r6',
      'h2',
      'Suite Jardin',
      RoomType.family,
      890,
      3,
      38,
      ['jardin_1', 'jardin_2', 'villa_2', 'villa_3'],
      'De grandes baies vitrées sur le jardin, et l’accès au salon et à la cuisine de la villa.',
      {Amenity.vue, Amenity.bain, Amenity.tv, Amenity.balcon},
    ),
    r(
      'r7',
      'h3',
      'Chambre Horizon',
      RoomType.double,
      590,
      2,
      28,
      ['horizon_1', 'horizon_2', 'horizon_3', 'horizon_4'],
      'Beaucoup de lumière, un coin salon et une grande salle de bain en marbre.',
      {Amenity.clim, Amenity.tv, Amenity.bain, Amenity.vue},
    ),
    r(
      'r8',
      'h3',
      'Chambre Duo',
      RoomType.twin,
      470,
      2,
      22,
      ['duo_1', 'duo_2'],
      'Deux lits séparés, pratique pour un voyage entre amis ou collègues.',
      {Amenity.clim, Amenity.tv},
    ),
    r(
      'r9',
      'h3',
      'Chambre Bleue',
      RoomType.single,
      380,
      1,
      14,
      ['bleue_1', 'bleue_2'],
      'Une chambre pour une personne, claire et calme.',
      {Amenity.bureau},
    ),
  ]);

  final admin = s.makeUser(
    name: 'Équipe Noujoum',
    email: DemoAccess.adminEmail,
    phone: '+212 500 000 000',
    password: DemoAccess.adminPassword,
    role: Role.admin,
  );
  final client = s.makeUser(name: 'Salma Amrani', email: DemoAccess.clientEmail, phone: '+212 600 000 001', password: DemoAccess.clientPassword)
    ..favorites.addAll(['r2', 'r5']);
  s.users.addAll([admin, client]);

  var n = 0;
  Booking b(
    String user,
    String name,
    List<String> ids,
    int start,
    int nights,
    int guests,
    Status st, {
    Set<Extra> extras = const {},
    String note = '',
    String reason = '',
  }) {
    n++;
    final k = Booking(
      id: 'b$n',
      ref: 'NJ${(n * 379 + 1000)}',
      userId: user,
      houseId: s.room(ids.first)!.houseId,
      roomIds: ids,
      roomNames: [for (final i in ids) s.room(i)!.name],
      checkIn: d(start),
      checkOut: d(start + nights),
      guests: guests,
      extras: {...extras},
      guestName: name,
      guestPhone: '+212 600 000 ${(n + 1).toString().padLeft(3, '0')}',
      total: s.quote(ids, nights, guests, extras),
      createdAt: s.now().subtract(Duration(hours: 3 * n, days: start < 0 ? -start + 6 : 0)),
      note: note,
      status: st,
      reason: reason,
      decidedAt: st == Status.pending ? null : s.now(),
    );
    s.bookings.add(k);
    return k;
  }

  const ok = Status.approved;
  // Séjours de la cliente de démonstration
  final done = b(client.id, client.name, ['r1'], -34, 3, 2, ok, extras: {Extra.petitDej});
  b(client.id, client.name, ['r2'], -12, 2, 2, ok);
  b(client.id, client.name, ['r5'], 9, 3, 2, ok, extras: {Extra.petitDej, Extra.transfert});
  b(client.id, client.name, ['r3', 'r4'], 24, 4, 5, Status.pending, extras: {Extra.petitDej}, note: 'Nous arriverons vers 22 h.');
  // Aujourd'hui dans les maisons
  b('', 'Yassine Berrada', ['r1'], -1, 4, 2, ok, extras: {Extra.petitDej});
  b('', 'Claire Martin', ['r2'], 0, 3, 2, ok, extras: {Extra.hammam});
  b('', 'Omar Tazi', ['r4'], -3, 3, 3, ok);
  b('', 'Inès Alaoui', ['r3'], -2, 5, 1, ok);
  b('', 'Marta Silva', ['r5'], 0, 2, 2, ok, extras: {Extra.diner});
  // Demandes à traiter
  b('visiteur', 'Nadia Fassi', ['r2'], 5, 2, 2, Status.pending, extras: {Extra.petitDej, Extra.hammam}, note: 'C’est pour un anniversaire.');
  b('visiteur', 'Hugo Lambert', ['r5'], 3, 3, 2, Status.pending);
  // À venir
  b('', 'Leïla Naciri', ['r1'], 6, 4, 2, ok);
  b('', 'Samir Idrissi', ['r3'], 3, 4, 1, ok);
  b('', 'Anna Rossi', ['r4'], 11, 5, 2, ok);
  b('', 'Karim Bennis', ['r7'], -1, 3, 2, ok, extras: {Extra.petitDej});
  b('', 'Julie Moreau', ['r6'], 4, 5, 3, ok, extras: {Extra.transfert});
  b('', 'Mehdi Chraibi', ['r9'], 1, 2, 1, ok);
  // Mois précédents
  const names = ['Sofia Lahlou', 'Thomas Petit', 'Hind Kabbaj', 'Paul Garnier', 'Rania Saidi', 'Adil Mansouri'];
  var k = 0;
  const past = [
    ('r2', -20, 4), ('r5', -26, 5), ('r4', -45, 6), ('r3', -52, 4), ('r1', -60, 5), ('r1', -71, 7), ('r3', -80, 4), //
    ('r5', -88, 6), ('r2', -101, 5), ('r2', -110, 6), ('r4', -121, 5), ('r3', -132, 7), ('r1', -140, 4), ('r5', -150, 6),
    ('r7', -15, 4), ('r6', -38, 6), ('r8', -48, 3), ('r7', -66, 5), ('r9', -75, 4), ('r6', -95, 5), ('r7', -126, 4), ('r8', -144, 5),
  ];
  for (final (room, start, nights) in past) {
    b('', names[k++ % names.length], [room], start, nights, 1, ok, extras: {Extra.petitDej});
  }

  void rv(String room, String who, int stars, String text, int days, [String booking = '']) =>
      s.reviews.add(Review(id: 'v${s.reviews.length}', roomId: room, bookingId: booking, author: who, stars: stars, text: text, date: d(-days)));
  rv('r1', 'Salma', 5, 'Chambre confortable et très calme, le patio est superbe.', 30, done.id);
  rv('r1', 'Thomas', 4, 'Jolie décoration, lit agréable.', 64);
  rv('r2', 'Hind', 5, 'Ambiance chaleureuse et accueil parfait.', 15);
  rv('r3', 'Paul', 4, 'Parfait pour voyager entre amis.', 76);
  rv('r4', 'Rania', 5, 'Très spacieuse, idéale avec notre fille.', 39);
  rv('r5', 'Adil', 5, 'Lumineuse et impeccable.', 21);
  rv('r6', 'Julie', 5, 'La vue sur le jardin au réveil est magnifique.', 33);
  rv('r7', 'Karim', 4, 'Chambre moderne et bien située.', 12);

  void nt(String to, String title, String body, int hours, String booking) => s.notices.add(
    Notice(
      id: 'n${s.notices.length}',
      to: to,
      title: title,
      body: body,
      date: s.now().subtract(Duration(hours: hours)),
      bookingId: booking,
    ),
  );
  nt('admin', 'Nouvelle demande de Nadia Fassi', 'Chambre Lanterne, 2 nuits.', 2, 'b10');
  nt('admin', 'Nouvelle demande de Hugo Lambert', 'Chambre Palmier, 3 nuits.', 5, 'b11');
  nt(client.id, 'Séjour approuvé', 'Villa Palmier vous attend. Chambre Palmier, 3 nuits.', 26, 'b3');
}
