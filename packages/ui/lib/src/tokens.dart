import 'package:flutter/painting.dart';

/// The constants of the seed themes, written by hand. Apps use them, so names
/// and values stay; some sizes differ from the web's (`SkeletonSpace.md` is 16,
/// `SkeletonTokens.spaceMd` is 12). New code takes `SkeletonPalette` and
/// `SkeletonTokens` from the generated `design_tokens.dart`.
abstract final class SkeletonColors {
  /// The seed of the Material 3 color scheme, light and dark.
  static const seed = Color(0xFF3F51B5);
}

abstract final class SkeletonSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class SkeletonRadius {
  static const sm = 4.0;
  static const md = 8.0;
  static const lg = 16.0;
}

abstract final class SkeletonFontSize {
  static const small = 12.0;
  static const body = 14.0;
  static const title = 20.0;
  static const headline = 28.0;
}
