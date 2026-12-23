DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Ajoute des jours de calendrier (sans erreur au changement d'heure).
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

int nightsBetween(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

enum Role { client, admin }

class User {
  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.salt,
    required this.hash,
    List<String>? favorites,
  }) : favorites = favorites ?? [];
  final String id, email;
  String name, phone, salt, hash;
  final Role role;
  final List<String> favorites;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'email': email, 'phone': phone, 'role': role.name, 'salt': salt, 'hash': hash, 'favorites': favorites, //
  };
  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'],
    name: j['name'],
    email: j['email'],
    phone: j['phone'],
    role: Role.values.byName(j['role']),
    salt: j['salt'],
    hash: j['hash'],
    favorites: List<String>.from(j['favorites'] ?? const []),
  );
}

class House {
  House({required this.id, required this.name, required this.city, required this.address, required this.phone, required this.story, this.cover = ''});
  final String id;
  String name, city, address, phone, story;

  /// Photo de la maison ; vide : la première photo de ses chambres.
  String cover;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'city': city, 'address': address, 'phone': phone, 'story': story, 'cover': cover, //
  };
  factory House.fromJson(Map<String, dynamic> j) =>
      House(id: j['id'], name: j['name'], city: j['city'], address: j['address'], phone: j['phone'], story: j['story'], cover: j['cover'] ?? '');
}

enum RoomType {
  single('Simple', 1, '1 lit simple'),
  double('Double', 2, '1 grand lit'),
  twin('Twin', 2, '2 lits simples'),
  family('Familiale', 4, 'idéale en famille');

  const RoomType(this.label, this.capacity, this.beds);
  final String label, beds;
  final int capacity;
}

enum Amenity {
  wifi('Wi-Fi'),
  clim('Climatisation'),
  bain('Salle de bain privée'),
  balcon('Balcon'),
  vue('Vue dégagée'),
  bureau('Bureau'),
  the('Thé de bienvenue'),
  coffre('Coffre-fort'),
  chauffage('Chauffage'),
  tv('Télévision');

  const Amenity(this.label);
  final String label;
}

class Room {
  Room({
    required this.id,
    required this.houseId,
    required this.name,
    required this.description,
    required this.type,
    required this.price,
    required this.capacity,
    required this.surface,
    required this.amenities,
    List<String>? photos,
    this.open = true,
  }) : photos = photos ?? [];
  final String id;
  String houseId, name, description;
  RoomType type;
  int price, capacity, surface;
  Set<Amenity> amenities;
  List<String> photos;

  /// Fermée par l'administrateur (travaux, saison) : invisible à la réservation.
  bool open;

  Map<String, dynamic> toJson() => {
    'id': id, 'houseId': houseId, 'name': name, 'description': description, 'type': type.name, 'price': price, //
    'capacity': capacity, 'surface': surface, 'amenities': [for (final a in amenities) a.name], //
    'photos': photos, 'open': open,
  };
  factory Room.fromJson(Map<String, dynamic> j) => Room(
    id: j['id'],
    houseId: j['houseId'],
    name: j['name'],
    description: j['description'],
    type: RoomType.values.byName(j['type']),
    price: j['price'],
    capacity: j['capacity'],
    surface: j['surface'],
    amenities: {for (final a in j['amenities']) Amenity.values.byName(a)},
    photos: List<String>.from(j['photos']),
    open: j['open'],
  );
}

enum Extra {
  petitDej('Petit-déjeuner', 'par personne et par jour', 60),
  diner('Dîner à la maison', 'par personne et par jour', 160),
  hammam('Hammam et gommage', 'par personne', 250),
  transfert('Transfert aéroport ou gare', 'par trajet', 200);

  const Extra(this.label, this.unit, this.price);
  final String label, unit;
  final int price;

  int cost(int guests, int nights) => switch (this) {
    petitDej || diner => price * guests * nights,
    hammam => price * guests,
    transfert => price,
  };
}

enum Status { pending, approved, refused, cancelled }

/// Statut vu par l'utilisateur, déduit des dates.
enum Phase {
  attente('En attente'),
  approuvee('Approuvée'),
  enCours('En cours'),
  terminee('Terminée'),
  refusee('Refusée'),
  annulee('Annulée');

  const Phase(this.label);
  final String label;
}

class Booking {
  Booking({
    required this.id,
    required this.ref,
    required this.userId,
    required this.houseId,
    required this.roomIds,
    required this.roomNames,
    required this.checkIn,
    required this.checkOut,
    required this.guests,
    required this.extras,
    required this.guestName,
    required this.guestPhone,
    required this.total,
    required this.createdAt,
    this.note = '',
    this.status = Status.pending,
    this.reason = '',
    this.decidedAt,
  });
  final String id, ref, houseId, guestName, guestPhone, note;

  /// Vide pour une réservation prise par téléphone par l'administrateur.
  final String userId;
  final List<String> roomIds, roomNames;
  final DateTime checkIn, checkOut, createdAt;
  final int guests, total;
  final Set<Extra> extras;
  Status status;
  String reason;
  DateTime? decidedAt;

  int get nights => nightsBetween(checkIn, checkOut);

  /// Une demande en attente bloque les dates, comme une réservation approuvée.
  bool get blocks => status == Status.pending || status == Status.approved;

  /// Le jour du départ est libre pour une nouvelle arrivée.
  bool overlaps(DateTime a, DateTime b) => checkIn.isBefore(b) && a.isBefore(checkOut);

  Phase phase(DateTime now) {
    final today = dayOf(now);
    return switch (status) {
      Status.pending => Phase.attente,
      Status.refused => Phase.refusee,
      Status.cancelled => Phase.annulee,
      Status.approved =>
        !today.isBefore(checkOut)
            ? Phase.terminee
            : today.isBefore(checkIn)
            ? Phase.approuvee
            : Phase.enCours,
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'ref': ref, 'userId': userId, 'houseId': houseId, 'roomIds': roomIds, 'roomNames': roomNames, //
    'checkIn': checkIn.toIso8601String(), 'checkOut': checkOut.toIso8601String(), 'guests': guests,
    'extras': [for (final e in extras) e.name], 'guestName': guestName, 'guestPhone': guestPhone, //
    'total': total, 'createdAt': createdAt.toIso8601String(), 'note': note, 'status': status.name,
    'reason': reason, 'decidedAt': decidedAt?.toIso8601String(),
  };
  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
    id: j['id'],
    ref: j['ref'],
    userId: j['userId'],
    houseId: j['houseId'],
    roomIds: List<String>.from(j['roomIds']),
    roomNames: List<String>.from(j['roomNames']),
    checkIn: DateTime.parse(j['checkIn']),
    checkOut: DateTime.parse(j['checkOut']),
    guests: j['guests'],
    extras: {for (final e in j['extras']) Extra.values.byName(e)},
    guestName: j['guestName'],
    guestPhone: j['guestPhone'],
    total: j['total'],
    createdAt: DateTime.parse(j['createdAt']),
    note: j['note'],
    status: Status.values.byName(j['status']),
    reason: j['reason'],
    decidedAt: j['decidedAt'] == null ? null : DateTime.parse(j['decidedAt']),
  );
}

class Review {
  Review({
    required this.id,
    required this.roomId,
    required this.bookingId,
    required this.author,
    required this.stars,
    required this.text,
    required this.date,
  });
  final String id, roomId, bookingId, author, text;
  final int stars;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'id': id, 'roomId': roomId, 'bookingId': bookingId, 'author': author, 'stars': stars, 'text': text, 'date': date.toIso8601String(), //
  };
  factory Review.fromJson(Map<String, dynamic> j) => Review(
    id: j['id'],
    roomId: j['roomId'],
    bookingId: j['bookingId'],
    author: j['author'],
    stars: j['stars'],
    text: j['text'],
    date: DateTime.parse(j['date']),
  );
}

class Notice {
  Notice({required this.id, required this.to, required this.title, required this.body, required this.date, this.bookingId = '', this.read = false});

  /// Identifiant du client, ou `admin` pour toute l'équipe.
  final String id, to, title, body, bookingId;
  final DateTime date;
  bool read;

  Map<String, dynamic> toJson() => {
    'id': id, 'to': to, 'title': title, 'body': body, 'date': date.toIso8601String(), 'bookingId': bookingId, 'read': read, //
  };
  factory Notice.fromJson(Map<String, dynamic> j) => Notice(
    id: j['id'],
    to: j['to'],
    title: j['title'],
    body: j['body'],
    date: DateTime.parse(j['date']),
    bookingId: j['bookingId'],
    read: j['read'],
  );
}
