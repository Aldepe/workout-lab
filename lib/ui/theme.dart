import 'package:flutter/material.dart';

/// Design tokens and Material theme shared by workout-web and workout-lab (ADR-0023).
///
/// This file is copied verbatim into both repos (same criterion as ADR-0022):
/// a change here must be made in the other client too.
abstract final class Tokens {
  // Surfaces, from the page background up.
  static const background = Color(0xFF0A0A0A);
  static const surface = Color(0xFF121212);
  static const surfaceHigh = Color(0xFF1E1E1E);
  static const surfaceHighest = Color(0xFF292929);
  static const outline = Color(0xFF444444);

  // Text.
  static const text = Color(0xFFF9FAFB);
  static const textSecondary = Color(0xFFD1D1D1);
  static const textMuted = Color(0xFF888888);

  // Accent: active row, selection, focus, the current bar in a chart.
  static const accent = Color(0xFF3781FA);
  static const accentLight = Color(0xFF5DA5FD);
  static const accentContainer = Color(0xFF16264A);
  static const onAccentContainer = Color(0xFFB9D2FF);

  // Highlight: reserved for one thing per screen (a record, a streak).
  static const highlight = Color(0xFFF4530B);

  // States.
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  static const headingFont = 'DM Sans';
  static const bodyFont = 'Albert Sans';

  static const radiusCard = 16.0;
  static const radiusField = 10.0;

  /// Figures with equal width, so kg and ms don't shift when they change.
  static const tabular = [FontFeature.tabularFigures()];
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Tokens.accent,
    onPrimary: Colors.white,
    primaryContainer: Tokens.accentContainer,
    onPrimaryContainer: Tokens.onAccentContainer,
    secondary: Tokens.accentLight,
    onSecondary: Tokens.background,
    secondaryContainer: Tokens.accentContainer,
    onSecondaryContainer: Tokens.onAccentContainer,
    tertiary: Tokens.highlight,
    onTertiary: Colors.white,
    error: Tokens.danger,
    onError: Colors.white,
    errorContainer: Color(0xFF3B1414),
    onErrorContainer: Color(0xFFFFB4AB),
    surface: Tokens.background,
    onSurface: Tokens.text,
    onSurfaceVariant: Tokens.textMuted,
    surfaceContainerLowest: Tokens.background,
    surfaceContainerLow: Tokens.surface,
    surfaceContainer: Tokens.surface,
    surfaceContainerHigh: Tokens.surfaceHigh,
    surfaceContainerHighest: Tokens.surfaceHighest,
    outline: Tokens.outline,
    outlineVariant: Tokens.surfaceHighest,
    inverseSurface: Tokens.text,
    onInverseSurface: Tokens.background,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: Tokens.bodyFont,
    scaffoldBackgroundColor: Tokens.background,
  );

  TextStyle? heading(TextStyle? style, {FontWeight weight = FontWeight.w900}) =>
      style?.copyWith(fontFamily: Tokens.headingFont, fontWeight: weight, letterSpacing: -0.4);

  final text = base.textTheme;
  final textTheme = text.copyWith(
    displayLarge: heading(text.displayLarge),
    displayMedium: heading(text.displayMedium),
    displaySmall: heading(text.displaySmall),
    headlineLarge: heading(text.headlineLarge),
    headlineMedium: heading(text.headlineMedium),
    headlineSmall: heading(text.headlineSmall),
    titleLarge: heading(text.titleLarge, weight: FontWeight.w700),
    titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    bodyMedium: text.bodyMedium?.copyWith(color: Tokens.textSecondary),
    bodySmall: text.bodySmall?.copyWith(color: Tokens.textMuted),
    labelMedium: text.labelMedium?.copyWith(color: Tokens.textMuted),
  );

  const pill = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 16);
  const buttonText = TextStyle(fontWeight: FontWeight.w600, fontSize: 14);
  // Underline-style border (M3 "filled" field): the floating label stays inside the
  // fill instead of cutting a notch in an outline.
  final fieldBorder = UnderlineInputBorder(
    borderRadius: BorderRadius.circular(Tokens.radiusField),
    borderSide: BorderSide.none,
  );

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Tokens.background,
      foregroundColor: Tokens.text,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: heading(text.headlineSmall)?.copyWith(color: Tokens.text, fontSize: 24),
    ),
    // Primary action: solid white pill; secondary: outlined pill.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Tokens.text,
        foregroundColor: Tokens.background,
        disabledBackgroundColor: Tokens.surfaceHighest,
        shape: pill,
        padding: buttonPadding,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Tokens.text,
        side: const BorderSide(color: Tokens.outline),
        shape: pill,
        padding: buttonPadding,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Tokens.accentLight,
        shape: pill,
        textStyle: buttonText,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Tokens.text,
      foregroundColor: Tokens.background,
      shape: pill,
      elevation: 0,
      highlightElevation: 0,
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(side: BorderSide(color: Tokens.outline)),
      side: const BorderSide(color: Tokens.outline),
      backgroundColor: Colors.transparent,
      selectedColor: Tokens.accent,
      checkmarkColor: Colors.white,
      labelStyle: const TextStyle(color: Tokens.text, fontFamily: Tokens.bodyFont),
      secondaryLabelStyle: const TextStyle(color: Colors.white, fontFamily: Tokens.bodyFont),
      iconTheme: const IconThemeData(color: Tokens.textSecondary, size: 18),
    ),
    // Layers are told apart by tone, not by borders or shadows.
    cardTheme: CardThemeData(
      color: Tokens.surfaceHigh,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.radiusCard)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Tokens.surfaceHigh,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: Tokens.accent, width: 1.5),
      ),
      errorBorder: fieldBorder.copyWith(borderSide: const BorderSide(color: Tokens.danger)),
      focusedErrorBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: Tokens.danger, width: 1.5),
      ),
      labelStyle: const TextStyle(color: Tokens.textMuted),
      floatingLabelStyle: const TextStyle(color: Tokens.accentLight),
      hintStyle: const TextStyle(color: Tokens.textMuted),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Tokens.surface,
      indicatorColor: Tokens.accentContainer,
      selectedIconTheme: IconThemeData(color: Tokens.accentLight),
      unselectedIconTheme: IconThemeData(color: Tokens.textMuted),
      selectedLabelTextStyle: TextStyle(color: Tokens.text, fontWeight: FontWeight.w600),
      unselectedLabelTextStyle: TextStyle(color: Tokens.textMuted),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Tokens.surface,
      indicatorColor: Tokens.accentContainer,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? Tokens.accentLight : Tokens.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          color: states.contains(WidgetState.selected) ? Tokens.text : Tokens.textMuted,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      selectedColor: Tokens.text,
      selectedTileColor: Tokens.accentContainer,
      iconColor: Tokens.textMuted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: Tokens.surfaceHighest, space: 1),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Tokens.accent,
      inactiveTrackColor: Tokens.surfaceHighest,
      thumbColor: Tokens.text,
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Tokens.accent : Tokens.surfaceHighest,
      ),
      thumbColor: const WidgetStatePropertyAll(Tokens.text),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Tokens.accent),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: Tokens.surfaceHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: const TextStyle(color: Tokens.text, fontSize: 12),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Tokens.surfaceHighest,
      contentTextStyle: const TextStyle(color: Tokens.text, fontFamily: Tokens.bodyFont),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Tokens.surfaceHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Tokens.radiusCard)),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      shape: RoundedRectangleBorder(),
      collapsedShape: RoundedRectangleBorder(),
      iconColor: Tokens.textMuted,
      collapsedIconColor: Tokens.textMuted,
    ),
  );
}
