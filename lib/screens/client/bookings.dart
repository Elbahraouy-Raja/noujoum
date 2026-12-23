import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/ui.dart';
import '../auth.dart';
import 'checkout.dart';
import 'room_card.dart';
import '../../widgets/icons.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key, required this.onExplore});
  final VoidCallback onExplore;
  @override
  Widget build(BuildContext context) {
    final s = context.store, all = s.myBookings;
    bool active(Booking b) => b.blocks && b.checkOut.isAfter(s.today);
    final next = all.where(active).toList()..sort((a, b) => a.checkIn.compareTo(b.checkIn));
    final old = all.where((b) => !active(b)).toList();
    var i = 0;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text('Vos séjours', style: T.h1),
            ),
            if (all.isEmpty)
              Empty(
                title: s.me == null ? 'Retrouvez vos séjours' : 'Votre premier séjour vous attend',
                body: s.me == null
                    ? 'Connectez-vous pour suivre vos demandes et vos réservations.'
                    : 'Choisissez des dates et une chambre, la maison vous répondra ici.',
                action: s.me == null ? 'Se connecter' : 'Voir les chambres',
                onTap: s.me == null ? () => askLogin(context, 'Connectez-vous pour suivre vos séjours.') : onExplore,
              ),
            for (final b in next)
              Rise(
                key: ValueKey(b.id),
                order: i++,
                child: TicketCard(b, big: b == next.first),
              ),
            if (old.isNotEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 22, 4, 12),
                child: Text('Avant', style: T.h2),
              ),
            for (final b in old) Rise(key: ValueKey(b.id), order: i++, child: TicketCard(b)),
          ],
        ),
      ),
    );
  }
}

class TicketCard extends StatelessWidget {
  const TicketCard(this.b, {super.key, this.big = false});
  final Booking b;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final s = context.store, phase = b.phase(s.now());
    final days = nightsBetween(s.today, b.checkIn);
    final count = switch (phase) {
      Phase.attente => 'La maison étudie votre demande',
      Phase.approuvee =>
        days == 0
            ? 'C’est aujourd’hui'
            : days == 1
            ? 'C’est demain'
            : 'Dans $days jours',
      Phase.enCours => 'Bon séjour !',
      _ => plural(b.nights, 'nuit'),
    };
    void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetail(b.id)));
    if (!big) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Pressable(
          scale: .98,
          onTap: open,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: cardBox(),
            child: Row(
              children: [
                RoomThumb(s.room(b.roomIds.first)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.roomNames.join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h3),
                      const SizedBox(height: 3),
                      Text(
                        '${s.house(b.houseId)?.name}, ${stay(b.checkIn, b.checkOut)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.small,
                      ),
                      const SizedBox(height: 8),
                      PhaseTag(phase),
                    ],
                  ),
                ),
                const Icon(Ico.chevronForward, color: C.gris),
              ],
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Pressable(
        scale: .98,
        onTap: open,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: cardBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 190,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (s.room(b.roomIds.first) case final r?) RoomArt(r),
                    Positioned(left: 12, top: 12, child: PhaseTag(phase)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(count, style: T.h2),
                    const SizedBox(height: 6),
                    Text(b.roomNames.join(', '), style: T.strong),
                    const SizedBox(height: 2),
                    Text('${s.house(b.houseId)?.name}, ${stay(b.checkIn, b.checkOut)}', style: T.small.copyWith(fontSize: 15)),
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

class BookingDetail extends StatelessWidget {
  const BookingDetail(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final b = s.bookings.where((b) => b.id == id).firstOrNull;
    if (b == null) return const Scaffold(body: SafeArea(child: TopBar('Séjour introuvable')));
    final phase = b.phase(s.now()), house = s.house(b.houseId);
    final bad = phase == Phase.refusee || phase == Phase.annulee;
    final step = switch (phase) {
      Phase.attente => 0,
      Phase.approuvee => 1,
      Phase.enCours => 2,
      Phase.terminee => 3,
      _ => 1,
    };

    return AnnotatedRegion(
      value: overlayOnLight,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              TopBar('Séjour ${b.ref}'),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 30 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    if (b.roomIds.length == 1 && s.room(b.roomIds.first) != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(height: 200, child: RoomArt(s.room(b.roomIds.first)!)),
                      )
                    else
                      Row(
                        children: [
                          for (final r in b.roomIds.take(3))
                            Padding(padding: const EdgeInsets.only(right: 10), child: RoomThumb(s.room(r), w: 104, h: 104)),
                        ],
                      ),
                    const SizedBox(height: 18),
                    Text(b.roomNames.join(', '), style: T.h1.copyWith(fontSize: 29)),
                    const SizedBox(height: 6),
                    Text('${house?.name}, ${house?.address}', style: T.body.copyWith(color: C.gris)),
                    const SizedBox(height: 22),
                    if (bad)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: C.rougePale, borderRadius: BorderRadius.circular(20)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              phase == Phase.refusee ? 'La maison n’a pas pu accepter' : 'Ce séjour est annulé',
                              style: T.h3.copyWith(color: C.rougeFonce),
                            ),
                            if (b.reason.isNotEmpty) ...[const SizedBox(height: 6), Text(b.reason, style: T.body.copyWith(color: C.rougeFonce))],
                          ],
                        ),
                      )
                    else
                      _Timeline(
                        step: step,
                        labels: [
                          ('Demande envoyée', cap(ago(b.createdAt, s.now()))),
                          (
                            phase == Phase.attente ? 'Réponse de la maison' : 'Séjour approuvé',
                            phase == Phase.attente ? 'En attente' : 'Votre chambre est réservée',
                          ),
                          ('Arrivée', cap(dayLong(b.checkIn))),
                          ('Départ', cap(dayLong(b.checkOut))),
                        ],
                      ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: cardBox(),
                      child: Column(
                        children: [
                          InfoLine('Durée', plural(b.nights, 'nuit')),
                          InfoLine('Voyageurs', '${b.guests}'),
                          if (b.extras.isNotEmpty) InfoLine('Services', b.extras.map((e) => e.label).join('\n')),
                          if (b.note.isNotEmpty) InfoLine('Votre message', b.note),
                          InfoLine('Total sur place', money(b.total), strong: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (s.canReview(b)) ...[Btn('Donner mon avis', tone: Tone.sun, onTap: () => _review(context, b)), const SizedBox(height: 10)],
                    if (house != null)
                      Btn('Appeler la maison', tone: Tone.light, icon: Ico.callOutline, onTap: () => callPhone(context, house.phone)),
                    if (b.blocks && s.today.isBefore(b.checkIn)) ...[
                      const SizedBox(height: 10),
                      Btn(
                        b.status == Status.pending ? 'Annuler ma demande' : 'Annuler mon séjour',
                        tone: Tone.danger,
                        onTap: () async {
                          if (!await confirm(
                            context,
                            title: 'Annuler ce séjour ?',
                            body: 'Les chambres seront proposées à d’autres voyageurs ${stay(b.checkIn, b.checkOut)}.',
                            yes: 'Oui, annuler',
                            no: 'Garder mon séjour',
                          )) {
                            return;
                          }
                          final e = await s.cancel(b.id);
                          if (context.mounted) toast(context, e ?? 'Séjour annulé.', error: e != null);
                        },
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

  void _review(BuildContext context, Booking b) {
    final text = TextEditingController();
    var stars = 5;
    showSheet(
      context,
      title: 'Comment était votre séjour ?',
      subtitle: b.roomNames.join(', '),
      builder: (c) {
        return StatefulBuilder(
          builder: (c, set) => Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 1; i <= 5; i++)
                    Pressable(
                      label: plural(i, 'étoile'),
                      scale: .8,
                      onTap: () => set(() => stars = i),
                      child: Icon(i <= stars ? Ico.star : Ico.starOutline, size: 52, color: i <= stars ? C.encre : C.gris),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Field(controller: text, label: 'Racontez aux prochains voyageurs', lines: 4, caps: TextCapitalization.sentences),
              Btn(
                'Publier mon avis',
                onTap: () async {
                  if (text.text.trim().isEmpty) return toast(c, 'Écrivez quelques mots avant de publier.', error: true);
                  await context.read.addReview(b, stars, text.text);
                  if (c.mounted) Navigator.pop(c);
                  if (context.mounted) toast(context, 'Avis publié. Merci !');
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class InfoLine extends StatelessWidget {
  const InfoLine(this.label, this.value, {super.key, this.strong = false});
  final String label, value;
  final bool strong;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: T.body.copyWith(color: C.gris)),
        const SizedBox(width: 20),
        Expanded(
          child: Text(value, textAlign: TextAlign.right, style: strong ? T.h3.copyWith(fontSize: 19) : T.strong),
        ),
      ],
    ),
  );
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.step, required this.labels});
  final int step;
  final List<(String, String)> labels;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: -1, end: step.toDouble()),
    duration: Duration(milliseconds: 500 + step * 260),
    curve: Curves.easeInOutCubic,
    builder: (_, v, _) => Column(
      children: [
        for (final (i, l) in labels.indexed)
          SizedBox(
            height: (i == labels.length - 1 ? 52 : 70) * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 34,
                  child: Column(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        decoration: BoxDecoration(color: Color.lerp(C.ligne, C.accent, (v - i + 1).clamp(0, 1)), shape: BoxShape.circle),
                        child: i <= step ? const Icon(Ico.checkmark, size: 15, color: C.blanc) : null,
                      ),
                      if (i < labels.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), color: C.ligne),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                heightFactor: (v - i).clamp(0, 1),
                                child: Container(color: C.accent),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 3, bottom: i == labels.length - 1 ? 0 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.$1, style: T.strong.copyWith(color: i <= step ? C.encre : C.gris)),
                        Text(l.$2, style: T.small.copyWith(fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
