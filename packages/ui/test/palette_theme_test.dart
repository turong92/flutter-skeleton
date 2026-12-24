import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

Future<SkeletonPalette> _paletteUnder(
  WidgetTester tester,
  ThemeData theme,
) async {
  late SkeletonPalette found;
  await tester.pumpWidget(
    Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          found = skeletonPaletteOf(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return found;
}

void main() {
  for (final (name, palette) in [
    ('light', SkeletonPalette.light),
    ('dark', SkeletonPalette.dark),
  ]) {
    test('the $name palette makes a theme in the web colors', () {
      final theme = skeletonPaletteTheme(palette);

      expect(theme.brightness, palette.brightness);
      expect(theme.colorScheme.primary, palette.teal);
      expect(theme.colorScheme.surface, palette.surface);
      expect(theme.scaffoldBackgroundColor, palette.bg);
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve({}),
        palette.buttonPrimaryBg,
      );
      // A disabled button must not look like one that works.
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve({
          WidgetState.disabled,
        }),
        isNot(palette.buttonPrimaryBg),
      );
    });

    test('letters are readable on every $name ground of the scheme', () {
      final s = skeletonColorScheme(palette);
      final pairs = {
        'primary': (s.onPrimary, s.primary),
        'primaryContainer': (s.onPrimaryContainer, s.primaryContainer),
        'secondary': (s.onSecondary, s.secondary),
        'secondaryContainer': (s.onSecondaryContainer, s.secondaryContainer),
        'tertiary': (s.onTertiary, s.tertiary),
        'tertiaryContainer': (s.onTertiaryContainer, s.tertiaryContainer),
        'error': (s.onError, s.error),
        'errorContainer': (s.onErrorContainer, s.errorContainer),
        'surface': (s.onSurface, s.surface),
        'surfaceContainerHighest': (
          s.onSurfaceVariant,
          s.surfaceContainerHighest,
        ),
        'inverseSurface': (s.onInverseSurface, s.inverseSurface),
        'inversePrimary': (s.inversePrimary, s.inverseSurface),
      };
      pairs.forEach((ground, pair) {
        expect(
          _contrast(pair.$1, pair.$2),
          greaterThanOrEqualTo(4.5),
          reason: ground,
        );
      });
    });
  }

  testWidgets('a widget finds the palette the app gave its theme', (
    tester,
  ) async {
    final brand = SkeletonPalette.light.copyWith(teal: const Color(0xFF884400));

    final found = await _paletteUnder(tester, skeletonPaletteTheme(brand));

    expect(found.teal, const Color(0xFF884400));
    expect(found.text, SkeletonPalette.light.text);
  });

  testWidgets('under a theme without a palette the brightness decides', (
    tester,
  ) async {
    expect(
      await _paletteUnder(tester, skeletonLightTheme()),
      SkeletonPalette.light,
    );
    expect(
      await _paletteUnder(tester, skeletonDarkTheme()),
      SkeletonPalette.dark,
    );
  });

  test('switching themes blends the palettes', () {
    final half = SkeletonPalette.light.lerp(SkeletonPalette.dark, 0.5);

    expect(
      half.bg,
      Color.lerp(SkeletonPalette.light.bg, SkeletonPalette.dark.bg, 0.5),
    );
    expect(
      SkeletonPalette.light.lerp(SkeletonPalette.dark, 1).brightness,
      Brightness.dark,
    );
  });

  test('the constants apps already use keep their values', () {
    expect(SkeletonColors.seed, const Color(0xFF3F51B5));
    expect(
      [
        SkeletonSpace.xs,
        SkeletonSpace.sm,
        SkeletonSpace.md,
        SkeletonSpace.lg,
        SkeletonSpace.xl,
      ],
      [4, 8, 16, 24, 32],
    );
    expect(
      [SkeletonRadius.sm, SkeletonRadius.md, SkeletonRadius.lg],
      [4, 8, 16],
    );
    expect(
      [
        SkeletonFontSize.small,
        SkeletonFontSize.body,
        SkeletonFontSize.title,
        SkeletonFontSize.headline,
      ],
      [12, 14, 20, 28],
    );
    expect(
      skeletonLightTheme().colorScheme,
      ColorScheme.fromSeed(seedColor: SkeletonColors.seed),
    );
  });
}
