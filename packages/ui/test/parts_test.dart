import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

/// The smallest phone, with the largest letters.
const _small = Size(320, 568);

Future<void> _pump(
  WidgetTester tester,
  Widget body, {
  ThemeData? theme,
  Size size = const Size(400, 800),
  double textScale = 1,
  bool scaffold = true,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: theme ?? skeletonPaletteTheme(SkeletonPalette.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: scaffold ? Scaffold(body: body) : body,
    ),
  );
}

ButtonStyleButton _material(WidgetTester tester) =>
    tester.widget(find.bySubtype<ButtonStyleButton>());

void main() {
  group('Button', () {
    testWidgets('keeps its width while it is busy and cannot be pressed', (
      tester,
    ) async {
      var presses = 0;
      Widget button({required bool loading}) => Center(
        child: Button(
          label: 'Save',
          icon: const Icon(Icons.save),
          loading: loading,
          onPressed: () => presses++,
        ),
      );
      await _pump(tester, button(loading: false));
      final size = tester.getSize(find.byType(Button));
      await tester.tap(find.byType(Button));
      expect(presses, 1);

      await _pump(tester, button(loading: true));

      expect(tester.getSize(find.byType(Button)), size);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(Button));
      expect(presses, 1);
    });

    testWidgets('says its name and that it is busy to a screen reader', (
      tester,
    ) async {
      await _pump(
        tester,
        Center(
          child: Button(
            label: 'Save',
            loading: true,
            loadingLabel: 'Saving',
            onPressed: () {},
          ),
        ),
      );

      final node = tester.getSemantics(find.byType(Button));
      expect(node.label, contains('Save\n'));
      expect(node.label, contains('Saving'));
      expect(
        node,
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
      );
    });

    testWidgets('is at least 44 high in every variant and size', (
      tester,
    ) async {
      for (final theme in [
        skeletonLightTheme(),
        skeletonPaletteTheme(SkeletonPalette.dark),
      ]) {
        for (final variant in ButtonVariant.values) {
          for (final size in ButtonSize.values) {
            await _pump(
              tester,
              Center(
                child: Button(
                  label: 'Go',
                  variant: variant,
                  size: size,
                  onPressed: () {},
                ),
              ),
              theme: theme,
            );
            expect(
              tester
                  .getSize(
                    find.descendant(
                      of: find.bySubtype<ButtonStyleButton>(),
                      matching: find.byType(Material),
                    ),
                  )
                  .height,
              greaterThanOrEqualTo(size == ButtonSize.lg ? 52 : 44),
              reason: '$variant $size',
            );
          }
        }
      }
    });

    testWidgets('takes its shape and colors from the theme of the app', (
      tester,
    ) async {
      final base = skeletonLightTheme();
      await _pump(
        tester,
        Center(
          child: Button(label: 'Go', onPressed: () {}),
        ),
        theme: base.copyWith(
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.amber,
              shape: const StadiumBorder(),
            ),
          ),
        ),
      );

      final face = tester.widget<Material>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      );
      expect(face.color, Colors.amber);
      expect(face.shape, isA<StadiumBorder>());
    });

    testWidgets('danger is filled with the error color', (tester) async {
      await _pump(
        tester,
        Center(
          child: Button(
            label: 'Delete',
            variant: ButtonVariant.danger,
            onPressed: () {},
          ),
        ),
      );

      final style = _material(tester).style!;
      expect(style.backgroundColor!.resolve({}), SkeletonPalette.light.red);
      // A disabled one must not look like one that works.
      expect(
        style.backgroundColor!.resolve({WidgetState.disabled}),
        isNot(SkeletonPalette.light.red),
      );
    });

    testWidgets('a long label breaks instead of running out', (tester) async {
      for (final loading in [false, true]) {
        await _pump(
          tester,
          Center(
            child: Button(
              label: 'A label that is much longer than the screen is wide',
              icon: const Icon(Icons.save),
              loading: loading,
              onPressed: () {},
            ),
          ),
          size: _small,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('showConfirmDialog', () {
    late Future<bool> answer;

    Future<void> open(
      WidgetTester tester, {
      Future<void> Function()? onConfirm,
      Size size = const Size(400, 800),
      double textScale = 1,
    }) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => Button(
            label: 'Open',
            onPressed: () => answer = showConfirmDialog(
              context,
              title: 'Delete the post?',
              description: 'It cannot be brought back. ' * 4,
              confirmLabel: 'Delete',
              cancelLabel: 'Keep',
              onConfirm: onConfirm,
            ),
          ),
        ),
        size: size,
        textScale: textScale,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('answers true, false, and false when it is dismissed', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);

      await open(tester);
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);

      await open(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
    });

    testWidgets('runs the work once and cannot be left while it runs', (
      tester,
    ) async {
      var runs = 0;
      final work = Completer<void>();
      await open(
        tester,
        onConfirm: () {
          runs++;
          return work.future;
        },
      );

      await tester.tap(find.text('Delete'));
      // Before the frame that shows the spinner, too.
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.tap(find.text('Delete'), warnIfMissed: false);
      await tester.tap(find.text('Keep'));
      await tester.tapAt(const Offset(5, 5));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      expect(runs, 1);
      expect(find.text('Delete the post?'), findsOneWidget);

      work.complete();
      await tester.pumpAndSettle();
      expect(find.text('Delete the post?'), findsNothing);
      expect(await answer, isTrue);
    });

    testWidgets('gives the caller the error of the work', (tester) async {
      await open(tester, onConfirm: () async => throw StateError('no'));
      final failed = expectLater(answer, throwsStateError);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await failed;
      expect(find.text('Delete the post?'), findsNothing);
    });

    testWidgets('gives the answer of the work after the app left the page', (
      tester,
    ) async {
      for (final fails in [false, true]) {
        final work = Completer<void>();
        await open(tester, onConfirm: () => work.future);
        await tester.tap(find.text('Delete'));
        await tester.pump();
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const Text('Login')),
              (_) => false,
            );
        await tester.pumpAndSettle();
        expect(find.text('Delete the post?'), findsNothing);
        final answered = fails
            ? expectLater(answer, throwsStateError)
            : expectLater(answer, completion(isTrue));

        fails ? work.completeError(StateError('no')) : work.complete();
        await tester.pumpAndSettle();

        await answered;
        expect(find.text('Login'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('closes itself and not the page that opened above it', (
      tester,
    ) async {
      final work = Completer<void>();
      await open(tester, onConfirm: () => work.future);
      await tester.tap(find.text('Delete'));
      await tester.pump();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('A message')),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      work.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(await answer, isTrue);
      expect(find.text('A message'), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('Delete the post?'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('fits a small phone with large letters', (tester) async {
      await open(tester, size: _small, textScale: 2);

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await answer, isTrue);
    });
  });

  testWidgets('EmptyState shows its parts and fits a low place', (
    tester,
  ) async {
    await _pump(
      tester,
      SizedBox(
        height: 160,
        child: EmptyState(
          icon: const Icon(Icons.inbox_outlined),
          title: 'Nothing here yet',
          description: 'What you save is kept here.',
          action: Button(label: 'Write', onPressed: () {}),
        ),
      ),
      size: _small,
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('What you save is kept here.'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Nothing here yet')),
      isSemantics(isHeader: true),
    );
    await tester.scrollUntilVisible(find.text('Write'), 50);
  });

  group('ErrorView', () {
    testWidgets('its retry is busy while it runs', (tester) async {
      var retries = 0;
      await _pump(
        tester,
        ErrorView(
          message: 'Cannot load',
          onRetry: () => retries++,
          retrying: true,
        ),
      );
      await tester.tap(find.byType(Button));

      expect(retries, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('looks as it did before under the seed theme', (tester) async {
      await _pump(
        tester,
        ErrorView(message: 'Cannot load', onRetry: () {}),
        theme: skeletonLightTheme(),
      );
      final button = tester.getRect(find.byType(FilledButton));
      final message = tester.getRect(find.text('Cannot load'));
      final label = tester.renderObject<RenderBox>(find.text('Retry')).size;

      await _pump(
        tester,
        Center(
          child: FilledButton(onPressed: () {}, child: const Text('Retry')),
        ),
        theme: skeletonLightTheme(),
      );
      expect(button.size, tester.getSize(find.byType(FilledButton)));
      expect(label, tester.getSize(find.text('Retry')));
      expect(button.top - message.bottom, SkeletonSpace.md);
    });
  });

  group('LoadState', () {
    Widget state({
      bool loading = false,
      bool failed = false,
      VoidCallback? onRetry,
      Widget? child,
    }) => LoadState(
      loading: loading,
      failed: failed,
      message: 'Cannot load',
      onRetry: onRetry ?? () {},
      child: child,
    );

    testWidgets('waits, then fails, before there is anything to show', (
      tester,
    ) async {
      await _pump(tester, state(loading: true));
      expect(find.byType(LoadingView), findsOneWidget);

      var retries = 0;
      await _pump(tester, state(failed: true, onRetry: () => retries++));
      expect(find.byType(ErrorView), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);

      // A retry that runs keeps the words and makes the button busy.
      await _pump(tester, state(failed: true, loading: true));
      expect(find.text('Cannot load'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('an error leaves what was shown in place, and is told', (
      tester,
    ) async {
      var retries = 0;
      final list = ListView.builder(
        itemCount: 100,
        itemExtent: 50,
        itemBuilder: (_, i) => Text('Row $i'),
      );
      await _pump(tester, state(child: list));
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pump();
      expect(find.text('Row 20'), findsOneWidget);

      await _pump(
        tester,
        state(failed: true, child: list, onRetry: () => retries++),
      );

      expect(find.text('Cannot load'), findsOneWidget);
      // Still where the person was reading.
      expect(find.text('Row 20'), findsOneWidget);
      expect(find.text('Row 0'), findsNothing);
      await tester.tap(find.text('Retry'));
      expect(retries, 1);
    });

    testWidgets('the strip stays under the status bar of the phone', (
      tester,
    ) async {
      await _pump(tester, state(failed: true, child: const Text('Kept')));
      tester.view.padding = const FakeViewPadding(top: 40);
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.text('Cannot load')).top,
        greaterThanOrEqualTo(40),
      );
    });

    testWidgets('fits inside a page that scrolls', (tester) async {
      await _pump(
        tester,
        SingleChildScrollView(
          child: state(failed: true, child: const Text('Kept')),
        ),
        size: _small,
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Kept'), findsOneWidget);
    });
  });

  group('settings rows', () {
    testWidgets('a row that opens something is a button with a chevron', (
      tester,
    ) async {
      var opens = 0;
      await _pump(
        tester,
        SettingsRow(label: 'Language', value: 'Korean', onTap: () => opens++),
      );
      await tester.tap(find.text('Language'));

      expect(opens, 1);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(ListTile)),
        isSemantics(label: 'Language\nKorean', isButton: true),
      );
    });

    testWidgets('a value row is not a button', (tester) async {
      await _pump(tester, const SettingsRow(label: 'Version', value: '1.2.3'));

      expect(find.byIcon(Icons.chevron_right), findsNothing);
      expect(
        tester.getSemantics(find.byType(ListTile)),
        isSemantics(label: 'Version\n1.2.3', isButton: false),
      );
    });

    testWidgets('a dangerous row is in the error color, without a chevron', (
      tester,
    ) async {
      await _pump(
        tester,
        SettingsRow(label: 'Delete account', danger: true, onTap: () {}),
      );

      final text = tester.renderObject<RenderBox>(find.text('Delete account'));
      expect(text, paintsText(SkeletonPalette.light.red));
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });

    testWidgets('a switch row changes wherever it is pressed', (tester) async {
      bool? changed;
      await _pump(
        tester,
        SwitchRow(
          title: 'Sound',
          description: 'Page turns',
          checked: false,
          onChanged: (on) => changed = on,
        ),
      );
      await tester.tap(find.text('Sound'));

      expect(changed, isTrue);
      expect(
        tester.getSemantics(find.byType(SwitchListTile)),
        isSemantics(label: 'Sound\nPage turns', isToggled: false),
      );
    });

    testWidgets('a group fits a small phone with large letters', (
      tester,
    ) async {
      await _pump(
        tester,
        SingleChildScrollView(
          child: SettingsGroup(
            title: 'Notifications on this device',
            children: [
              SettingsRow(
                label: 'A rather long name of a setting',
                value: 'a-long-address-of-someone@example.com',
                description: 'What it does, in a sentence.',
                icon: const Icon(Icons.mail_outline),
                onTap: () {},
              ),
              SwitchRow(
                title: 'Notifications',
                checked: true,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
        size: _small,
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSemantics(find.text('Notifications on this device')),
        isSemantics(isHeader: true),
      );
      expect(find.byType(Divider), findsOneWidget);
      for (final row in [find.byType(SettingsRow), find.byType(SwitchRow)]) {
        expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
      }
    });
  });

  testWidgets('FormPage keeps the state of its bottom when the page gets low', (
    tester,
  ) async {
    await _pump(
      tester,
      const FormPage(
        title: 'Sign up',
        bottom: TextField(),
        children: [Text('A field')],
      ),
      scaffold: false,
    );
    await tester.enterText(find.byType(TextField), 'typed');
    tester.view.viewInsets = const FakeViewPadding(bottom: 640);
    await tester.pumpAndSettle();

    expect(find.text('typed'), findsOneWidget);
  });

  testWidgets('FormPage keeps its bottom button above the keyboard', (
    tester,
  ) async {
    const keyboard = 260.0;
    await _pump(
      tester,
      FormPage(
        title: 'Sign up',
        bottom: Button(label: 'Create the account', onPressed: () {}),
        children: [
          for (var i = 0; i < 6; i++)
            TextField(decoration: InputDecoration(labelText: 'Field $i')),
        ],
      ),
      size: _small,
      textScale: 2,
      scaffold: false,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(Button)).bottom,
      lessThanOrEqualTo(_small.height - keyboard),
    );
    // The last field can be reached above it.
    await tester.scrollUntilVisible(
      find.byType(TextField).last,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.getRect(find.byType(TextField).last).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(Button)).top),
    );
  });
}

/// The letters are drawn in [color].
Matcher paintsText(Color color) => predicate<RenderBox>((box) {
  Color? found;
  if (box case final RenderParagraph paragraph) {
    found = paragraph.text.style?.color;
  }
  return found == color;
}, 'draws its letters in $color');
