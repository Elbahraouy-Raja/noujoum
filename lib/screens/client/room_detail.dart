import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/calendar.dart';
import '../../widgets/photo.dart';
import '../../widgets/ui.dart';
import 'checkout.dart';
import 'room_card.dart';
import '../../widgets/icons.dart';

Future<void> openRoom(BuildContext context, Room r, String tag, {int photo = 0}) => Navigator.push(
  context,
  PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) => RoomDetail(roomId: r.id, tag: tag, photo: photo),
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: const Interval(.0, .55)),
      child: child,
    ),
  ),
);

IconData amenityIcon(Amenity a) => switch (a) {
  Amenity.wifi => Ico.wifi,
  Amenity.clim => Ico.snowOutline,
  Amenity.bain => Ico.waterOutline,
  Amenity.balcon => Ico.sunnyOutline,
  Amenity.vue => Ico.imageOutline,
  Amenity.bureau => Ico.laptopOutline,
  Amenity.the => Ico.leafOutline,
  Amenity.coffre => Ico.lockClosedOutline,
  Amenity.chauffage => Ico.flameOutline,
  Amenity.tv => Ico.tvOutline,
};

class RoomDetail extends StatefulWidget {
  const RoomDetail({super.key, required this.roomId, required this.tag, this.photo = 0});
  final String roomId, tag;
  final int photo;
  @override
  State<RoomDetail> createState() => _RoomDetailState();
}

class _RoomDetailState extends State<RoomDetail> {
  final _scroll = ScrollController();
  final _calKey = GlobalKey();
  late int _photo = widget.photo;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toDates() => Scrollable.ensureVisible(_calKey.currentContext!, duration: M.slow, curve: M.out, alignment: .16);

  @override
  Widget build(BuildContext context) {
    final s = context.store, r = s.room(widget.roomId);
    if (r == null) {
      return const Scaffold(
        body: Center(
          child: Empty(title: 'Chambre retirée', body: 'Cette chambre n’est plus proposée.'),
        ),
      );
    }
    final d = s.draft, house = s.house(r.houseId);
    final h = MediaQuery.sizeOf(context).height;
    final artH = (h * .42).clamp(280.0, 420.0);
    final reviews = s.reviewsOf(r.id);
    final rate = s.rating(r.id);
    final free = d.hasDates && s.isFree(r.id, d.checkIn!, d.checkOut!);

    return AnnotatedRegion(
      value: overlayOnDark,
      child: Scaffold(
        body: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: artH,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PhotoHero(
                          tag: widget.tag,
                          path: r.photos.elementAtOrNull(_photo) ?? '',
                          radius: 0,
                          open: true,
                          child: GestureDetector(
                            onTap: r.photos.isEmpty ? null : () => Navigator.push(context, SoftRoute(GalleryScreen(r.photos, initial: _photo))),
                            child: PhotoPager(r.photos, initial: widget.photo, dots: false, onChanged: (i) => setState(() => _photo = i)),
                          ),
                        ),
                        if (r.photos.length > 1)
                          Positioned(
                            right: 16,
                            bottom: 40,
                            child: IgnorePointer(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(color: const Color(0xB3000000), borderRadius: BorderRadius.circular(8)),
                                child: Text('${_photo + 1} / ${r.photos.length}', style: T.label.copyWith(color: C.blanc, fontSize: 13)),
                              ),
                            ),
                          ),
                        const Positioned(
                          left: 0,
                          right: 0,
                          bottom: -1,
                          height: 25,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: C.fond,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.name, style: T.h1),
                        const SizedBox(height: 6),
                        Text('${house?.name}, ${house?.city}', style: T.body.copyWith(color: C.gris)),
                        if (rate != null) ...[const SizedBox(height: 8), Rating(rate, count: reviews.length)],
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            _fact(Ico.bedOutline, r.type.label, r.type.beds),
                            _fact(Ico.peopleOutline, plural(r.capacity, 'personne'), 'maximum'),
                            _fact(Ico.resizeOutline, '${r.surface} m²', 'de surface'),
                          ],
                        ),
                        const Divider(height: 48, color: C.ligne),
                        Text(r.description, style: T.body.copyWith(height: 1.55)),
                        const Divider(height: 48, color: C.ligne),
                        const Text('Dans la chambre', style: T.h2),
                        const SizedBox(height: 14),
                        for (final a in Amenity.values.where(r.amenities.contains))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(
                              children: [
                                Icon(amenityIcon(a), size: 24, color: C.encre),
                                const SizedBox(width: 16),
                                Expanded(child: Text(a.label, style: T.body)),
                              ],
                            ),
                          ),
                        const Divider(height: 40, color: C.ligne),
                        SizedBox(height: 0, key: _calKey),
                        const Text('Disponibilités', style: T.h2),
                        const SizedBox(height: 4),
                        Text('Les dates barrées sont déjà prises.', style: T.body.copyWith(color: C.gris)),
                        const SizedBox(height: 14),
                        StayCalendar(
                          today: s.today,
                          checkIn: free ? d.checkIn : null,
                          checkOut: free ? d.checkOut : null,
                          isTaken: (n) => s.isNightTaken(r.id, n),
                          onChanged: (a, b) {
                            if (a != null && b != null) s.setDates(a, b);
                          },
                        ),
                        if (reviews.isNotEmpty) ...[
                          const Divider(height: 48, color: C.ligne),
                          const Text('Avis des voyageurs', style: T.h2),
                          const SizedBox(height: 6),
                          for (final v in reviews.take(6))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(v.author, style: T.strong),
                                      const SizedBox(width: 8),
                                      Rating(v.stars.toDouble()),
                                      const Spacer(),
                                      Text(ago(v.date, s.now()), style: T.small),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(v.text, style: T.body),
                                ],
                              ),
                            ),
                        ],
                        if (house != null) ...[
                          const Divider(height: 48, color: C.ligne),
                          const Text('La maison', style: T.h2),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(height: 200, width: double.infinity, child: Photo(s.coverOf(house))),
                          ),
                          const SizedBox(height: 14),
                          Text(house.name, style: T.h3),
                          const SizedBox(height: 4),
                          Text(house.address, style: T.body.copyWith(color: C.gris)),
                          const SizedBox(height: 10),
                          Text(house.story, style: T.body),
                          const SizedBox(height: 16),
                          Btn(
                            'Appeler la maison',
                            tone: Tone.light,
                            icon: Ico.callOutline,
                            dense: true,
                            onTap: () => callPhone(context, house.phone),
                          ),
                        ],
                        SizedBox(height: 120 + MediaQuery.paddingOf(context).bottom),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _scroll,
                builder: (_, child) {
                  final v = _scroll.hasClients ? ((_scroll.offset - artH + 130) / 50).clamp(0.0, 1.0) : 0.0;
                  return IgnorePointer(
                    child: Opacity(opacity: v, child: child),
                  );
                },
                child: Container(
                  height: MediaQuery.paddingOf(context).top + 64,
                  padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, left: 76, right: 76),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: C.blanc,
                    border: Border(bottom: BorderSide(color: C.ligne)),
                  ),
                  child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  RoundBtn(Ico.arrowBack, label: 'Retour', onTap: () => Navigator.pop(context)),
                  const Spacer(),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: C.blanc,
                      shape: BoxShape.circle,
                      border: Border.all(color: C.ligne),
                    ),
                    child: FittedBox(child: FavButton(r.id)),
                  ),
                ],
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _bar(context, s, r, free)),
          ],
        ),
      ),
    );
  }

  Widget _fact(IconData i, String a, String b) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(i, color: C.encre, size: 24),
        const SizedBox(height: 8),
        Text(a, style: T.strong),
        Text(b, style: T.small),
      ],
    ),
  );

  Widget _bar(BuildContext context, Store s, Room r, bool free) {
    final d = s.draft;
    final chosen = d.roomIds.contains(r.id);
    final (title, sub) = !r.open
        ? ('Chambre fermée', 'Elle rouvrira bientôt')
        : !d.hasDates
        ? (money(r.price), 'la nuit')
        : !free
        ? ('Complet', stay(d.checkIn!, d.checkOut!))
        : (money(r.price * d.nights), plural(d.nights, 'nuit'));
    void add() {
      s.toggleRoom(r.id);
      if (s.draft.roomIds.contains(r.id)) toast(context, '${r.name} rejoint votre sélection.');
    }

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 16, 14 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: C.blanc,
        border: Border(top: BorderSide(color: C.ligne)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: M.fast,
                  child: FittedBox(
                    key: ValueKey(title),
                    fit: BoxFit.scaleDown,
                    child: Text(title, style: T.h2),
                  ),
                ),
                Text(sub, style: T.small, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (r.open && d.hasDates && free) ...[
            RoundBtn(
              chosen ? Ico.checkmark : Ico.add,
              label: chosen ? 'Retirer de ma sélection' : 'Ajouter à ma sélection',
              bg: chosen ? C.accent : C.blanc,
              fg: chosen ? C.blanc : C.encre,
              onTap: add,
            ),
            const SizedBox(width: 10),
          ],
          Btn(
            !d.hasDates || !free ? 'Choisir les dates' : 'Réserver',
            expand: false,
            onTap: !r.open
                ? null
                : !d.hasDates || !free
                ? _toDates
                : () {
                    if (!chosen) s.toggleRoom(r.id);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()));
                  },
          ),
        ],
      ),
    );
  }
}

/// Photos en plein écran, avec zoom.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen(this.photos, {super.key, this.initial = 0});
  final List<String> photos;
  final int initial;
  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  late final _c = PageController(initialPage: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: overlayOnDark,
    child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _c,
            itemCount: widget.photos.length,
            itemBuilder: (_, i) => InteractiveViewer(maxScale: 4, child: Photo(widget.photos[i], fit: BoxFit.contain)),
          ),
          Positioned(
            left: 16,
            top: MediaQuery.paddingOf(context).top + 8,
            child: RoundBtn(Ico.close, label: 'Fermer', onTap: () => Navigator.pop(context)),
          ),
        ],
      ),
    ),
  );
}
