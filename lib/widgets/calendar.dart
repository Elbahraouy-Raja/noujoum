import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/models.dart';
import '../format.dart';
import '../theme.dart';
import 'ui.dart';
import 'icons.dart';

/// Choix d'un séjour : on touche l'arrivée, puis le départ.
class StayCalendar extends StatefulWidget {
  const StayCalendar({super.key, required this.today, this.checkIn, this.checkOut, this.isTaken, required this.onChanged});
  final DateTime today;
  final DateTime? checkIn, checkOut;

  /// Nuit indisponible ? Le jour d'un départ reste possible.
  final bool Function(DateTime night)? isTaken;
  final void Function(DateTime? a, DateTime? b) onChanged;
  @override
  State<StayCalendar> createState() => _StayCalendarState();
}

class _StayCalendarState extends State<StayCalendar> {
  late DateTime? _a = widget.checkIn, _b = widget.checkOut;
  late final _first = DateTime(widget.today.year, widget.today.month);
  late final _pages = PageController(initialPage: _a == null ? 0 : _index(_a!));
  late int _page = _a == null ? 0 : _index(_a!);

  int _index(DateTime d) => ((d.year - _first.year) * 12 + d.month - _first.month).clamp(0, 12);
  bool _taken(DateTime d) => widget.isTaken?.call(d) ?? false;
  bool _past(DateTime d) => d.isBefore(widget.today) || nightsBetween(widget.today, d) > Config.bookingWindowDays;

  bool _reachable(DateTime d) {
    if (_a == null || !d.isAfter(_a!)) return false;
    for (var x = _a!; x.isBefore(d); x = addDays(x, 1)) {
      if (_taken(x)) return false;
    }
    return true;
  }

  @override
  void didUpdateWidget(StayCalendar old) {
    super.didUpdateWidget(old);
    if (widget.checkIn != old.checkIn || widget.checkOut != old.checkOut) {
      _a = widget.checkIn;
      _b = widget.checkOut;
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _tap(DateTime d) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_a != null && _b == null && _reachable(d)) {
        _b = d;
      } else if (!_taken(d)) {
        _a = d;
        _b = null;
      } else {
        return;
      }
    });
    widget.onChanged(_a, _b);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cell = (box.maxWidth / 7).clamp(0.0, 54.0);
      final month = DateTime(_first.year, _first.month + _page);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: M.fast,
                  layoutBuilder: (c, p) => Stack(alignment: Alignment.centerLeft, children: [...p, ?c]),
                  child: Text(monthName(month), key: ValueKey(_page), style: T.h3),
                ),
              ),
              for (final (icon, d, l) in const [(Ico.chevronBack, -1, 'Mois précédent'), (Ico.chevronForward, 1, 'Mois suivant')])
                Opacity(
                  opacity: _page + d < 0 || _page + d > 12 ? .3 : 1,
                  child: RoundBtn(
                    icon,
                    label: l,
                    bg: Colors.transparent,
                    onTap: _page + d < 0 || _page + d > 12 ? null : () => _pages.animateToPage(_page + d, duration: M.mid, curve: M.out),
                  ),
                ),
            ],
          ),
          Row(
            children: [
              for (final d in const ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: T.small.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedSize(
            duration: M.fast,
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: cell * _rows(month),
              child: PageView.builder(
                controller: _pages,
                itemCount: 13,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _month(DateTime(_first.year, _first.month + i), cell),
              ),
            ),
          ),
        ],
      );
    },
  );

  int _rows(DateTime m) => ((m.weekday - 1 + DateTime(m.year, m.month + 1, 0).day) / 7).ceil();

  Widget _month(DateTime m, double cell) {
    final lead = m.weekday - 1, n = DateTime(m.year, m.month + 1, 0).day;
    return OverflowBox(
      alignment: Alignment.topCenter,
      maxHeight: cell * 6,
      child: Column(
        children: [
          for (var r = 0; r < _rows(m); r++)
            SizedBox(
              height: cell,
              child: Row(
                children: [
                  for (var c = 0; c < 7; c++)
                    Expanded(
                      child: () {
                        final day = r * 7 + c - lead + 1;
                        return day < 1 || day > n ? const SizedBox() : _day(DateTime(m.year, m.month, day), cell);
                      }(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _day(DateTime d, double cell) {
    final isA = d == _a, isB = d == _b;
    final mid = _a != null && _b != null && d.isAfter(_a!) && d.isBefore(_b!);
    final past = _past(d);
    final taken = !past && _taken(d);
    final asEnd = _a != null && _b == null && _reachable(d);
    final off = past || (taken && !asEnd && !isB);
    final band = _a != null && _b != null && (isA || isB || mid);
    return Semantics(
      button: !off,
      selected: isA || isB || mid,
      label:
          '${dayLong(d)}${isA
              ? ', arrivée'
              : isB
              ? ', départ'
              : taken
              ? ', complet'
              : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: off ? null : () => _tap(d),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (band)
              Positioned(
                top: 5,
                bottom: 5,
                left: isA ? cell / 2 : 0,
                right: isB ? cell / 2 : 0,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('$_a$_b'),
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 160 + 45 * nightsBetween(_a!, d).clamp(0, 14)),
                  builder: (_, v, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: v,
                      heightFactor: 1,
                      child: const ColoredBox(color: C.nappe),
                    ),
                  ),
                ),
              ),
            AnimatedScale(
              scale: isA || isB ? 1 : 0,
              duration: M.mid,
              curve: isA || isB ? M.spring : M.out,
              child: Dot(size: cell.clamp(0, 50) - 6, color: C.encre),
            ),
            Text(
              '${d.day}',
              style: T.label.copyWith(
                fontSize: 16,
                fontWeight: isA || isB ? FontWeight.w700 : FontWeight.w500,
                color: isA || isB
                    ? C.blanc
                    : off
                    ? const Color(0xFFB0B0B0)
                    : C.encre,
                decoration: taken && !isA && !isB ? TextDecoration.lineThrough : null,
              ),
            ),
            if (d == widget.today && !isA && !isB)
              Positioned(
                bottom: 5,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Feuille « dates et voyageurs ».
Future<void> pickStay(
  BuildContext context, {
  required DateTime today,
  DateTime? checkIn,
  DateTime? checkOut,
  required int guests,
  bool Function(DateTime)? isTaken,
  required void Function(DateTime a, DateTime b, int guests) onDone,
}) => showSheet(
  context,
  title: 'Votre séjour',
  subtitle: 'Touchez le jour d’arrivée, puis le jour de départ.',
  builder: (c) {
    var a = checkIn, b = checkOut, g = guests;
    return StatefulBuilder(
      builder: (c, set) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StayCalendar(
            today: today,
            checkIn: checkIn,
            checkOut: checkOut,
            isTaken: isTaken,
            onChanged: (x, y) => set(() {
              a = x;
              b = y;
            }),
          ),
          const Divider(height: 28, color: C.ligne),
          Row(
            children: [
              const Expanded(child: Text('Voyageurs', style: T.strong)),
              Stepper2(value: g, label: 'un voyageur', onChanged: (v) => set(() => g = v)),
            ],
          ),
          const SizedBox(height: 18),
          Btn(
            a == null
                ? 'Choisissez l’arrivée'
                : b == null
                ? 'Choisissez le départ'
                : 'Valider ${plural(nightsBetween(a!, b!), 'nuit')}',
            onTap: a == null || b == null
                ? null
                : () {
                    onDone(a!, b!, g);
                    Navigator.pop(c);
                  },
          ),
        ],
      ),
    );
  },
);
