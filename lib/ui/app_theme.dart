import 'package:flutter/material.dart';

/// Cosmetic surface roles only. Experimental geometry stays in core/tokens.dart.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    this.ground = const Color(0xfffffbf3),
    this.raised = Colors.white,
    this.ink = const Color(0xff22231f),
    this.secondaryInk = const Color(0xff62645e),
    this.rule = const Color(0xffe9e6dd),
    this.accent = const Color(0xffffcd38),
    this.control = const Color(0xfffff0bc),
    this.success = const Color(0xff34785a),
  });

  final Color ground, raised, ink, secondaryInk, rule, accent, control, success;

  @override
  AppPalette copyWith({
    Color? ground,
    Color? raised,
    Color? ink,
    Color? secondaryInk,
    Color? rule,
    Color? accent,
    Color? control,
    Color? success,
  }) => AppPalette(
    ground: ground ?? this.ground,
    raised: raised ?? this.raised,
    ink: ink ?? this.ink,
    secondaryInk: secondaryInk ?? this.secondaryInk,
    rule: rule ?? this.rule,
    accent: accent ?? this.accent,
    control: control ?? this.control,
    success: success ?? this.success,
  );

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      ground: Color.lerp(ground, other.ground, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      secondaryInk: Color.lerp(secondaryInk, other.secondaryInk, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      control: Color.lerp(control, other.control, t)!,
      success: Color.lerp(success, other.success, t)!,
    );
  }
}

abstract final class AppTheme {
  static ThemeData light({bool highContrast = false}) {
    const golden = AppPalette();
    final palette = highContrast
        ? golden.copyWith(
            ground: golden.raised,
            secondaryInk: golden.ink,
            rule: golden.ink,
          )
        : golden;
    final colors = ColorScheme.fromSeed(seedColor: palette.accent).copyWith(
      primary: palette.accent,
      onPrimary: palette.ink,
      primaryContainer: palette.control,
      onPrimaryContainer: palette.ink,
      secondary: palette.ink,
      onSecondary: Colors.white,
      surface: palette.raised,
      surfaceContainerLowest: palette.raised,
      surfaceContainerLow: palette.raised,
      surfaceContainer: palette.control,
      surfaceContainerHigh: palette.control,
      onSurface: palette.ink,
      onSurfaceVariant: palette.secondaryInk,
      onInverseSurface: Colors.white,
      outline: palette.secondaryInk,
      outlineVariant: palette.rule,
      surfaceTint: Colors.transparent,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(16)),
      borderSide: BorderSide(color: palette.rule, width: highContrast ? 2 : 1),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: palette.ground,
      extensions: [palette],
      // Use the offline system font; mode and system scaling compose separately.
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -.6,
          color: palette.ink,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -.4,
          color: palette.ink,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: palette.ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: palette.ink,
        ),
        bodyMedium: TextStyle(fontSize: 16, height: 1.4, color: palette.ink),
        bodySmall: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: palette.secondaryInk,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: palette.ink,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.rule,
        thickness: highContrast ? 2 : 1,
      ),
      iconTheme: IconThemeData(color: palette.ink),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.ink,
        selectionColor: palette.control,
        selectionHandleColor: palette.ink,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: palette.ink),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: palette.ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: inputBorder,
        enabledBorder: inputBorder,
        labelStyle: TextStyle(color: palette.secondaryInk),
        floatingLabelStyle: TextStyle(color: palette.ink),
        prefixIconColor: palette.secondaryInk,
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          borderSide: BorderSide(color: palette.ink, width: 2),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.ink,
        contentTextStyle: TextStyle(color: palette.raised),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
