import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// The web's button variants. [primary] is the one main action of a section,
/// [danger] destroys something, [link] reads as a link inside text.
enum ButtonVariant { primary, secondary, ghost, danger, link }

enum ButtonSize { sm, md, lg }

/// A button with the web's variants and sizes on top of the Material ones, so
/// an app gives it its own shape and colors through `filledButtonTheme`
/// (primary, secondary, danger), `outlinedButtonTheme` (ghost) and
/// `textButtonTheme` (link).
///
/// It is as wide as its label; the place it is put in stretches it. Every size
/// can be pressed on at least 44.
class Button extends StatelessWidget {
  const Button({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.md,
    this.icon,
    this.loading = false,
    this.loadingLabel = 'Loading',
    this.autofocus = false,
  });

  final String label;

  /// Null = disabled.
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final ButtonSize size;

  /// Before the label.
  final Widget? icon;

  /// The work of this button runs: it cannot be pressed and keeps its width.
  final bool loading;

  /// What a screen reader adds to [label] while [loading].
  final String loadingLabel;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Without a palette the scheme decides, so the button is not in the colors
    // of another design.
    final palette = theme.extension<SkeletonPalette>();
    final scheme = theme.colorScheme;
    final themed = switch (variant) {
      ButtonVariant.ghost => OutlinedButtonTheme.of(context).style,
      ButtonVariant.link => TextButtonTheme.of(context).style,
      _ => FilledButtonTheme.of(context).style,
    };
    final themedMin = themed?.minimumSize?.resolve(const {});
    final style =
        switch (variant) {
          ButtonVariant.primary || ButtonVariant.ghost => const ButtonStyle(),
          ButtonVariant.secondary => FilledButton.styleFrom(
            backgroundColor:
                palette?.buttonSecondaryBg ?? scheme.surfaceContainerHighest,
            foregroundColor: scheme.onSurface,
            side: BorderSide(
              color: palette?.buttonSecondaryBorder ?? scheme.outlineVariant,
            ),
          ),
          ButtonVariant.danger => FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          // The border the theme gives text buttons is for Flutter's own
          // dialogs; a link has its underline.
          ButtonVariant.link => TextButton.styleFrom(side: BorderSide.none),
        }.copyWith(
          minimumSize: WidgetStatePropertyAll(
            Size(
              // 64 is Material's own.
              themedMin?.width ?? 64,
              math.max(
                themedMin?.height ?? 0,
                size == ButtonSize.lg ? 52 : SkeletonTokens.buttonHeightTouch,
              ),
            ),
          ),
          // md has the padding of the theme.
          padding: switch (size) {
            ButtonSize.sm => const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: SkeletonTokens.spaceMd),
            ),
            ButtonSize.md => null,
            ButtonSize.lg => const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: SkeletonTokens.spaceXl),
            ),
          },
        );
    final child = _Face(
      label: label,
      labelStyle: TextStyle(
        fontSize: size == ButtonSize.sm ? SkeletonTokens.fontSizeSmall : null,
        decoration: variant == ButtonVariant.link
            ? TextDecoration.underline
            : null,
      ),
      icon: icon,
      loadingLabel: loading ? loadingLabel : null,
    );
    final press = loading ? null : onPressed;
    return switch (variant) {
      ButtonVariant.ghost => OutlinedButton(
        onPressed: press,
        style: style,
        autofocus: autofocus,
        child: child,
      ),
      ButtonVariant.link => TextButton(
        onPressed: press,
        style: style,
        autofocus: autofocus,
        child: child,
      ),
      _ => FilledButton(
        onPressed: press,
        style: style,
        autofocus: autofocus,
        child: child,
      ),
    };
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.label,
    required this.labelStyle,
    required this.icon,
    required this.loadingLabel,
  });

  final String label;
  final TextStyle labelStyle;
  final Widget? icon;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center, style: labelStyle);
    final face = icon == null
        ? text
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon!,
              const SizedBox(width: SkeletonTokens.spaceSm),
              Flexible(child: text),
            ],
          );
    if (loadingLabel == null) return face;
    // The label stays laid out (and read out) under the spinner: that is what
    // keeps the width.
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0, alwaysIncludeSemantics: true, child: face),
        Semantics(
          label: loadingLabel,
          child: ExcludeSemantics(
            child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                // The color of a disabled label is too weak to see it turn.
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
