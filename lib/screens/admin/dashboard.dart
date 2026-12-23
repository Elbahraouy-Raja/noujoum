import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../config.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import '../notices.dart';
import 'requests.dart';
import '../../widgets/icons.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onRequests, required this.onPlanning});
  final VoidCallback onRequests, onPlanning;

  @override
  Widget build(BuildContext context) {
    final s = context.store, today = s.today;
    final lit = s.occupiedOn(today).map((r) => r.id).toSet();
    final active = s.bookings.where((b) => b.status == Status.approved);
    final inn = active.where((b) => b.checkIn == today).toList();
    final out = active.where((b) => b.checkOut == today).toList();
    final months = s.revenueByMonth(6);
    final open = s.rooms.where((r) => r.open).length;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(greetingOf(s.now()), style: T.h1),
                          const SizedBox(height: 2),
                          Text(cap(dayLong(today)), style: T.body.copyWith(color: C.gris)),
                        ],
                      ),
                    ),
                    RoundBtn(
                      Ico.notificationsOutline,
                      label: 'Notifications',
                      badge: s.unread,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen())),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Pressable(
                  scale: .98,
                  onTap: onRequests,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
                    decoration: BoxDecoration(
                      color: s.pending.isEmpty ? C.nappe : null,
                      gradient: s.pending.isEmpty
                          ? null
                          : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.accent, C.accentFonce]),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        CountDot(s.pending.length, size: 44, color: C.blanc, fg: C.accent),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.pending.isEmpty ? 'Aucune demande en attente' : 'À approuver',
                                style: T.h3.copyWith(color: s.pending.isEmpty ? C.encre : C.blanc),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.pending.isEmpty ? 'Vous êtes à jour.' : 'La plus proche arrive ${_when(s.pending.first.checkIn, today)}',
                                style: T.small.copyWith(color: s.pending.isEmpty ? C.gris : C.blanc),
                              ),
                            ],
                          ),
                        ),
                        Icon(Ico.chevronForward, color: s.pending.isEmpty ? C.gris : C.blanc),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text('Ce soir', style: T.h2),
                const SizedBox(height: 4),
                Text('${plural(lit.length, 'chambre occupée', 'chambres occupées')} sur $open.', style: T.body.copyWith(color: C.gris)),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: open == 0 ? 0 : (lit.length / open).clamp(0, 1)),
                    duration: M.slow,
                    curve: M.out,
                    builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 8, color: C.accent, backgroundColor: C.accentPale),
                  ),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  child: Row(
                    children: [for (final r in s.rooms) _RoomTile(r, busy: lit.contains(r.id), onTap: () => _roomSheet(context, r))],
                  ),
                ),
                const SizedBox(height: 28),
                const Text('Aujourd’hui', style: T.h2),
                const SizedBox(height: 12),
                if (inn.isEmpty && out.isEmpty) Text('Ni arrivée ni départ.', style: T.body.copyWith(color: C.gris)),
                for (final b in inn) _Move(b, arriving: true),
                for (final b in out) _Move(b, arriving: false),
                const SizedBox(height: 26),
                const Text('Revenus approuvés', style: T.h2),
                const SizedBox(height: 4),
                Text('Par mois d’arrivée, en milliers de ${Config.currency}.', style: T.body.copyWith(color: C.gris)),
                const SizedBox(height: 14),
                _Revenue(months),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _when(DateTime d, DateTime today) {
    final n = nightsBetween(today, d);
    return n == 0
        ? 'aujourd’hui.'
        : n == 1
        ? 'demain.'
        : 'dans $n jours.';
  }

  void _roomSheet(BuildContext context, Room r) {
    final s = context.read;
    final l = s.upcomingFor(r.id)..sort((a, b) => a.checkIn.compareTo(b.checkIn));
    showSheet(
      context,
      title: r.name,
      subtitle: '${s.house(r.houseId)?.name}, ${r.type.label.toLowerCase()}',
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!r.open) Text('Chambre fermée à la réservation.', style: T.body.copyWith(color: C.gris)),
          if (l.isEmpty) Text('Aucun séjour prévu.', style: T.body.copyWith(color: C.gris)),
          for (final b in l.take(5))
            BookingLine(
              b,
              onTap: () {
                Navigator.pop(c);
                openAdminBooking(context, b.id);
              },
            ),
        ],
      ),
    );
  }
}

/// Une chambre et son état ce soir.
class _RoomTile extends StatelessWidget {
  const _RoomTile(this.room, {required this.busy, required this.onTap});
  final Room room;
  final bool busy;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final state = !room.open
        ? 'Fermée'
        : busy
        ? 'Occupée'
        : 'Libre';
    return Pressable(
      label: '${room.name}, $state ce soir',
      onTap: onTap,
      child: Container(
        width: 116,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RoomThumb(room, w: 116, h: 92),
            const SizedBox(height: 7),
            Text(room.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label.copyWith(fontSize: 13.5)),
            const SizedBox(height: 2),
            Row(
              children: [
                Dot(size: 8, color: busy ? C.accent : C.ligne),
                const SizedBox(width: 6),
                Text(state, style: T.small.copyWith(fontSize: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Move extends StatelessWidget {
  const _Move(this.b, {required this.arriving});
  final Booking b;
  final bool arriving;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Pressable(
      scale: .98,
      onTap: () => openAdminBooking(context, b.id),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: cardBox(),
        child: Row(
          children: [
            RoomThumb(context.store.room(b.roomIds.first), w: 54, h: 54),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.guestName, style: T.strong, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${b.roomNames.join(', ')}, ${plural(b.guests, 'personne')}', style: T.small),
                ],
              ),
            ),
            Icon(arriving ? Ico.logInOutline : Ico.logOutOutline, color: arriving ? C.accent : C.gris, size: 20),
            const SizedBox(width: 6),
            Text(arriving ? 'Arrivée' : 'Départ', style: T.label.copyWith(color: arriving ? C.accent : C.gris)),
            const SizedBox(width: 8),
          ],
        ),
      ),
    ),
  );
}

class _Revenue extends StatelessWidget {
  const _Revenue(this.months);
  final List<(DateTime, int)> months;
  @override
  Widget build(BuildContext context) {
    final top = months.fold<int>(1, (m, e) => math.max(m, e.$2));
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
      decoration: cardBox(),
      child: SizedBox(
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, (m, v)) in months.indexed)
              Expanded(
                child: Semantics(
                  label: '${monthName(m)} : ${money(v)}',
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          (v / 1000).toStringAsFixed(1).replaceAll('.', ','),
                          textScaler: TextScaler.noScaling,
                          style: T.label.copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: v / top),
                          duration: Duration(milliseconds: 600 + i * 90),
                          curve: Curves.easeOutCubic,
                          builder: (_, h, _) => SizedBox(
                            height: 6 + 116 * h,
                            width: 40,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: i == months.length - 1 ? C.accent : C.accentDoux,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(monthShort(m), textScaler: TextScaler.noScaling, maxLines: 1, style: T.small.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Séjour résumé sur une ligne.
class BookingLine extends StatelessWidget {
  const BookingLine(this.b, {super.key, required this.onTap});
  final Booking b;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
    scale: .98,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Dot(color: phaseColor(b.phase(context.read.now()))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.guestName, style: T.strong),
                Text(stay(b.checkIn, b.checkOut, cap: true), style: T.small),
              ],
            ),
          ),
          const Icon(Ico.chevronForward, color: C.gris),
        ],
      ),
    ),
  );
}
