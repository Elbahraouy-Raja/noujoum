import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import '../client/bookings.dart' show InfoLine;
import '../client/checkout.dart' show TopBar;
import '../client/room_card.dart' show callPhone;
import '../../widgets/icons.dart';

Future<void> openAdminBooking(BuildContext context, String id) => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminBooking(id)));

Future<bool> approveFlow(BuildContext context, Booking b) async {
  final e = await context.read.approve(b.id);
  if (!context.mounted) return e == null;
  if (e != null) {
    toast(context, e, error: true);
    return false;
  }
  HapticFeedback.mediumImpact();
  toast(context, 'Séjour de ${b.guestName} approuvé.');
  return true;
}

/// Demande un motif puis refuse (ou annule, si le séjour était approuvé).
Future<bool> refuseFlow(BuildContext context, Booking b) async {
  final s = context.read;
  final wasPending = b.status == Status.pending;
  const reasons = ['La chambre est en travaux à ces dates.', 'La maison est complète.', 'Le nombre de voyageurs est trop élevé pour ces chambres.'];
  final text = TextEditingController();
  final reason = await showSheet<String>(
    context,
    title: wasPending ? 'Refuser cette demande ?' : 'Annuler ce séjour ?',
    subtitle: '${b.guestName} recevra votre message.',
    builder: (c) => StatefulBuilder(
      builder: (c, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Pressable(
                selected: text.text == r,
                scale: .98,
                onTap: () => set(() => text.text = r),
                child: AnimatedContainer(
                  duration: M.fast,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.blanc,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: text.text == r ? C.accent : C.ligne, width: 2),
                  ),
                  child: Text(r, style: T.body),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Field(controller: text, label: 'Votre message', lines: 2, caps: TextCapitalization.sentences),
          Btn(
            wasPending ? 'Refuser la demande' : 'Annuler le séjour',
            tone: Tone.danger,
            onTap: () {
              if (text.text.trim().isEmpty) return toast(c, 'Expliquez la raison en quelques mots.', error: true);
              Navigator.pop(c, text.text.trim());
            },
          ),
        ],
      ),
    ),
  );
  if (reason == null) return false;
  final e = wasPending ? await s.refuse(b.id, reason) : await s.cancel(b.id, reason: reason);
  if (context.mounted) {
    toast(context, e ?? (wasPending ? 'Demande refusée. Les dates sont libérées.' : 'Séjour annulé. Les dates sont libérées.'), error: e != null);
  }
  return e == null;
}

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});
  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  int _f = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final lists = [
      s.pending,
      s.bookings.where((b) => b.status == Status.approved && b.checkOut.isAfter(s.today)).toList()..sort((a, b) => a.checkIn.compareTo(b.checkIn)),
      s.bookings.where((b) => !b.blocks || (b.status == Status.approved && !b.checkOut.isAfter(s.today))).toList()
        ..sort((a, b) => b.checkIn.compareTo(a.checkIn)),
    ];
    final l = lists[_f];
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 14),
                    child: Text('Réservations', style: T.h1),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final (i, t) in const ['À traiter', 'Approuvées', 'Historique'].indexed) ...[
                          ChipBtn(t, on: _f == i, count: i < 2 ? lists[i].length : null, onTap: () => setState(() => _f = i)),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_f == 0 && l.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Text('Glissez vers la droite pour approuver, vers la gauche pour refuser.', style: T.small.copyWith(fontSize: 15)),
                    ),
                ],
              ),
            ),
            if (l.isEmpty)
              SliverToBoxAdapter(
                child: Empty(
                  title: ['Tout est traité', 'Aucun séjour à venir', 'Pas encore d’historique'][_f],
                  body: [
                    'Les nouvelles demandes arrivent ici.',
                    'Les demandes que vous approuvez apparaissent ici.',
                    'Les séjours passés, refusés ou annulés sont rangés ici.',
                  ][_f],
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList.builder(
                itemCount: l.length,
                itemBuilder: (_, i) => Padding(
                  key: ValueKey('$_f${l[i].id}'),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Rise(order: i, child: _f == 0 ? _SwipeRequest(l[i]) : _DoneCard(l[i])),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoneCard extends StatelessWidget {
  const _DoneCard(this.b);
  final Booking b;
  @override
  Widget build(BuildContext context) => Pressable(
    scale: .98,
    onTap: () => openAdminBooking(context, b.id),
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: cardBox(),
      child: Row(
        children: [
          RoomThumb(context.store.room(b.roomIds.first)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.guestName, style: T.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text('${b.roomNames.join(', ')}, ${stay(b.checkIn, b.checkOut)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.small),
                const SizedBox(height: 7),
                Row(
                  children: [
                    PhaseTag(b.phase(context.read.now())),
                    const Spacer(),
                    Text(money(b.total), style: T.label),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    ),
  );
}

/// Demande à traiter : on la fait glisser, le fond montre la décision.
class _SwipeRequest extends StatefulWidget {
  const _SwipeRequest(this.b);
  final Booking b;
  @override
  State<_SwipeRequest> createState() => _SwipeRequestState();
}

class _SwipeRequestState extends State<_SwipeRequest> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this, value: 0);
  bool _armed = false, _busy = false;
  static const _limit = 112.0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _back() => _c.animateTo(0, duration: M.mid, curve: Curves.easeOutBack);

  Future<void> _decide(bool yes) async {
    if (_busy) return;
    _busy = true;
    final w = MediaQuery.sizeOf(context).width;
    if (yes) {
      await _c.animateTo(w, duration: const Duration(milliseconds: 260), curve: Curves.easeIn);
      if (!mounted) return;
      if (!await approveFlow(context, widget.b) && mounted) _back();
    } else {
      _back();
      await refuseFlow(context, widget.b);
    }
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.b, s = context.store;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final x = _c.value, yes = x >= 0;
        final k = (x.abs() / _limit).clamp(0.0, 1.0);
        return Stack(
          children: [
            if (x != 0)
              Positioned.fill(
                child: Container(
                  alignment: yes ? Alignment.centerLeft : Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(color: yes ? C.accent : C.rouge, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.rotate(
                        angle: k * 3.14 * (yes ? 1 : -1),
                        child: Transform.scale(
                          scale: .5 + .5 * k,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Dot(size: 54, color: C.blanc),
                              Transform.rotate(
                                angle: -k * 3.14 * (yes ? 1 : -1),
                                child: Icon(yes ? Ico.checkmark : Ico.close, color: yes ? C.accent : C.rouge, size: 30),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(yes ? 'Approuver' : 'Refuser', style: T.label.copyWith(color: C.blanc)),
                    ],
                  ),
                ),
              ),
            Transform.translate(offset: Offset(x, 0), child: child),
          ],
        );
      },
      child: GestureDetector(
        onHorizontalDragUpdate: (d) {
          if (_busy) return;
          _c.value += d.delta.dx;
          final a = _c.value.abs() >= _limit;
          if (a != _armed) {
            _armed = a;
            HapticFeedback.selectionClick();
          }
        },
        onHorizontalDragEnd: (_) {
          if (_busy) return;
          _c.value.abs() >= _limit ? _decide(_c.value > 0) : _back();
          _armed = false;
        },
        onHorizontalDragCancel: _back,
        child: Container(
          decoration: cardBox(),
          child: Column(
            children: [
              Pressable(
                scale: .985,
                onTap: () => openAdminBooking(context, b.id),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Row(
                    children: [
                      RoomThumb(s.room(b.roomIds.first), w: 78, h: 100),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.guestName, style: T.h3.copyWith(fontSize: 19)),
                            const SizedBox(height: 3),
                            Text('${b.roomNames.join(', ')}, ${s.house(b.houseId)?.name}', style: T.small.copyWith(fontSize: 15)),
                            const SizedBox(height: 6),
                            Text('${stay(b.checkIn, b.checkOut, cap: true)}, ${plural(b.nights, 'nuit')}', style: T.strong),
                            Text('${plural(b.guests, 'personne')}, ${money(b.total)}', style: T.body.copyWith(color: C.gris)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (b.note.isNotEmpty)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: C.nappe, borderRadius: BorderRadius.circular(14)),
                  child: Text('« ${b.note} »', style: T.body.copyWith(fontSize: 15)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Btn('Refuser', dense: true, tone: Tone.danger, onTap: () => _decide(false)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Btn('Approuver', dense: true, tone: Tone.success, onTap: () => _decide(true)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminBooking extends StatelessWidget {
  const AdminBooking(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final b = s.bookings.where((b) => b.id == id).firstOrNull;
    if (b == null) return const Scaffold(body: SafeArea(child: TopBar('Réservation introuvable')));
    final phase = b.phase(s.now());
    return AnnotatedRegion(
      value: overlayOnLight,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              TopBar('Réservation ${b.ref}'),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 30 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    Align(alignment: Alignment.centerLeft, child: PhaseTag(phase)),
                    const SizedBox(height: 12),
                    Text(b.guestName, style: T.h1.copyWith(fontSize: 30)),
                    const SizedBox(height: 4),
                    Text(b.userId.isEmpty ? '${b.guestPhone}, réservation prise par la maison' : b.guestPhone, style: T.body.copyWith(color: C.gris)),
                    const SizedBox(height: 20),
                    Wrap(spacing: 10, runSpacing: 10, children: [for (final r in b.roomIds) RoomThumb(s.room(r), w: 92, h: 118)]),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: cardBox(),
                      child: Column(
                        children: [
                          InfoLine(b.roomIds.length > 1 ? 'Chambres' : 'Chambre', b.roomNames.join(', ')),
                          InfoLine('Maison', s.house(b.houseId)?.name ?? ''),
                          InfoLine('Arrivée', cap(dayLong(b.checkIn))),
                          InfoLine('Départ', cap(dayLong(b.checkOut))),
                          InfoLine('Durée', plural(b.nights, 'nuit')),
                          InfoLine('Voyageurs', '${b.guests}'),
                          if (b.extras.isNotEmpty) InfoLine('Services', b.extras.map((e) => e.label).join('\n')),
                          if (b.note.isNotEmpty) InfoLine('Message', b.note),
                          if (b.reason.isNotEmpty) InfoLine('Motif', b.reason),
                          InfoLine('Demande reçue', cap(ago(b.createdAt, s.now()))),
                          InfoLine('Total à encaisser', money(b.total), strong: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (b.status == Status.pending) ...[
                      Btn('Approuver le séjour', tone: Tone.success, onTap: () => approveFlow(context, b)),
                      const SizedBox(height: 10),
                    ],
                    if (b.guestPhone.isNotEmpty)
                      Btn(
                        'Appeler ${b.guestName.split(' ').first}',
                        tone: Tone.light,
                        icon: Ico.callOutline,
                        onTap: () => callPhone(context, b.guestPhone),
                      ),
                    if (b.blocks && phase != Phase.terminee) ...[
                      const SizedBox(height: 10),
                      Btn(
                        b.status == Status.pending ? 'Refuser la demande' : 'Annuler ce séjour',
                        tone: Tone.danger,
                        onTap: () => refuseFlow(context, b),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
