import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/calendar.dart';
import '../../widgets/photo.dart';
import '../../widgets/ui.dart';
import '../notices.dart';
import 'room_card.dart';
import 'room_detail.dart';
import '../../widgets/icons.dart';

IconData typeIcon(RoomType? t) => switch (t) {
  null => Ico.gridOutline,
  RoomType.single => Ico.personOutline,
  RoomType.double => Ico.bedOutline,
  RoomType.twin => Ico.peopleOutline,
  RoomType.family => Ico.happyOutline,
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  String? _house;
  RoomType? _type;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _pick(Store s) => pickStay(
    context,
    today: s.today,
    checkIn: s.draft.checkIn,
    checkOut: s.draft.checkOut,
    guests: s.draft.guests,
    onDone: (a, b, g) {
      s.setDates(a, b);
      s.setGuests(g);
    },
  );

  @override
  Widget build(BuildContext context) {
    final s = context.store, d = s.draft;
    if (s.house(_house ?? '') == null) _house = null;
    bool free(Room r) => !d.hasDates || s.isFree(r.id, d.checkIn!, d.checkOut!);
    final open = [for (final h in s.houses) ...s.roomsOf(h.id).where((r) => r.open)];
    final types = RoomType.values.where((t) => open.any((r) => r.type == t)).toList();
    if (!types.contains(_type)) _type = null;
    final match = open.where((r) => (_house == null || r.houseId == _house) && (_type == null || r.type == _type)).toList();
    final rooms = [...match.where(free), ...match.where((r) => !free(r))];
    final nFree = match.where(free).length;

    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.me == null ? '${greetingOf(s.now())} et bienvenue' : '${greetingOf(s.now())}, ${s.me!.firstName}',
                                style: T.small.copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              const Text('Où dormirez-vous ?', style: T.h1),
                            ],
                          ),
                        ),
                        if (s.me != null) ...[
                          const SizedBox(width: 10),
                          RoundBtn(
                            Ico.notificationsOutline,
                            label: 'Notifications',
                            badge: s.unread,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen())),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    _SearchPill(draft: d, onTap: () => _pick(s)),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
                child: Row(
                  children: [
                    for (final t in [null, ...types]) _TypeTab(t, on: _type == t, onTap: () => _filter(() => _type = t)),
                  ],
                ),
              ),
            ),
            if (s.houses.length > 1)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: Text('Nos maisons', style: T.h2),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          for (final h in s.houses)
                            Padding(
                              padding: const EdgeInsets.only(right: 14),
                              child: _HouseTile(h, on: _house == h.id, onTap: () => _filter(() => _house = _house == h.id ? null : h.id)),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.hasDates
                          ? (nFree == 0 ? 'Tout est complet' : plural(nFree, 'chambre libre', 'chambres libres'))
                          : _house == null
                          ? 'Toutes les chambres'
                          : 'Chambres, ${s.house(_house!)!.name}',
                      style: T.h2,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      d.hasDates
                          ? '${stay(d.checkIn!, d.checkOut!, cap: true)}, ${plural(d.guests, 'voyageur')}'
                          : 'Ajoutez vos dates pour voir celles qui sont libres.',
                      style: T.small.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
            ),
            if (rooms.isEmpty)
              const SliverToBoxAdapter(
                child: Empty(title: 'Aucune chambre ici', body: 'Changez de type ou de maison pour en voir d’autres.'),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                sliver: SliverList.builder(
                  itemCount: rooms.length,
                  itemBuilder: (_, i) => Padding(
                    key: ValueKey(rooms[i].id),
                    padding: const EdgeInsets.only(bottom: 22),
                    child: ListingCard(rooms[i], free: free(rooms[i])),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _filter(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: M.mid, curve: M.out);
  }
}

/// Recherche : dates et voyageurs.
class _SearchPill extends StatelessWidget {
  const _SearchPill({required this.draft, required this.onTap});
  final Draft draft;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final d = draft;
    return Pressable(
      onTap: onTap,
      scale: .98,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 9, 9, 9),
        decoration: BoxDecoration(
          color: C.blanc,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: C.ligne),
          boxShadow: const [BoxShadow(color: Color(0x1F341027), blurRadius: 22, offset: Offset(0, 8))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.hasDates ? stay(d.checkIn!, d.checkOut!, cap: true) : 'Quand venez-vous ?',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.strong,
                  ),
                  Text(
                    '${d.hasDates ? plural(d.nights, 'nuit') : 'Ajouter des dates'}, ${plural(d.guests, 'voyageur')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.small.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle),
              child: const Icon(Ico.search, size: 22, color: C.blanc),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab(this.type, {required this.on, required this.onTap});
  final RoomType? type;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
    selected: on,
    onTap: onTap,
    scale: .94,
    child: AnimatedContainer(
      duration: M.fast,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.fromLTRB(14, 11, 17, 11),
      decoration: BoxDecoration(color: on ? C.accent : C.nappe, borderRadius: BorderRadius.circular(30)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(typeIcon(type), size: 18, color: on ? C.blanc : C.accent),
          const SizedBox(width: 7),
          Text(type?.label ?? 'Toutes', style: T.label.copyWith(color: on ? C.blanc : C.encre)),
        ],
      ),
    ),
  );
}

class _HouseTile extends StatelessWidget {
  const _HouseTile(this.house, {required this.on, required this.onTap});
  final House house;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
    selected: on,
    onTap: onTap,
    child: AnimatedContainer(
      duration: M.fast,
      width: 190,
      height: 186,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: on ? C.laiton : Colors.transparent, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Photo(context.store.coverOf(house)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00341027), Color(0xD9200A18)]),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      house.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.h2.copyWith(color: C.blanc, fontSize: 20),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      house.city,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.small.copyWith(color: C.blanc),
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

/// Une chambre dans la liste : photos à faire défiler, prix et note.
class ListingCard extends StatefulWidget {
  const ListingCard(this.room, {super.key, required this.free});
  final Room room;
  final bool free;
  @override
  State<ListingCard> createState() => _ListingCardState();
}

class _ListingCardState extends State<ListingCard> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    final r = widget.room, s = context.store, d = s.draft;
    final h = s.house(r.houseId), rate = s.rating(r.id);
    final chosen = d.roomIds.contains(r.id);
    final badge = chosen
        ? 'Choisie'
        : widget.free
        ? null
        : 'Complet à ces dates';
    final total = d.hasDates && widget.free;
    void open() => openRoom(context, r, 'home-${r.id}', photo: _i);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.08,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Semantics(
                  button: true,
                  label: '${r.name}, ${r.type.label}, ${money(r.price)} la nuit${widget.free ? '' : ', complet à ces dates'}',
                  child: PhotoHero(
                    tag: 'home-${r.id}',
                    path: r.photos.elementAtOrNull(_i) ?? '',
                    radius: 24,
                    child: AnimatedOpacity(
                      opacity: widget.free ? 1 : .5,
                      duration: M.mid,
                      child: PhotoPager(r.photos, onChanged: (i) => setState(() => _i = i)),
                    ),
                  ),
                ),
                Positioned(right: 4, top: 4, child: FavButton(r.id, onPhoto: true)),
                if (badge != null)
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(color: chosen ? C.accent : C.blanc, borderRadius: BorderRadius.circular(20)),
                      child: Text(badge, style: T.label.copyWith(fontSize: 13, color: chosen ? C.blanc : C.encre)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
              ),
              if (rate != null) Rating(rate),
            ],
          ),
          const SizedBox(height: 3),
          Text('${h?.name}, ${h?.city}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small.copyWith(fontSize: 15)),
          Text(
            '${r.type.label}, ${plural(r.capacity, 'personne')}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T.small.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: money(total ? r.price * d.nights : r.price), style: T.price),
                      TextSpan(text: total ? ' pour ${plural(d.nights, 'nuit')}' : ' la nuit', style: T.small),
                    ],
                  ),
                ),
              ),
              for (final a in Amenity.values.where(r.amenities.contains).take(3))
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(color: C.accentPale, shape: BoxShape.circle),
                    child: Icon(amenityIcon(a), size: 16, color: C.accent, semanticLabel: a.label),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
