import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';

import '../config.dart';
import '../format.dart';
import 'models.dart';
import 'seed.dart';
import 'storage.dart';

/// Séjour en cours de composition par le client : dates, voyageurs, chambres.
class Draft {
  DateTime? checkIn, checkOut;
  int guests = 2;
  final List<String> roomIds = [];
  bool get hasDates => checkIn != null && checkOut != null;
  int get nights => hasDates ? nightsBetween(checkIn!, checkOut!) : 0;
}

/// État et règles métier de toute l'application.
class Store extends ChangeNotifier {
  Store(this._storage, {DateTime Function()? clock}) : now = clock ?? DateTime.now;

  final Storage _storage;
  final DateTime Function() now;
  final _rng = Random.secure();

  final users = <User>[];
  final houses = <House>[];
  final rooms = <Room>[];
  final bookings = <Booking>[];
  final reviews = <Review>[];
  final notices = <Notice>[];
  final draft = Draft();
  String? _sessionId;

  static const _key = 'noujoum.v3';

  DateTime get today => dayOf(now());
  User? get me => users.where((u) => u.id == _sessionId).firstOrNull;
  bool get isAdmin => me?.role == Role.admin;
  bool get needsAdminSetup => !users.any((u) => u.role == Role.admin);

  // ---------------------------------------------------------------- Stockage

  Future<void> load() async {
    final raw = await _storage.read(_key);
    var ok = false;
    if (raw != null) {
      try {
        _fromJson(jsonDecode(raw));
        ok = true;
      } catch (e) {
        // Données illisibles : on les met de côté au lieu de les effacer.
        await _storage.write('$_key.illisible', raw);
        debugPrint('Données locales illisibles : $e');
      }
    }
    if (!ok) {
      _clear();
      if (Config.demoMode) seedDemo(this);
    }
    _expireStale();
    await _persist();
    notifyListeners();
  }

  void _clear() {
    for (final l in [users, houses, rooms, bookings, reviews, notices]) {
      l.clear();
    }
    _sessionId = null;
    draft.roomIds.clear();
    draft.checkIn = draft.checkOut = null;
  }

  Future<void> resetDemo() async {
    _clear();
    seedDemo(this);
    await _commit();
  }

  void _fromJson(Map<String, dynamic> j) {
    _clear();
    List<Map<String, dynamic>> l(String k) => List<Map<String, dynamic>>.from(j[k]);
    users.addAll(l('users').map(User.fromJson));
    houses.addAll(l('houses').map(House.fromJson));
    rooms.addAll(l('rooms').map(Room.fromJson));
    bookings.addAll(l('bookings').map(Booking.fromJson));
    reviews.addAll(l('reviews').map(Review.fromJson));
    notices.addAll(l('notices').map(Notice.fromJson));
    _sessionId = j['session'];
  }

  Future<void> _writing = Future.value();
  Future<void> _persist() {
    final data = jsonEncode({
      'users': [for (final x in users) x.toJson()],
      'houses': [for (final x in houses) x.toJson()],
      'rooms': [for (final x in rooms) x.toJson()],
      'bookings': [for (final x in bookings) x.toJson()],
      'reviews': [for (final x in reviews) x.toJson()],
      'notices': [for (final x in notices) x.toJson()],
      'session': _sessionId,
    });
    // Les écritures se suivent, jamais en parallèle.
    return _writing = _writing.catchError((_) {}).then((_) => _storage.write(_key, data));
  }

  Future<void> _commit() async {
    notifyListeners();
    await _persist();
  }

  String newId() => List.generate(12, (_) => _rng.nextInt(36).toRadixString(36)).join();

  String _newRef() {
    const abc = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    while (true) {
      final r = List.generate(5, (_) => abc[_rng.nextInt(abc.length)]).join();
      if (!bookings.any((b) => b.ref == r)) return r;
    }
  }

  // ----------------------------------------------------------------- Comptes

  static String hashPassword(String password, String salt) {
    List<int> d = utf8.encode('$salt:$password');
    for (var i = 0; i < 2000; i++) {
      d = sha256.convert(d).bytes;
    }
    return base64Encode(d);
  }

  static String _mail(String e) => e.trim().toLowerCase();

  /// Renvoie un message d'erreur, ou `null` si la connexion a réussi.
  Future<String?> signIn(String email, String password) async {
    final u = users.where((u) => u.email == _mail(email)).firstOrNull;
    if (u == null || u.hash != hashPassword(password, u.salt)) {
      return 'E-mail ou mot de passe incorrect.';
    }
    _sessionId = u.id;
    if (u.role == Role.admin) draft.roomIds.clear();
    await _commit();
    return null;
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
    Role role = Role.client,
  }) async {
    if (users.any((u) => u.email == _mail(email))) {
      return 'Un compte existe déjà avec cet e-mail. Connectez-vous.';
    }
    // Un seul compte administrateur peut être créé librement : le premier.
    if (role == Role.admin && !needsAdminSetup) return 'Un compte administrateur existe déjà.';
    final u = makeUser(name: name, email: email, phone: phone, password: password, role: role);
    users.add(u);
    _sessionId = u.id;
    await _commit();
    return null;
  }

  User makeUser({required String name, required String email, required String phone, required String password, Role role = Role.client}) {
    final salt = newId();
    return User(id: newId(), name: name.trim(), email: _mail(email), phone: phone.trim(), role: role, salt: salt, hash: hashPassword(password, salt));
  }

  Future<void> signOut() async {
    _sessionId = null;
    draft.roomIds.clear();
    await _commit();
  }

  Future<void> updateMe({required String name, required String phone}) async {
    me!
      ..name = name.trim()
      ..phone = phone.trim();
    await _commit();
  }

  Future<String?> changePassword(String current, String next) async {
    final u = me!;
    if (u.hash != hashPassword(current, u.salt)) return 'Le mot de passe actuel est incorrect.';
    u.salt = newId();
    u.hash = hashPassword(next, u.salt);
    await _commit();
    return null;
  }

  Future<void> toggleFavorite(String roomId) async {
    final f = me?.favorites;
    if (f == null) return;
    f.contains(roomId) ? f.remove(roomId) : f.add(roomId);
    await _commit();
  }

  // ----------------------------------------------------- Maisons et chambres

  House? house(String id) => houses.where((h) => h.id == id).firstOrNull;
  String coverOf(House h) => h.cover.isNotEmpty ? h.cover : roomsOf(h.id).expand((r) => r.photos).firstOrNull ?? '';
  Room? room(String id) => rooms.where((r) => r.id == id).firstOrNull;
  List<Room> roomsOf(String houseId) => rooms.where((r) => r.houseId == houseId).toList();
  List<Review> reviewsOf(String roomId) => reviews.where((r) => r.roomId == roomId).toList()..sort((a, b) => b.date.compareTo(a.date));
  double? rating(String roomId) {
    final l = reviewsOf(roomId);
    return l.isEmpty ? null : l.fold(0, (s, r) => s + r.stars) / l.length;
  }

  bool isFree(String roomId, DateTime a, DateTime b, {String? except}) {
    final r = room(roomId);
    if (r == null || !r.open) return false;
    return !bookings.any((x) => x.id != except && x.blocks && x.roomIds.contains(roomId) && x.overlaps(a, b));
  }

  /// Nuit déjà prise pour cette chambre ?
  bool isNightTaken(String roomId, DateTime d) => !isFree(roomId, d, addDays(d, 1));

  Future<void> saveRoom(Room r) async {
    final i = rooms.indexWhere((x) => x.id == r.id);
    i < 0 ? rooms.add(r) : rooms[i] = r;
    if (!r.open) draft.roomIds.remove(r.id);
    await _commit();
  }

  List<Booking> upcomingFor(String roomId) => bookings.where((b) => b.blocks && b.roomIds.contains(roomId) && b.checkOut.isAfter(today)).toList();

  Future<String?> deleteRoom(String id) async {
    final n = upcomingFor(id).length;
    if (n > 0) {
      return 'Cette chambre a encore ${plural(n, 'réservation')} à venir. Annulez-les, ou fermez la chambre.';
    }
    rooms.removeWhere((r) => r.id == id);
    reviews.removeWhere((r) => r.roomId == id);
    draft.roomIds.remove(id);
    for (final u in users) {
      u.favorites.remove(id);
    }
    await _commit();
    return null;
  }

  Future<void> saveHouse(House h) async {
    final i = houses.indexWhere((x) => x.id == h.id);
    i < 0 ? houses.add(h) : houses[i] = h;
    await _commit();
  }

  Future<String?> deleteHouse(String id) async {
    if (roomsOf(id).isNotEmpty) return 'Supprimez d’abord les chambres de cette maison.';
    houses.removeWhere((h) => h.id == id);
    await _commit();
    return null;
  }

  // ------------------------------------------------------ Séjour en préparation

  void setDates(DateTime a, DateTime b) {
    draft
      ..checkIn = a
      ..checkOut = b;
    notifyListeners();
  }

  void setGuests(int n) {
    draft.guests = n;
    notifyListeners();
  }

  void toggleRoom(String roomId) {
    final l = draft.roomIds;
    if (l.remove(roomId)) return notifyListeners();
    // Une réservation concerne une seule maison.
    final h = room(roomId)!.houseId;
    l.removeWhere((id) => room(id)?.houseId != h);
    l.add(roomId);
    notifyListeners();
  }

  void clearDraftRooms() {
    draft.roomIds.clear();
    notifyListeners();
  }

  int quote(Iterable<String> roomIds, int nights, int guests, Set<Extra> extras) {
    final r = roomIds.fold<int>(0, (s, id) => s + (room(id)?.price ?? 0)) * nights;
    return r + extras.fold<int>(0, (s, e) => s + e.cost(guests, nights));
  }

  // ------------------------------------------------------------ Réservations

  /// Vérifie une demande. Renvoie un message d'erreur, ou `null`.
  String? checkRequest(List<String> ids, DateTime a, DateTime b, int guests) {
    if (ids.isEmpty) return 'Choisissez au moins une chambre.';
    if (!a.isBefore(b)) return 'Le départ doit être après l’arrivée.';
    if (a.isBefore(today)) return 'La date d’arrivée est déjà passée.';
    for (final id in ids) {
      if (!isFree(id, a, b)) {
        return '${room(id)?.name ?? 'Cette chambre'} n’est plus libre ${stay(a, b)}.';
      }
    }
    final cap = ids.fold<int>(0, (s, id) => s + room(id)!.capacity);
    if (guests > cap) {
      return 'Ces chambres accueillent ${plural(cap, 'personne')} au maximum. Ajoutez une chambre.';
    }
    return null;
  }

  Future<(Booking?, String?)> requestBooking({required Set<Extra> extras, required String name, required String phone, String note = ''}) async {
    final d = draft, u = me;
    if (u == null) return (null, 'Connectez-vous pour réserver.');
    if (!d.hasDates) return (null, 'Choisissez vos dates.');
    final err = checkRequest(d.roomIds, d.checkIn!, d.checkOut!, d.guests);
    if (err != null) return (null, err);
    final b = _make(u.id, [...d.roomIds], d.checkIn!, d.checkOut!, d.guests, extras, name, phone, note);
    bookings.add(b);
    _notify('admin', 'Nouvelle demande de ${b.guestName}', '${b.roomNames.join(', ')}, ${stay(b.checkIn, b.checkOut)}.', b.id);
    d.roomIds.clear();
    await _commit();
    return (b, null);
  }

  /// Réservation prise par l'équipe (téléphone, sur place) : approuvée d'office.
  Future<String?> addManualBooking({
    required String roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required String name,
    required String phone,
    required int guests,
  }) async {
    final err = checkRequest([roomId], checkIn, checkOut, guests);
    if (err != null) return err;
    bookings.add(
      _make('', [roomId], checkIn, checkOut, guests, {}, name, phone, '')
        ..status = Status.approved
        ..decidedAt = now(),
    );
    await _commit();
    return null;
  }

  Booking _make(String userId, List<String> ids, DateTime a, DateTime b, int guests, Set<Extra> extras, String name, String phone, String note) =>
      Booking(
        id: newId(),
        ref: _newRef(),
        userId: userId,
        houseId: room(ids.first)!.houseId,
        roomIds: ids,
        roomNames: [for (final id in ids) room(id)!.name],
        checkIn: dayOf(a),
        checkOut: dayOf(b),
        guests: guests,
        extras: extras,
        guestName: name.trim(),
        guestPhone: phone.trim(),
        total: quote(ids, nightsBetween(a, b), guests, extras),
        createdAt: now(),
        note: note.trim(),
      );

  Future<String?> approve(String id) async {
    final b = bookings.firstWhere((b) => b.id == id);
    if (b.status != Status.pending) return 'Cette demande a déjà été traitée.';
    for (final r in b.roomIds) {
      if (!isFree(r, b.checkIn, b.checkOut, except: b.id)) {
        return '${room(r)?.name ?? 'Une chambre'} n’est plus disponible à ces dates.';
      }
    }
    b
      ..status = Status.approved
      ..decidedAt = now();
    _notify(b.userId, 'Séjour approuvé', '${house(b.houseId)?.name ?? 'La maison'} vous attend ${stay(b.checkIn, b.checkOut)}.', b.id);
    await _commit();
    return null;
  }

  Future<String?> refuse(String id, String reason) async {
    final b = bookings.firstWhere((b) => b.id == id);
    if (b.status != Status.pending) return 'Cette demande a déjà été traitée.';
    b
      ..status = Status.refused
      ..reason = reason.trim()
      ..decidedAt = now();
    _notify(b.userId, 'Demande refusée', '${stay(b.checkIn, b.checkOut, cap: true)}${reason.trim().isEmpty ? '.' : ' : ${reason.trim()}'}', b.id);
    await _commit();
    return null;
  }

  Future<String?> cancel(String id, {String reason = ''}) async {
    final b = bookings.firstWhere((b) => b.id == id);
    if (!b.blocks) return 'Cette réservation n’est plus active.';
    if (!isAdmin && !today.isBefore(b.checkIn)) {
      return 'Le séjour a commencé. Appelez la maison pour le modifier.';
    }
    b
      ..status = Status.cancelled
      ..reason = reason.trim()
      ..decidedAt = now();
    if (isAdmin) {
      _notify(b.userId, 'Séjour annulé par la maison', reason.isEmpty ? stay(b.checkIn, b.checkOut, cap: true) : reason, b.id);
    } else {
      _notify('admin', '${b.guestName} a annulé son séjour', '${b.roomNames.join(', ')}, ${stay(b.checkIn, b.checkOut)}.', b.id);
    }
    await _commit();
    return null;
  }

  /// Une demande restée sans réponse le jour de l'arrivée libère la chambre.
  void _expireStale() {
    for (final b in bookings) {
      if (b.status == Status.pending && b.checkIn.isBefore(today)) {
        b
          ..status = Status.refused
          ..reason = 'La demande a expiré sans réponse avant la date d’arrivée.'
          ..decidedAt = now();
        _notify(b.userId, 'Demande expirée', '${stay(b.checkIn, b.checkOut, cap: true)} : la maison n’a pas répondu à temps.', b.id);
      }
    }
  }

  List<Booking> get myBookings => bookings.where((b) => me != null && b.userId == me!.id).toList()..sort((a, b) => b.checkIn.compareTo(a.checkIn));
  List<Booking> get pending => bookings.where((b) => b.status == Status.pending).toList()..sort((a, b) => a.checkIn.compareTo(b.checkIn));

  // --------------------------------------------------------------------- Avis

  bool canReview(Booking b) =>
      b.userId.isNotEmpty && b.userId == me?.id && b.phase(now()) == Phase.terminee && !reviews.any((r) => r.bookingId == b.id);

  Future<void> addReview(Booking b, int stars, String text) async {
    if (!canReview(b)) return;
    for (final id in b.roomIds) {
      if (room(id) == null) continue;
      reviews.add(Review(id: newId(), roomId: id, bookingId: b.id, author: me!.firstName, stars: stars, text: text.trim(), date: now()));
    }
    await _commit();
  }

  // ----------------------------------------------------------- Notifications

  void _notify(String to, String title, String body, String bookingId) {
    if (to.isEmpty) return;
    notices.insert(0, Notice(id: newId(), to: to, title: title, body: body, date: now(), bookingId: bookingId));
  }

  List<Notice> get myNotices {
    final k = isAdmin ? 'admin' : me?.id;
    return notices.where((n) => n.to == k).toList();
  }

  int get unread => myNotices.where((n) => !n.read).length;

  Future<void> markNoticesRead() async {
    for (final n in myNotices) {
      n.read = true;
    }
    await _commit();
  }

  // ------------------------------------------------------- Chiffres de l'admin

  List<Room> occupiedOn(DateTime d) =>
      rooms.where((r) => bookings.any((b) => b.status == Status.approved && b.roomIds.contains(r.id) && b.overlaps(d, addDays(d, 1)))).toList();

  /// Chiffre d'affaires approuvé, par mois d'arrivée, sur les [n] derniers mois.
  List<(DateTime, int)> revenueByMonth(int n) => [
    for (var i = n - 1; i >= 0; i--)
      () {
        final m = DateTime(today.year, today.month - i);
        final sum = bookings
            .where((b) => b.status == Status.approved && b.checkIn.year == m.year && b.checkIn.month == m.month)
            .fold<int>(0, (s, b) => s + b.total);
        return (m, sum);
      }(),
  ];
}

/// Accès au [Store] depuis n'importe quel widget.
class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

extension StoreX on BuildContext {
  /// Écoute les changements (dans `build`).
  Store get store => StoreScope.of(this);

  /// Lecture seule (dans les actions).
  Store get read => getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
