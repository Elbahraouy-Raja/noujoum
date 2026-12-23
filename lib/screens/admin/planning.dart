import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../data/store.dart';
import '../../format.dart';
import '../../theme.dart';
import '../../widgets/calendar.dart';
import '../../widgets/ui.dart';
import 'requests.dart';

/// Une ligne par chambre, une colonne par nuit.
class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});
  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  static const _dayW = 50.0, _rowH = 62.0, _before = 7, _days = 67, _nameW = 104.0;
  final _h = ScrollController(initialScrollOffset: _dayW * (_before - 1));

  @override
  void dispose() {
    _h.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final start = addDays(s.today, -_before);
    final rows = [for (final h in s.houses) ...s.roomsOf(h.id)];
    return AnnotatedRegion(
      value: overlayOnLight,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 10),
              child: Row(
                children: [
                  const Expanded(child: Text('Planning', style: T.h1)),
                  Btn(
                    'Aujourd’hui',
                    dense: true,
                    expand: false,
                    tone: Tone.light,
                    onTap: () => _h.animateTo(_dayW * (_before - 1), duration: M.slow, curve: M.out),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Wrap(
                spacing: 18,
                runSpacing: 6,
                children: [
                  for (final (c, l) in const [(C.vert, 'Approuvée'), (C.ambre, 'En attente')])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Dot(color: c),
                        const SizedBox(width: 7),
                        Text(l, style: T.small),
                      ],
                    ),
                  const Text('Touchez une nuit libre pour ajouter une réservation.', style: T.small),
                ],
              ),
            ),
            if (rows.isEmpty)
              const Empty(title: 'Pas encore de chambre', body: 'Ajoutez vos chambres dans l’onglet Chambres, leur planning apparaîtra ici.')
            else
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 32),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          const SizedBox(height: 60),
                          for (final r in rows)
                            Container(
                              width: _nameW,
                              height: _rowH,
                              padding: const EdgeInsets.only(left: 18, right: 6),
                              alignment: Alignment.centerLeft,
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.15,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.name.replaceFirst('Chambre ', ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label),
                                    Text(
                                      r.open ? s.house(r.houseId)?.city ?? '' : 'Fermée',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: T.small.copyWith(fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _h,
                          scrollDirection: Axis.horizontal,
                          child: Column(
                            children: [
                              SizedBox(
                                height: 60,
                                width: _dayW * _days,
                                child: Row(children: [for (var i = 0; i < _days; i++) _head(addDays(start, i), s.today)]),
                              ),
                              for (final (i, r) in rows.indexed) _row(s, r, start, i),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _head(DateTime d, DateTime today) {
    final now = d == today;
    return SizedBox(
      width: _dayW,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (now)
            Container(
              width: 44,
              height: 48,
              decoration: BoxDecoration(color: C.encre, borderRadius: BorderRadius.circular(12)),
            ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                d.day == 1 ? monthShort(d) : cap(weekday(d)),
                textScaler: TextScaler.noScaling,
                style: T.small.copyWith(
                  fontSize: 12,
                  height: 1.1,
                  color: now
                      ? C.blanc
                      : d.day == 1
                      ? C.accent
                      : C.gris,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${d.day}',
                textScaler: TextScaler.noScaling,
                style: T.h3.copyWith(height: 1.1, color: now ? C.blanc : C.encre),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(Store s, Room r, DateTime start, int index) {
    final end = addDays(start, _days);
    final l = s.bookings.where((b) => b.blocks && b.roomIds.contains(r.id) && b.overlaps(start, end));
    return SizedBox(
      width: _dayW * _days,
      height: _rowH,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (e) {
                final d = addDays(start, e.localPosition.dx ~/ _dayW);
                if (!r.open) return toast(context, '${r.name} est fermée. Rouvrez-la dans l’onglet Chambres.', error: true);
                if (d.isBefore(s.today)) return toast(context, 'Cette nuit est déjà passée.', error: true);
                addBookingSheet(context, r, d);
              },
              child: CustomPaint(painter: _Grid(_dayW, start, r.open)),
            ),
          ),
          for (final b in l)
            () {
              final x = nightsBetween(start, b.checkIn) * _dayW + _dayW / 2, w = b.nights * _dayW;
              final wait = b.status == Status.pending;
              final past = !b.checkOut.isAfter(s.today);
              return Positioned(
                left: x + 2,
                top: 9,
                width: w - 4,
                height: _rowH - 18,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 420 + index * 45),
                  curve: M.out,
                  builder: (_, v, child) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(widthFactor: v, heightFactor: 1, child: child),
                  ),
                  child: Pressable(
                    label: '${b.guestName}, ${stay(b.checkIn, b.checkOut)}, ${wait ? 'en attente' : 'approuvée'}',
                    onTap: () => openAdminBooking(context, b.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: wait
                            ? C.ambre
                            : past
                            ? const Color(0xFFD5D5D5)
                            : C.vert,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        b.guestName,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: T.label.copyWith(color: wait || past ? C.encre : C.blanc),
                      ),
                    ),
                  ),
                ),
              );
            }(),
        ],
      ),
    );
  }
}

class _Grid extends CustomPainter {
  _Grid(this.w, this.start, this.open);
  final double w;
  final DateTime start;
  final bool open;
  @override
  void paint(Canvas canvas, Size size) {
    final f = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var i = 0; i * w < size.width; i++) {
      final d = addDays(start, i);
      final we = d.weekday >= 6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i * w + 1.5, 3, w - 3, size.height - 6), const Radius.circular(10)),
        f
          ..color = !open
              ? const Color(0xFFE6E6E6)
              : we
              ? const Color(0xFFEFEFEF)
              : const Color(0xFFF8F8F8),
      );
    }
    if (!open) {
      final l = Paint()
        ..color = const Color(0xFFCBCBCB)
        ..strokeWidth = 1.5;
      for (double x = -size.height; x < size.width; x += 14) {
        canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), l);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Grid o) => o.open != open || o.start != start;
}

/// Réservation prise par téléphone ou sur place.
void addBookingSheet(BuildContext context, Room r, DateTime day) {
  final s = context.read;
  if (!s.isFree(r.id, day, addDays(day, 1))) return;
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), phone = TextEditingController();
  DateTime? a = day, b = addDays(day, 1);
  var guests = 1;
  showSheet(
    context,
    title: 'Réserver ${r.name}',
    subtitle: 'Pour un client qui a appelé ou qui est sur place.',
    builder: (c) {
      return StatefulBuilder(
        builder: (c, set) => Form(
          key: form,
          child: Column(
            children: [
              StayCalendar(
                today: s.today,
                checkIn: day,
                checkOut: addDays(day, 1),
                isTaken: (n) => s.isNightTaken(r.id, n),
                onChanged: (x, y) => set(() {
                  a = x;
                  b = y;
                }),
              ),
              const SizedBox(height: 18),
              Field(controller: name, label: 'Nom du client', validator: needText, caps: TextCapitalization.words),
              Field(controller: phone, label: 'Téléphone', validator: needPhone, type: TextInputType.phone),
              Row(
                children: [
                  const Expanded(child: Text('Voyageurs', style: T.strong)),
                  Stepper2(value: guests, max: r.capacity, label: 'un voyageur', onChanged: (v) => set(() => guests = v)),
                ],
              ),
              const SizedBox(height: 18),
              Btn(
                a != null && b != null ? 'Réserver, ${money(r.price * nightsBetween(a!, b!))}' : 'Choisissez le départ',
                onTap: a == null || b == null
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        final e = await s.addManualBooking(
                          roomId: r.id,
                          checkIn: a!,
                          checkOut: b!,
                          name: name.text,
                          phone: phone.text,
                          guests: guests,
                        );
                        if (e != null) return c.mounted ? toast(c, e, error: true) : null;
                        if (c.mounted) Navigator.pop(c);
                        if (context.mounted) toast(context, 'Réservation ajoutée.');
                      },
              ),
            ],
          ),
        ),
      );
    },
  );
}
