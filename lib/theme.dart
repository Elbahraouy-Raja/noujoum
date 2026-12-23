import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Couleurs : prune des teintureries de Marrakech, laiton des lanternes, blanc.
class C {
  static const accent = Color(0xFF57203F);
  static const accentFonce = Color(0xFF341027);
  static const accentDoux = Color(0xFFD9B8C9);
  static const accentPale = Color(0xFFF6ECF1);
  static const laiton = Color(0xFFC0904A);
  static const laitonPale = Color(0xFFF7EFE2);
  static const encre = Color(0xFF211A20);
  static const gris = Color(0xFF6E656C);
  static const ligne = Color(0xFFEAE4E8);
  static const nappe = Color(0xFFF7F4F6);
  static const fond = Color(0xFFFFFFFF);
  static const blanc = Color(0xFFFFFFFF);
  static const vert = Color(0xFF1F7A5A);
  static const vertPale = Color(0xFFE5F2EC);
  static const rouge = Color(0xFFC2362B);
  static const rougeFonce = Color(0xFF93231B);
  static const rougePale = Color(0xFFFBEAE8);
  static const ambre = Color(0xFFB7791F);
  static const ambrePale = Color(0xFFFCF1DE);
}

/// Typographie : Fraunces pour les titres et les prix, DM Sans pour le reste.
class T {
  static const _t = 'Fraunces';
  static const _f = 'DMSans';
  static const hero = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 36, height: 1.1, letterSpacing: -.8, color: C.encre);
  static const h1 = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 30, height: 1.15, letterSpacing: -.6, color: C.encre);
  static const h2 = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 22, height: 1.2, letterSpacing: -.3, color: C.encre);
  static const h3 = TextStyle(fontFamily: _f, fontWeight: FontWeight.w700, fontSize: 17, height: 1.25, letterSpacing: -.2, color: C.encre);
  static const price = TextStyle(fontFamily: _t, fontWeight: FontWeight.w600, fontSize: 20, height: 1.2, color: C.accent);
  static const body = TextStyle(fontFamily: _f, fontSize: 16, height: 1.45, color: C.encre);
  static const strong = TextStyle(fontFamily: _f, fontSize: 16, height: 1.3, fontWeight: FontWeight.w600, color: C.encre);
  static const small = TextStyle(fontFamily: _f, fontSize: 14, height: 1.4, color: C.gris);
  static const label = TextStyle(fontFamily: _f, fontSize: 14.5, height: 1.2, fontWeight: FontWeight.w600, color: C.encre);
}

/// Carte blanche avec une ombre douce.
BoxDecoration cardBox([double radius = 20]) => BoxDecoration(
  color: C.blanc,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: C.ligne),
  boxShadow: const [BoxShadow(color: Color(0x0F341027), blurRadius: 18, offset: Offset(0, 6))],
);

/// Rythme commun des animations.
class M {
  static const fast = Duration(milliseconds: 180);
  static const mid = Duration(milliseconds: 380);
  static const slow = Duration(milliseconds: 700);
  static const out = Curves.easeOutCubic;
  static const spring = Cubic(.2, 1.15, .35, 1);
}

const overlayOnDark = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
);
const overlayOnLight = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
);

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: C.accent,
    onPrimary: C.blanc,
    primaryContainer: C.accentPale,
    onPrimaryContainer: C.encre,
    secondary: C.encre,
    onSecondary: C.blanc,
    error: C.rouge,
    onError: C.blanc,
    surface: C.fond,
    onSurface: C.encre,
    onSurfaceVariant: C.gris,
    outline: C.ligne,
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.fond,
    fontFamily: 'DMSans',
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(bodyLarge: T.body, bodyMedium: T.body, titleMedium: T.strong),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.blanc,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      labelStyle: T.body.copyWith(color: C.gris),
      floatingLabelStyle: T.label.copyWith(color: C.accent),
      errorStyle: T.small.copyWith(color: C.rouge),
      errorMaxLines: 3,
      border: border(C.ligne),
      enabledBorder: border(const Color(0xFFCBBFC7)),
      focusedBorder: border(C.accent, 2),
      errorBorder: border(C.rouge),
      focusedErrorBorder: border(C.rouge, 2),
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: C.accent, selectionHandleColor: C.accent),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.transparent, elevation: 0),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder(backgroundColor: C.fond)}),
  );
}
