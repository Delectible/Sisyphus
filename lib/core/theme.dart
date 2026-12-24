import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'page_change.dart';

/// Colours of the painted vase: bone and black glaze, terracotta, a little
/// olive and one gold. Light is black-figure on bone; dark is the
/// reverse, bone and terracotta on black.
class Palette {
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color raised;
  final Color ink;
  final Color muted;
  final Color line;
  final Color terracotta;
  final Color olive;
  final Color aegean;
  final Color gold;

  const Palette._({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.raised,
    required this.ink,
    required this.muted,
    required this.line,
    required this.terracotta,
    required this.olive,
    required this.aegean,
    required this.gold,
  });

  static const light = Palette._(
    brightness: Brightness.light,
    background: Color(0xFFF2E8D6),
    surface: Color(0xFFF7F0E3),
    raised: Color(0xFFFBF7EF),
    ink: Color(0xFF1D1613),
    muted: Color(0xFF7A6A5B),
    line: Color(0xFFD8C7AA),
    terracotta: Color(0xFFB4532F),
    olive: Color(0xFF5F6E3F),
    aegean: Color(0xFF2E5B7A),
    gold: Color(0xFFB4832C),
  );

  static const dark = Palette._(
    brightness: Brightness.dark,
    background: Color(0xFF140F0E),
    surface: Color(0xFF1D1614),
    raised: Color(0xFF261D1A),
    ink: Color(0xFFEFE2C8),
    muted: Color(0xFFA6937E),
    line: Color(0xFF3B2E27),
    terracotta: Color(0xFFD5704A),
    olive: Color(0xFFA2B27E),
    aegean: Color(0xFF7FA9C6),
    gold: Color(0xFFDDAE52),
  );

  static Palette of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Display type is Cinzel (inscriptional capitals); body text is Jost.
class Type {
  static const display = 'Cinzel';
  static const body = 'Jost';

  static TextStyle title(Color c, {double size = 28, FontWeight weight = FontWeight.w600}) => TextStyle(
    fontFamily: display,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: size * 0.16,
    color: c,
    height: 1.1,
  );

  static TextStyle label(Color c, {double size = 12, FontWeight weight = FontWeight.w600}) => TextStyle(
    fontFamily: display,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: size * 0.22,
    color: c,
  );

  static TextStyle text(Color c, {double size = 15, FontWeight weight = FontWeight.w400}) =>
      TextStyle(fontFamily: body, fontSize: size, fontWeight: weight, color: c, height: 1.35);

  static TextStyle number(Color c, {double size = 28, FontWeight weight = FontWeight.w500}) => TextStyle(
    fontFamily: body,
    fontSize: size,
    fontWeight: weight,
    color: c,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

ThemeData buildTheme(Palette p) {
  final scheme = ColorScheme.fromSeed(seedColor: p.terracotta, brightness: p.brightness).copyWith(
    primary: p.terracotta,
    surface: p.surface,
    onSurface: p.ink,
    secondary: p.olive,
    // Selected segments and chips: the vase's black glaze, not a tint.
    secondaryContainer: p.ink,
    onSecondaryContainer: p.background,
    outline: p.line,
    surfaceContainerLow: p.surface,
    surfaceContainerHigh: p.raised,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    fontFamily: Type.body,
    splashFactory: InkSparkle.splashFactory,
    // iPhones keep their own page slide (and swipe back); in the browser and
    // on Android pages take turns, so no frame draws two of them.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final t in TargetPlatform.values)
          t: !kIsWeb && t == TargetPlatform.iOS
              ? const CupertinoPageTransitionsBuilder()
              : const PageChange(),
      },
    ),
    dividerColor: p.line,
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: Type.label(p.ink, size: 15),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.surface : p.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.terracotta : p.line,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titleTextStyle: Type.label(p.ink, size: 16),
      contentTextStyle: Type.text(p.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      dragHandleColor: p.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: Type.text(p.background),
      behavior: SnackBarBehavior.floating,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.terracotta,
        textStyle: Type.label(p.terracotta, size: 13),
      ),
    ),
  );
}
