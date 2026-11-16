import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Transition de page standard, supprimée quand la personne a demandé de
/// réduire les animations (réglage système, `MediaQuery.disableAnimations`).
class MotionAwareTransitions extends PageTransitionsBuilder {
  const MotionAwareTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return const ZoomPageTransitionsBuilder().buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// Jetons Ganho (design-system/tokens/tokens.css et prototype_mobile).
class GnPalette {
  const GnPalette._();
  static const violet = Color(0xFF5B2BB8);
  static const indigo = Color(0xFF2B33C9);
  static const blue = Color(0xFF0A66E8);
  static const teal = Color(0xFF0F8B6D);
  static const green = Color(0xFF3F9A1A);
  static const yellow = Color(0xFFFFBE05);
  static const orange = Color(0xFFF66100);
  static const red = Color(0xFFE8381A);
  static const ink = Color(0xFF0B0B14);
  static const ink2 = Color(0xFF17132B);
  static const sos = Color(0xFFC8200E);
  static const spectrum = [
    violet,
    indigo,
    blue,
    teal,
    green,
    yellow,
    orange,
    red,
  ];
}

/// Couleurs sémantiques supplémentaires (clair / nuit).
@immutable
class GnColors extends ThemeExtension<GnColors> {
  const GnColors({
    required this.bg2,
    required this.border,
    required this.border2,
    required this.muted,
    required this.placeholder,
    required this.input,
    required this.chip,
    required this.navBg,
    required this.navFg,
    required this.navActiveBg,
    required this.navActiveFg,
    required this.danger,
    required this.ok,
  });

  final Color bg2;
  final Color border;
  final Color border2;
  final Color muted;
  final Color placeholder;
  final Color input;
  final Color chip;
  final Color navBg;
  final Color navFg;
  final Color navActiveBg;
  final Color navActiveFg;
  final Color danger;
  final Color ok;

  static const light = GnColors(
    bg2: Color(0xFFF8F1FF),
    border: Color(0xFFE6DFF0),
    border2: Color(0xFFD8CDEB),
    muted: Color(0xFF55506B),
    placeholder: Color(0xFF6B6683),
    input: Color(0xFFF8F1FF),
    chip: Color(0xFFE6E9FF),
    navBg: GnPalette.ink,
    navFg: Color(0xFFB9B4D0),
    navActiveBg: Colors.white,
    navActiveFg: GnPalette.ink,
    danger: Color(0xFFC8200E),
    ok: Color(0xFF17703A),
  );

  static const dark = GnColors(
    bg2: Color(0xFF0B0B14),
    border: Color(0xFF2B2745),
    border2: Color(0xFF3A3560),
    muted: Color(0xFFB9B4D0),
    placeholder: Color(0xFF8B86A8),
    input: Color(0xFF0F0D1E),
    chip: Color(0xFF2A2347),
    navBg: Color(0xFF241F3D),
    navFg: Color(0xFFB9B4D0),
    navActiveBg: Color(0xFF8FA2FF),
    navActiveFg: GnPalette.ink,
    danger: Color(0xFFFF6B5C),
    ok: Color(0xFF58D68D),
  );

  @override
  GnColors copyWith() => this;

  @override
  GnColors lerp(ThemeExtension<GnColors>? other, double t) =>
      t < 0.5 ? this : (other as GnColors? ?? this);
}

extension GnTheme on BuildContext {
  GnColors get gn => Theme.of(this).extension<GnColors>()!;
  TextTheme get tt => Theme.of(this).textTheme;
  ColorScheme get cs => Theme.of(this).colorScheme;
}

const _head = 'Montserrat';

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final gn = dark ? GnColors.dark : GnColors.light;
  final text = dark ? const Color(0xFFF2EFFA) : GnPalette.ink2;
  final primary = dark ? const Color(0xFF8FA2FF) : GnPalette.indigo;
  final bg = dark ? const Color(0xFF171428) : Colors.white;
  final scheme = ColorScheme(
    brightness: b,
    primary: primary,
    onPrimary: dark ? GnPalette.ink : Colors.white,
    secondary: dark ? const Color(0xFFB79CFF) : GnPalette.violet,
    onSecondary: dark ? GnPalette.ink : Colors.white,
    error: gn.danger,
    onError: dark ? GnPalette.ink : Colors.white,
    surface: bg,
    onSurface: text,
    onSurfaceVariant: gn.muted,
    outline: gn.border2,
    outlineVariant: gn.border,
    surfaceContainerHighest: gn.bg2,
    surfaceContainerHigh: gn.bg2,
    surfaceContainer: gn.bg2,
    surfaceContainerLow: gn.bg2,
    primaryContainer: gn.chip,
    onPrimaryContainer: text,
  );

  TextStyle body(double size, {FontWeight w = FontWeight.w400, Color? c}) =>
      TextStyle(fontSize: size, height: 1.5, fontWeight: w, color: c ?? text);
  TextStyle head(double size, {FontWeight w = FontWeight.w800}) => TextStyle(
    fontFamily: _head,
    fontSize: size,
    height: 1.2,
    fontWeight: w,
    color: text,
  );

  final base = ThemeData(
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: MotionAwareTransitions(),
        TargetPlatform.iOS: MotionAwareTransitions(),
        TargetPlatform.fuchsia: MotionAwareTransitions(),
        TargetPlatform.linux: MotionAwareTransitions(),
        TargetPlatform.macOS: MotionAwareTransitions(),
        TargetPlatform.windows: MotionAwareTransitions(),
      },
    ),
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    fontFamily: null,
    extensions: [gn],
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      displaySmall: head(28),
      headlineMedium: head(24),
      headlineSmall: head(20),
      titleLarge: head(18),
      titleMedium: head(16, w: FontWeight.w700),
      titleSmall: head(14, w: FontWeight.w700),
      bodyLarge: body(16),
      bodyMedium: body(15),
      bodySmall: body(13, c: gn.muted),
      labelLarge: body(15, w: FontWeight.w700),
      labelMedium: body(13, w: FontWeight.w600),
      labelSmall: body(12, w: FontWeight.w600, c: gn.muted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: head(18),
      systemOverlayStyle: dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    dividerTheme: DividerThemeData(color: gn.border, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: const StadiumBorder(),
        textStyle: body(15, w: FontWeight.w700),
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: const StadiumBorder(),
        side: BorderSide(color: gn.border2, width: 1.5),
        foregroundColor: text,
        textStyle: body(15, w: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: primary,
        textStyle: body(15, w: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: gn.input,
      hintStyle: body(15, c: gn.placeholder),
      labelStyle: body(15, c: gn.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gn.border2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gn.border2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primary, width: 2.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gn.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: gn.danger, width: 2.5),
      ),
      errorStyle: body(13, w: FontWeight.w600, c: gn.danger),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: gn.chip,
      selectedColor: dark ? const Color(0xFF8FA2FF) : GnPalette.ink,
      labelStyle: WidgetStateTextStyle.resolveWith(
        (states) => body(
          14,
          w: FontWeight.w600,
          c: states.contains(WidgetState.selected)
              ? (dark ? GnPalette.ink : Colors.white)
              : text,
        ),
      ),
      secondaryLabelStyle: body(
        14,
        w: FontWeight.w700,
        c: dark ? GnPalette.ink : Colors.white,
      ),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF2A2347) : GnPalette.ink,
      contentTextStyle: body(14, c: Colors.white),
      actionTextColor: const Color(0xFFFFD866),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: head(18),
      contentTextStyle: body(15),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
    listTileTheme: ListTileThemeData(
      iconColor: text,
      textColor: text,
      minVerticalPadding: 10,
    ),
    focusColor: primary.withValues(alpha: 0.2),
  );
}
