# skeleton_ui

Design tokens, light and dark `ThemeData`, and the parts every app screen needs: button, confirm dialog, empty, error and loading states, settings rows, form page. No backend counterpart. Web counterparts: react-skeleton `tokens` · `theme` · `ui` (Flutter's `ThemeData` covers all three, so they are one package here).

| Export | Meaning |
|---|---|
| `SkeletonPalette.light` · `.dark` | The web's colors, generated. `copyWith` changes single colors. |
| `SkeletonTokens` | The web's spacing, radii, font sizes, line heights and part sizes, generated. |
| `skeletonPaletteTheme(palette)` | Material 3 theme in those colors and sizes. The palette travels with the theme. |
| `skeletonPaletteOf(context)` | The palette of the surrounding theme; without one, the default of its brightness. |
| `skeletonColorScheme(palette)` | Only the `ColorScheme`, for an app that builds its own `ThemeData`. |
| `skeletonLightTheme()` · `skeletonDarkTheme()` | Material 3 themes from one seed color. `MaterialApp(theme:, darkTheme:)` follows the system setting; there is no stored theme switch. |
| `SkeletonColors.seed` · `SkeletonSpace` · `SkeletonRadius` · `SkeletonFontSize` | Hand-written constants of the seed themes. Some sizes differ from the web's: `SkeletonSpace.md` is 16, `SkeletonTokens.spaceMd` is 12. |
| `LoadingView` | Centered spinner. |
| `ErrorView(message:, onRetry:, retryLabel:, retrying:)` | Centered message and an optional retry button, busy while `retrying`. The caller picks other words when offline. |
| `EmptyState(title:, description:, icon:, action:)` | Nothing here yet, with one thing to do about it. |
| `LoadState(loading:, failed:, onRetry:, child:)` | Loading, failed or loaded. `child` is null until something was read; after that it always stays, and a failure is a strip above it. |
| `Button(label:, onPressed:, variant:, size:, icon:, loading:)` | `primary` · `secondary` · `ghost` · `danger` · `link`, `sm` · `md` · `lg`. Busy keeps the width and takes no press. Its width is up to the parent. |
| `showConfirmDialog(context, title:, tone:, onConfirm:)` | `true` when confirmed. While `onConfirm` runs nothing can be pressed or dismissed; what it throws reaches the caller, also after the app left the page. |
| `SettingsGroup` · `SettingsRow` · `SwitchRow` | A titled group; a row that opens something, shows a value or is `danger`; a switch row. |
| `FormPage(title:, children:, bottom:)` | A scrolling form; `bottom` stays above the keyboard. |

Texts are parameters with English defaults (`Retry`, `Loading`, `Confirm`, `Cancel`); the package translates nothing. An app changes the look in its theme: `filledButtonTheme`, `outlinedButtonTheme`, `textButtonTheme`, `dialogTheme`, `listTileTheme`, and the palette. With Riverpod: `LoadState(loading: v.isLoading, failed: v.hasError, onRetry: ..., child: v.hasValue ? Page(v.requireValue) : null)`; for a provider that outlives a sign-out, `child` must also be null while `v.isReloading` or `v.hasError`, or the next account sees the value of the one before.

## The generated tokens

`lib/src/design_tokens.dart` comes from `packages/tokens/tokens.json` of react-skeleton and is committed, so this repo builds without the web repo. Do not edit it by hand. After a change of the json, in the web repo:

```bash
pnpm tokens --dart <absolute path>/packages/ui/lib/src/design_tokens.dart
pnpm tokens:check --dart <the same path>   # compares only, exit 1 when it drifted
```

A name is the web variable in camelCase (`--text-strong` is `textStrong`). What only CSS can use (shadows, font stacks, backdrop filters) is listed at the end of the file; the README of the web's `tokens` package gives the reasons. The json has no motion or font weight yet. `theme.dart` uses names of the skeleton's json, so a project keeps those names and changes their values.

**An app without a web repo** changes a few colors in its own code: `skeletonPaletteTheme(SkeletonPalette.light.copyWith(teal: brand, choiceSelectedBorder: brand))`. `copyWith` changes only what it names; `progressFill`, for example, stays the old teal. For a whole new look, clone react-skeleton once, edit its `tokens.json` (there one value reaches everything that refers to it), run the command above against the app and commit the result; keep the edited json in the app's repo for the next time.

Not here: parts beyond the ones above (use Material's), motion, a theme switch that persists.

```bash
cd packages/ui && flutter test
```
