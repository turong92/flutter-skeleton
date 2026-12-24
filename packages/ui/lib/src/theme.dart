import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'tokens.dart';

/// Light theme. The app follows the system setting with
/// `MaterialApp(theme: skeletonLightTheme(), darkTheme: skeletonDarkTheme())`.
ThemeData skeletonLightTheme() => _theme(Brightness.light);

ThemeData skeletonDarkTheme() => _theme(Brightness.dark);

/// The theme in the web's colors and sizes, for one palette:
/// `MaterialApp(theme: skeletonPaletteTheme(SkeletonPalette.light),
/// darkTheme: skeletonPaletteTheme(SkeletonPalette.dark))`. The palette travels
/// with the theme; a widget reads it with [skeletonPaletteOf].
ThemeData skeletonPaletteTheme(SkeletonPalette palette) {
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(SkeletonTokens.buttonRadius),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: skeletonColorScheme(palette),
    scaffoldBackgroundColor: palette.bg,
    extensions: [palette],
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: SkeletonTokens.fontSizeTitle,
        height: SkeletonTokens.lineHeightTight,
      ),
      titleLarge: TextStyle(
        fontSize: SkeletonTokens.fontSizeHeading,
        height: SkeletonTokens.lineHeightSnug,
      ),
      titleMedium: TextStyle(
        fontSize: SkeletonTokens.fontSizeSubheading,
        height: SkeletonTokens.lineHeightSnug,
      ),
      bodyMedium: TextStyle(
        fontSize: SkeletonTokens.fontSizeBody,
        height: SkeletonTokens.lineHeightNormal,
      ),
      bodySmall: TextStyle(
        fontSize: SkeletonTokens.fontSizeSmall,
        height: SkeletonTokens.lineHeightNormal,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkeletonTokens.fieldRadius),
      ),
    ),
    // Bordered for the same reason as in the seed theme below.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: buttonShape,
        side: BorderSide(color: palette.buttonGhostBorder),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.buttonPrimaryBg,
        foregroundColor: palette.buttonPrimaryFg,
        shape: buttonShape,
        minimumSize: const Size(0, SkeletonTokens.buttonHeightTouch),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.text,
        side: BorderSide(color: palette.buttonGhostBorder),
        shape: buttonShape,
        minimumSize: const Size(0, SkeletonTokens.buttonHeightTouch),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.overlayBg,
      barrierColor: palette.overlayScrim,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SkeletonTokens.overlayRadius),
        side: BorderSide(color: palette.overlayBorder),
      ),
    ),
  );
}

/// The Material roles filled from a palette, so Material widgets match the web.
ColorScheme skeletonColorScheme(SkeletonPalette palette) => ColorScheme(
  brightness: palette.brightness,
  primary: palette.teal,
  onPrimary: palette.surface,
  primaryContainer: palette.tealSoft,
  onPrimaryContainer: palette.textStrong,
  secondary: palette.textMuted,
  onSecondary: palette.surface,
  secondaryContainer: palette.tealSoft,
  onSecondaryContainer: palette.textStrong,
  tertiary: palette.amber,
  onTertiary: palette.surface,
  tertiaryContainer: palette.amberSoft,
  onTertiaryContainer: palette.textStrong,
  error: palette.red,
  onError: palette.surface,
  errorContainer: palette.redSoft,
  onErrorContainer: palette.textStrong,
  surface: palette.surface,
  onSurface: palette.text,
  onSurfaceVariant: palette.textMuted,
  surfaceDim: palette.surfaceSunken,
  surfaceBright: palette.surface,
  // Cards, menus and dialogs all sit on the one surface color, as on the web.
  surfaceContainerLowest: palette.surface,
  surfaceContainerLow: palette.surface,
  surfaceContainer: palette.surface,
  surfaceContainerHigh: palette.surface,
  surfaceContainerHighest: palette.surfaceMuted,
  surfaceTint: Colors.transparent,
  outline: palette.borderField,
  outlineVariant: palette.border,
  inverseSurface: palette.inverse,
  onInverseSurface: palette.onInverse,
  inversePrimary: palette.onInverse,
);

/// The palette of the theme around [context]. A theme without one (the seed
/// themes above) gets the default palette of its brightness.
SkeletonPalette skeletonPaletteOf(BuildContext context) {
  final theme = Theme.of(context);
  return theme.extension<SkeletonPalette>() ??
      (theme.brightness == Brightness.dark
          ? SkeletonPalette.dark
          : SkeletonPalette.light);
}

ThemeData _theme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: SkeletonColors.seed,
    brightness: brightness,
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(SkeletonRadius.md),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(SkeletonRadius.md),
      ),
    ),
    // Buttons Flutter draws itself (time/date picker OK and Cancel) are
    // TextButtons; give them a border so they read as pressable at rest.
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: shape,
        side: BorderSide(color: scheme.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        // Height only: an infinite minimum width breaks a button inside a
        // Row. A full-width button says so where it is placed.
        minimumSize: const Size(0, 48),
      ),
    ),
    // The same corners as the filled button it stands next to.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: shape),
    ),
  );
}
