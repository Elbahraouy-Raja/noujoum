import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../format.dart';
import '../theme.dart';
import 'photo.dart';
import 'icons.dart';

/// Réagit au doigt : s'enfonce puis rebondit.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = .96, this.label, this.selected});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? label;
  final bool? selected;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) => widget.onTap == null ? null : setState(() => _down = v);
  @override
  Widget build(BuildContext context) => Semantics(
    button: widget.onTap != null,
    label: widget.label,
    selected: widget.selected,
    excludeSemantics: widget.label != null,
    onTap: widget.label == null ? null : widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: _down ? const Duration(milliseconds: 90) : const Duration(milliseconds: 320),
        curve: _down ? Curves.easeOut : M.spring,
        child: widget.child,
      ),
    ),
  );
}

enum Tone { primary, dark, light, danger, success, sun }

class Btn extends StatelessWidget {
  const Btn(this.label, {super.key, this.onTap, this.tone = Tone.primary, this.icon, this.busy = false, this.dense = false, this.expand = true});
  final String label;
  final VoidCallback? onTap;
  final Tone tone;
  final IconData? icon;
  final bool busy, dense, expand;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      Tone.primary || Tone.success => (C.accent, C.blanc),
      Tone.dark => (C.encre, C.blanc),
      Tone.light => (C.blanc, C.encre),
      Tone.danger => (C.rougePale, C.rougeFonce),
      Tone.sun => (C.accentPale, C.accent),
    };
    final off = onTap == null && !busy;
    final h = dense ? 46.0 : 56.0;
    return Pressable(
      onTap: busy ? null : onTap,
      child: AnimatedContainer(
        duration: M.fast,
        height: h,
        width: expand ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: dense ? 18 : 22),
        decoration: BoxDecoration(
          color: off ? C.ligne : bg,
          borderRadius: BorderRadius.circular(dense ? 14 : 18),
          border: tone == Tone.light ? Border.all(color: C.encre) : null,
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
            else ...[
              if (icon != null) ...[Icon(icon, size: 20, color: off ? C.gris : fg), const SizedBox(width: 9)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.strong.copyWith(color: off ? C.gris : fg, fontSize: dense ? 14.5 : 16),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RoundBtn extends StatelessWidget {
  const RoundBtn(this.icon, {super.key, required this.label, this.onTap, this.bg = C.blanc, this.fg = C.encre, this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color bg, fg;
  final int badge;
  @override
  Widget build(BuildContext context) => Pressable(
    label: badge > 0 ? '$label, $badge' : label,
    onTap: onTap,
    scale: .88,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: bg == C.blanc ? Border.all(color: C.ligne) : null,
          ),
          child: Icon(icon, color: fg, size: 22),
        ),
        if (badge > 0) Positioned(right: -3, top: -3, child: CountDot(badge)),
      ],
    ),
  );
}

/// Pastille ronde avec un nombre.
class CountDot extends StatelessWidget {
  const CountDot(this.n, {super.key, this.size = 20, this.color = C.rouge, this.fg = C.blanc});
  final int n;
  final double size;
  final Color color, fg;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Text(
      n > 9 ? '9+' : '$n',
      textScaler: TextScaler.noScaling,
      style: T.label.copyWith(fontWeight: FontWeight.w700, fontSize: size * .56, height: 1, color: fg),
    ),
  );
}

/// Point de couleur (statut, légende).
class Dot extends StatelessWidget {
  const Dot({super.key, this.size = 10, this.color = C.accent});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Logo : une maison et sa porte.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 48, this.inverse = false});
  final double size;
  final bool inverse;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: inverse ? C.blanc : C.accent, borderRadius: BorderRadius.circular(size * .3)),
    child: CustomPaint(painter: _LogoPainter(inverse ? C.accent : C.blanc)),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72);
    canvas.translate(-18, -18);
    final p = Path()
      ..moveTo(54, 33)
      ..lineTo(76, 51)
      ..lineTo(76, 75)
      ..lineTo(62, 75)
      ..lineTo(62, 64)
      ..arcToPoint(const Offset(46, 64), radius: const Radius.circular(8), clockwise: false)
      ..lineTo(46, 75)
      ..lineTo(32, 75)
      ..lineTo(32, 51)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_LogoPainter o) => false;
}

/// Apparition unique, au chargement d'un écran.
class Rise extends StatefulWidget {
  const Rise({super.key, required this.child, this.order = 0, this.dy = 28});
  final Widget child;
  final int order;
  final double dy;
  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  late final _a = CurvedAnimation(parent: _c, curve: const Cubic(.16, 1, .3, 1));
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer(Duration(milliseconds: 60 * math.min(widget.order, 8)), _c.forward);
  }

  @override
  void dispose() {
    _t?.cancel();
    _a.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: _a.value.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, widget.dy * (1 - _a.value)), child: child),
      ),
    );
  }
}

/// Montant qui défile jusqu'à sa nouvelle valeur.
class CountText extends StatelessWidget {
  const CountText(this.value, {super.key, required this.style, this.format = money});
  final int value;
  final TextStyle style;
  final String Function(int) format;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: const Duration(milliseconds: 550),
    curve: M.out,
    builder: (_, v, _) => Text(format(v.round()), style: style, maxLines: 1),
  );
}

Color phaseColor(Phase p) => switch (p) {
  Phase.attente => C.ambre,
  Phase.approuvee => C.vert,
  Phase.enCours => C.encre,
  Phase.terminee => C.gris,
  Phase.refusee || Phase.annulee => C.rouge,
};

class PhaseTag extends StatelessWidget {
  const PhaseTag(this.phase, {super.key});
  final Phase phase;
  @override
  Widget build(BuildContext context) {
    final c = phaseColor(phase);
    final bg = switch (phase) {
      Phase.attente => C.ambrePale,
      Phase.approuvee => C.vertPale,
      Phase.enCours => C.nappe,
      Phase.terminee => C.nappe,
      _ => C.rougePale,
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 11, 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Dot(size: 8, color: c),
          const SizedBox(width: 6),
          Text(phase.label, style: T.label.copyWith(color: C.encre, fontSize: 13)),
        ],
      ),
    );
  }
}

/// Photo d'une chambre.
class RoomArt extends StatelessWidget {
  const RoomArt(this.room, {super.key, this.photo = 0});
  final Room room;
  final int photo;
  @override
  Widget build(BuildContext context) => Photo(room.photos.elementAtOrNull(photo) ?? '');
}

/// Vignette d'une chambre.
class RoomThumb extends StatelessWidget {
  const RoomThumb(this.room, {super.key, this.w = 76, this.h = 76});
  final Room? room;
  final double w, h;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: w,
      height: h,
      child: room == null ? const ColoredBox(color: C.ligne) : RoomArt(room!),
    ),
  );
}

/// Photo qui s'agrandit d'un écran à l'autre.
class PhotoHero extends StatelessWidget {
  const PhotoHero({super.key, required this.tag, required this.path, required this.radius, required this.child, this.open = false});
  final String tag, path;
  final double radius;
  final bool open;
  final Widget child;
  @override
  Widget build(BuildContext context) => Hero(
    tag: tag,
    flightShuttleBuilder: (_, a, _, _, _) => AnimatedBuilder(
      animation: a,
      builder: (_, c) => ClipRRect(borderRadius: BorderRadius.circular(16 * (1 - a.value)), child: c),
      child: Photo(path),
    ),
    child: open ? child : ClipRRect(borderRadius: BorderRadius.circular(radius), child: child),
  );
}

/// Photos à faire défiler, avec des points de repère.
class PhotoPager extends StatefulWidget {
  const PhotoPager(this.photos, {super.key, this.initial = 0, this.onChanged, this.dots = true});
  final List<String> photos;
  final int initial;
  final bool dots;
  final ValueChanged<int>? onChanged;
  @override
  State<PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<PhotoPager> {
  late final _c = PageController(initialPage: widget.initial);
  late int _i = widget.initial;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.photos.length;
    if (n < 2) return Photo(widget.photos.firstOrNull ?? '');
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _c,
          itemCount: n,
          onPageChanged: (i) {
            setState(() => _i = i);
            widget.onChanged?.call(i);
          },
          itemBuilder: (_, i) => Photo(widget.photos[i]),
        ),
        if (widget.dots) ...[
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 50,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x59000000)]),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < n; i++)
                    AnimatedContainer(
                      duration: M.fast,
                      width: i == _i ? 8 : 6,
                      height: i == _i ? 8 : 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(color: i == _i ? C.blanc : const Color(0xB3FFFFFF), shape: BoxShape.circle),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

Future<X?> showSheet<X>(BuildContext context, {required String title, required WidgetBuilder builder, String? subtitle}) => showModalBottomSheet<X>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  barrierColor: const Color(0x73000000),
  sheetAnimationStyle: const AnimationStyle(duration: Duration(milliseconds: 420), reverseDuration: Duration(milliseconds: 240)),
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: C.fond,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 18),
                decoration: BoxDecoration(color: C.ligne, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Text(title, style: T.h2.copyWith(fontSize: 22)),
            ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
                child: Text(subtitle, style: T.small.copyWith(fontSize: 15)),
              ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
                child: Material(
                  type: MaterialType.transparency,
                  child: Builder(builder: builder),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  String no = 'Revenir',
  bool danger = true,
}) async =>
    await showSheet<bool>(
      context,
      title: title,
      subtitle: body,
      builder: (c) => Column(
        children: [
          Btn(yes, tone: danger ? Tone.danger : Tone.primary, onTap: () => Navigator.pop(c, true)),
          const SizedBox(height: 10),
          Btn(no, tone: Tone.light, onTap: () => Navigator.pop(c, false)),
        ],
      ),
    ) ??
    false;

OverlayEntry? _toast;

/// Message bref en haut de l'écran.
void toast(BuildContext context, String text, {bool error = false}) {
  _toast?.remove();
  final e = OverlayEntry(
    builder: (_) => _Toast(text, error, () {
      _toast?.remove();
      _toast = null;
    }),
  );
  _toast = e;
  Overlay.of(context, rootOverlay: true).insert(e);
  error ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
}

class _Toast extends StatefulWidget {
  const _Toast(this.text, this.error, this.done);
  final String text;
  final bool error;
  final VoidCallback done;
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), reverseDuration: const Duration(milliseconds: 220));
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _c.forward();
    _t = Timer(Duration(milliseconds: 2200 + widget.text.length * 30), _close);
  }

  void _close() {
    _t?.cancel();
    _c.reverse().whenComplete(widget.done);
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    top: MediaQuery.paddingOf(context).top + 10,
    left: 16,
    right: 16,
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -110 * (1 - Curves.easeOutBack.transform(_c.value))),
        child: Opacity(opacity: _c.value.clamp(0, 1), child: child),
      ),
      child: Semantics(
        liveRegion: true,
        child: GestureDetector(
          onTap: _close,
          child: Material(
            color: widget.error ? C.rougeFonce : C.encre,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
              child: Row(
                children: [
                  if (widget.error)
                    const Icon(Ico.alertCircleOutline, color: C.blanc, size: 24)
                  else
                    const Icon(Ico.checkmarkCircle, color: C.accentDoux, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(widget.text, style: T.body.copyWith(color: C.blanc, height: 1.3)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Compteur + / −.
class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 12, required this.label});
  final int value, min, max;
  final String label;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, bool on, int d, String l) => Opacity(
      opacity: on ? 1 : .35,
      child: RoundBtn(i, label: '$l $label', onTap: on ? () => onChanged(value + d) : null),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        b(Ico.remove, value > min, -1, 'Enlever'),
        SizedBox(
          width: 52,
          child: AnimatedSwitcher(
            duration: M.fast,
            transitionBuilder: (c, a) => ScaleTransition(
              scale: a,
              child: FadeTransition(opacity: a, child: c),
            ),
            child: Text('$value', key: ValueKey(value), textAlign: TextAlign.center, style: T.h2),
          ),
        ),
        b(Ico.add, value < max, 1, 'Ajouter'),
      ],
    );
  }
}

class ChipBtn extends StatelessWidget {
  const ChipBtn(this.label, {super.key, required this.on, required this.onTap, this.count});
  final String label;
  final bool on;
  final int? count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
    selected: on,
    onTap: onTap,
    child: AnimatedContainer(
      duration: M.fast,
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: on ? C.encre : C.blanc,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: on ? C.encre : C.ligne),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: T.label.copyWith(color: on ? C.blanc : C.encre)),
          if (count != null) ...[const SizedBox(width: 6), Text('$count', style: T.label.copyWith(color: on ? C.accentDoux : C.gris))],
        ],
      ),
    ),
  );
}

class Empty extends StatelessWidget {
  const Empty({super.key, required this.title, required this.body, this.action, this.onTap});
  final String title, body;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(color: C.nappe, shape: BoxShape.circle),
          child: const Icon(Ico.compassOutline, size: 30, color: C.accent),
        ),
        const SizedBox(height: 22),
        Text(title, style: T.h2, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          body,
          style: T.body.copyWith(color: C.gris),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[const SizedBox(height: 20), Btn(action!, onTap: onTap, expand: false)],
      ],
    ),
  );
}

/// Champ de formulaire.
class Field extends StatefulWidget {
  const Field({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.type,
    this.secret = false,
    this.lines = 1,
    this.helper,
    this.autofill,
    this.suffix,
    this.caps = TextCapitalization.none,
    this.digits = false,
  });
  final TextEditingController controller;
  final String label;
  final String? helper, suffix;
  final String? Function(String)? validator;
  final TextInputType? type;
  final bool secret, digits;
  final int lines;
  final Iterable<String>? autofill;
  final TextCapitalization caps;
  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late bool _hidden = widget.secret;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      keyboardType: widget.digits ? TextInputType.number : widget.type,
      inputFormatters: [if (widget.digits) FilteringTextInputFormatter.digitsOnly, if (widget.digits) LengthLimitingTextInputFormatter(6)],
      textCapitalization: widget.caps,
      autofillHints: widget.autofill,
      minLines: widget.lines,
      maxLines: widget.lines,
      textInputAction: widget.lines > 1 ? TextInputAction.newline : TextInputAction.next,
      style: T.body,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (v) => widget.validator?.call(v?.trim() ?? ''),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        helperMaxLines: 3,
        helperStyle: T.small,
        alignLabelWithHint: true,
        suffixText: widget.suffix,
        suffixIcon: widget.secret
            ? IconButton(
                tooltip: _hidden ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Ico.eyeOutline : Ico.eyeOffOutline, color: C.gris),
              )
            : null,
      ),
    ),
  );
}

String? needText(String v) => v.isEmpty ? 'Remplissez ce champ.' : null;
String? needPhone(String v) => RegExp(r'^\+?[0-9 ().-]{8,20}$').hasMatch(v) ? null : 'Entrez un numéro, par exemple +212 6 12 34 56 78.';
String? needMail(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v) ? null : 'Entrez une adresse e-mail valide.';
String? needPassword(String v) => v.length < 8 ? 'Au moins 8 caractères.' : null;

/// Changement d'espace (client, admin, confirmation) : fondu et léger zoom.
class SoftRoute<X> extends PageRouteBuilder<X> {
  SoftRoute(Widget page)
    : super(
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, a, _, child) {
          final c = CurvedAnimation(parent: a, curve: M.out);
          return FadeTransition(
            opacity: c,
            child: ScaleTransition(scale: Tween(begin: .97, end: 1.0).animate(c), child: child),
          );
        },
      );
}

/// Note en étoiles.
class Rating extends StatelessWidget {
  const Rating(this.value, {super.key, this.count, this.size = 16, this.color = C.encre});
  final double value;
  final int? count;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Ico.star, size: size, color: C.laiton),
      const SizedBox(width: 3),
      Text(
        value.toStringAsFixed(1).replaceAll('.', ','),
        style: T.label.copyWith(color: color, fontSize: 14.5, fontWeight: FontWeight.w500),
      ),
      if (count != null) Text('  ${plural(count!, 'avis', 'avis')}', style: T.small.copyWith(color: color.withValues(alpha: .75))),
    ],
  );
}
