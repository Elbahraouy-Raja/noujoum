import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/calendar.dart';
import '../../widgets/ui.dart';
import '../auth.dart';
import 'room_card.dart';
import 'shell.dart';
import '../../widgets/icons.dart';

IconData extraIcon(Extra e) => switch (e) {
  Extra.petitDej => Ico.cafeOutline,
  Extra.diner => Ico.restaurantOutline,
  Extra.hammam => Ico.flowerOutline,
  Extra.transfert => Ico.carOutline,
};

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _phone = TextEditingController(), _note = TextEditingController();
  final _extras = <Extra>{};
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final me = context.store.me;
    if (_name.text.isEmpty) _name.text = me?.name ?? '';
    if (_phone.text.isEmpty) _phone.text = me?.phone ?? '';
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _dates() {
    final s = context.read, d = s.draft;
    pickStay(
      context,
      today: s.today,
      checkIn: d.checkIn,
      checkOut: d.checkOut,
      guests: d.guests,
      isTaken: (n) => d.roomIds.any((id) => s.isNightTaken(id, n)),
      onDone: (a, b, g) {
        s.setDates(a, b);
        s.setGuests(g);
      },
    );
  }

  Future<void> _send() async {
    final s = context.read;
    if (!_form.currentState!.validate()) return;
    if (s.me == null && !await askLogin(context, 'Un compte permet à la maison de vous répondre et de suivre votre séjour.')) return;
    if (!mounted) return;
    if (s.isAdmin) {
      toast(context, 'Ce compte gère la maison. Connectez-vous avec un compte client pour réserver.', error: true);
      return;
    }
    setState(() => _busy = true);
    final (b, err) = await s.requestBooking(extras: {..._extras}, name: _name.text, phone: _phone.text, note: _note.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) return toast(context, err, error: true);
    HapticFeedback.mediumImpact();
    Navigator.pushAndRemoveUntil(context, SoftRoute(SentScreen(b!)), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store, d = s.draft;
    final rooms = [for (final id in d.roomIds) ?s.room(id)];
    final cap = rooms.fold<int>(0, (a, r) => a + r.capacity);
    final problem = d.hasDates ? s.checkRequest(d.roomIds, d.checkIn!, d.checkOut!, d.guests) : null;
    final total = s.quote(d.roomIds, d.nights, d.guests, _extras);

    if (rooms.isEmpty && !_busy) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const TopBar('Votre séjour'),
              Expanded(
                child: Center(
                  child: Empty(
                    title: 'Aucune chambre choisie',
                    body: 'Ajoutez une ou plusieurs chambres, elles apparaîtront ici.',
                    action: 'Voir les chambres',
                    onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AnnotatedRegion(
      value: overlayOnLight,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const TopBar('Votre séjour'),
              Expanded(
                child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                    // Pas de liste paresseuse ici : un champ hors écran doit aussi être validé.
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Rise(
                          child: Pressable(
                            onTap: _dates,
                            scale: .98,
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: cardBox(),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          d.hasDates ? '${dayShort(d.checkIn!)} au ${dayShort(d.checkOut!)}' : 'Choisissez vos dates',
                                          style: T.h2,
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          d.hasDates
                                              ? '${plural(d.nights, 'nuit')} à ${s.house(rooms.first.houseId)?.name}, ${plural(d.guests, 'voyageur')}'
                                              : 'Le prix total s’affichera ensuite.',
                                          style: T.body.copyWith(color: C.gris),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Ico.calendarOutline, color: C.accent, size: 24),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedSize(
                          duration: M.mid,
                          curve: M.out,
                          child: problem == null
                              ? const SizedBox(width: double.infinity)
                              : Container(
                                  margin: const EdgeInsets.only(top: 12),
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(color: C.rougePale, borderRadius: BorderRadius.circular(16)),
                                  child: Row(
                                    children: [
                                      const Icon(Ico.informationCircleOutline, color: C.rougeFonce),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(problem, style: T.body.copyWith(color: C.rougeFonce, height: 1.3)),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                        const SizedBox(height: 26),
                        Row(
                          children: [
                            Expanded(child: Text(plural(rooms.length, 'chambre'), style: T.h2)),
                            Text(plural(cap, 'place'), style: T.body.copyWith(color: C.gris)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final r in rooms)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: RoomRow(
                              r,
                              trailing: RoundBtn(Ico.close, label: 'Retirer ${r.name}', onTap: () => s.toggleRoom(r.id)),
                            ),
                          ),
                        Btn(
                          'Ajouter une autre chambre',
                          tone: Tone.light,
                          dense: true,
                          icon: Ico.add,
                          onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
                        ),
                        const SizedBox(height: 28),
                        const Text('Services en plus', style: T.h2),
                        const SizedBox(height: 12),
                        for (final e in Extra.values) _extra(e, d),
                        const SizedBox(height: 26),
                        const Text('Vos coordonnées', style: T.h2),
                        const SizedBox(height: 14),
                        Field(
                          controller: _name,
                          label: 'Nom complet',
                          validator: needText,
                          caps: TextCapitalization.words,
                          autofill: const [AutofillHints.name],
                        ),
                        Field(
                          controller: _phone,
                          label: 'Téléphone',
                          validator: needPhone,
                          type: TextInputType.phone,
                          autofill: const [AutofillHints.telephoneNumber],
                        ),
                        Field(controller: _note, label: 'Un message pour la maison (facultatif)', lines: 3, caps: TextCapitalization.sentences),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Ico.shieldCheckmarkOutline, size: 20, color: C.accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Vous ne payez rien maintenant. La maison approuve votre demande, puis vous réglez sur place.',
                                style: T.body.copyWith(color: C.gris),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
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
                          FittedBox(child: CountText(total, style: T.h2.copyWith(fontSize: 24))),
                          const Text('à régler sur place', style: T.small),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Btn(
                      d.hasDates ? 'Envoyer la demande' : 'Choisir les dates',
                      expand: false,
                      busy: _busy,
                      onTap: !d.hasDates ? _dates : (problem == null ? _send : null),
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

  Widget _extra(Extra e, Draft d) {
    final on = _extras.contains(e);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        selected: on,
        scale: .98,
        onTap: () => setState(() => on ? _extras.remove(e) : _extras.add(e)),
        child: AnimatedContainer(
          duration: M.mid,
          curve: M.out,
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            color: on ? C.accentPale : C.blanc,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? C.accent : C.ligne, width: on ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Icon(extraIcon(e), color: C.encre, size: 25),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.label, style: T.strong),
                    Text('${money(e.price)} ${e.unit}', style: T.small),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: M.fast,
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: on ? C.accent : C.blanc,
                  shape: BoxShape.circle,
                  border: Border.all(color: on ? C.accent : const Color(0xFFB4B4B4)),
                ),
                child: Icon(on ? Ico.checkmark : Ico.add, size: 18, color: on ? C.blanc : C.encre),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
    child: Row(
      children: [
        RoundBtn(Ico.arrowBack, label: 'Retour', onTap: () => Navigator.maybePop(context)),
        const SizedBox(width: 14),
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h2),
        ),
        ?trailing,
      ],
    ),
  );
}

/// La demande est partie.
class SentScreen extends StatefulWidget {
  const SentScreen(this.booking, {super.key});
  final Booking booking;
  @override
  State<SentScreen> createState() => _SentScreenState();
}

class _SentScreenState extends State<SentScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _go(int tab) => Navigator.pushAndRemoveUntil(context, SoftRoute(ClientShell(tab: tab)), (_) => false);

  @override
  Widget build(BuildContext context) {
    final b = widget.booking, s = context.store;
    return AnnotatedRegion(
      value: overlayOnLight,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) => did ? null : _go(2),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 44, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScaleTransition(
                          scale: CurvedAnimation(
                            parent: _c,
                            curve: const Interval(0, .45, curve: Curves.easeOutBack),
                          ),
                          child: Container(
                            width: 76,
                            height: 76,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle),
                            child: AnimatedBuilder(
                              animation: _c,
                              builder: (_, _) => CustomPaint(
                                size: const Size(32, 23),
                                painter: _CheckPainter(const Interval(.35, .7, curve: Curves.easeOut).transform(_c.value)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),
                        const Text('Demande envoyée', style: T.h1),
                        const SizedBox(height: 10),
                        Text(
                          'Les chambres sont gardées pour vous ${stay(b.checkIn, b.checkOut)}. Vous recevrez une notification dès que la maison aura répondu.',
                          style: T.body.copyWith(color: C.gris),
                        ),
                        const SizedBox(height: 26),
                        Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: cardBox(),
                          child: Column(
                            children: [
                              SizedBox(height: 180, child: s.room(b.roomIds.first) == null ? null : RoomArt(s.room(b.roomIds.first)!)),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                                child: Column(
                                  children: [
                                    _line('Référence', b.ref),
                                    _line(b.roomNames.length > 1 ? 'Chambres' : 'Chambre', b.roomNames.join(', ')),
                                    _line('Total sur place', money(b.total)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    children: [
                      Btn('Suivre ma demande', onTap: () => _go(2)),
                      const SizedBox(height: 10),
                      Btn('Revenir aux maisons', tone: Tone.light, onTap: () => _go(0)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(String a, String b) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(a, style: T.body.copyWith(color: C.gris)),
        ),
        Expanded(
          child: Text(b, textAlign: TextAlign.right, style: T.strong),
        ),
      ],
    ),
  );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, s.height * .5)
      ..lineTo(s.width * .36, s.height)
      ..lineTo(s.width, 0);
    final m = p.computeMetrics().first;
    if (t <= 0) return;
    canvas.drawPath(
      m.extractPath(0, m.length * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = C.blanc,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter o) => o.t != t;
}
