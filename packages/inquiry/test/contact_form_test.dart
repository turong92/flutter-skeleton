import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_inquiry/skeleton_inquiry.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

const _labels = InquiryLabels();
const _message = 'I cannot find the export button.';

ResponseBody _received() => FakeAdapter.json(202, {
  'value': {'status': 'RECEIVED'},
  'meta': {'timestamp': '2026-01-01T00:00:00Z'},
});

ResponseBody _refused(int status, String code) =>
    FakeAdapter.json(status, {'code': code, 'title': 'x', 'status': status});

Widget _page(
  FakeAdapter adapter, {
  InquiryLabels labels = _labels,
  String? defaultEmail,
  bool signedIn = false,
  InquiryCaptcha? captcha,
  Widget? beforeSubmit,
  void Function({required bool hasEmail})? onSent,
}) => ProviderScope(
  overrides: [
    inquiryApiProvider.overrideWithValue(
      InquiryApi(ApiClient(baseUrl: 'http://x/api/v1', adapter: adapter)),
    ),
  ],
  child: MaterialApp(
    theme: skeletonPaletteTheme(SkeletonPalette.light),
    home: FormPage(
      title: 'Contact us',
      children: [
        ContactForm(
          labels: labels,
          lang: 'en',
          context: 'screen:settings',
          defaultEmail: defaultEmail,
          signedIn: signedIn,
          captcha: captcha,
          beforeSubmit: beforeSubmit,
          onSent: onSent ?? ({required hasEmail}) {},
        ),
      ],
    ),
  ),
);

Future<void> _type(WidgetTester tester, Key key, String text) async {
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Future<void> _send(WidgetTester tester) async {
  final button = find.byKey(ContactForm.submitKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
}

void main() {
  testWidgets('sends the kind, the message, the address and the context', (
    tester,
  ) async {
    final adapter = FakeAdapter((_) => _received());
    final sent = <bool>[];
    await tester.pumpWidget(
      _page(adapter, onSent: ({required hasEmail}) => sent.add(hasEmail)),
    );

    await tester.tap(find.text(_labels.kindBug));
    await _type(tester, ContactForm.bodyKey, _message);
    await _type(tester, ContactForm.emailKey, 'me@example.com');
    await _send(tester);
    await tester.pumpAndSettle();

    expect(adapter.requests.single.data, {
      'kind': 'BUG',
      'body': _message,
      'lang': 'en',
      'replyEmail': 'me@example.com',
      'context': 'screen:settings',
    });
    expect(sent, [true]);
    expect(find.text(_message), findsNothing);
  });

  testWidgets('without an address the app is told so', (tester) async {
    final sent = <bool>[];
    await tester.pumpWidget(
      _page(
        FakeAdapter((_) => _received()),
        onSent: ({required hasEmail}) => sent.add(hasEmail),
      ),
    );
    await _type(tester, ContactForm.bodyKey, _message);
    await _send(tester);
    await tester.pumpAndSettle();
    expect(sent, [false]);
  });

  testWidgets('wrong values are told only after a try, and nothing is sent', (
    tester,
  ) async {
    final adapter = FakeAdapter((_) => _received());
    await tester.pumpWidget(_page(adapter));
    final tooShort = _labels.bodyTooShort(10, 2000);

    await _type(tester, ContactForm.bodyKey, 'short');
    await _type(tester, ContactForm.emailKey, 'me@');
    expect(find.text(tooShort), findsNothing);

    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(tooShort), findsOneWidget);
    expect(find.text(_labels.emailInvalid), findsOneWidget);
    expect(adapter.requests, isEmpty);
    // The first wrong field has the cursor, so it is in view and read out.
    final body = tester.widget<TextField>(find.byKey(ContactForm.bodyKey));
    expect(body.focusNode!.hasFocus, isTrue);

    await _type(tester, ContactForm.bodyKey, _message);
    await tester.pumpAndSettle(); // the error fades out
    expect(find.text(tooShort), findsNothing);
  });

  testWidgets('two taps send one message', (tester) async {
    final answer = Completer<ResponseBody>();
    final adapter = FakeAdapter((_) => answer.future);
    var sent = 0;
    await tester.pumpWidget(
      _page(adapter, onSent: ({required hasEmail}) => sent++),
    );
    await _type(tester, ContactForm.bodyKey, _message);

    await _send(tester);
    // before the next frame, when the button still looks pressable
    await tester.tap(find.byKey(ContactForm.submitKey));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(ContactForm.submitKey));
    await tester.pump(const Duration(milliseconds: 100));
    expect(adapter.requests, hasLength(1));

    answer.complete(_received());
    await tester.pumpAndSettle();
    expect(sent, 1);
  });

  testWidgets('a failure keeps what was typed, and a second try goes out', (
    tester,
  ) async {
    var status = 500;
    final adapter = FakeAdapter(
      (_) => status == 500 ? _refused(500, 'COMMON.INTERNAL') : _received(),
    );
    var sent = 0;
    await tester.pumpWidget(
      _page(adapter, onSent: ({required hasEmail}) => sent++),
    );
    await tester.tap(find.text(_labels.kindFeature));
    await _type(tester, ContactForm.bodyKey, _message);
    await _type(tester, ContactForm.emailKey, 'me@example.com');
    await _send(tester);
    await tester.pumpAndSettle();

    expect(find.text(_labels.errorOther), findsOneWidget);
    expect(find.text(_message), findsOneWidget);
    expect(sent, 0);

    status = 202;
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_labels.errorOther), findsNothing);
    expect(sent, 1);
    expect(adapter.requests[1].data, adapter.requests[0].data);
  });

  for (final (status, code, text) in [
    (400, 'INQUIRY.INVALID', _labels.errorInvalid),
    (400, 'INQUIRY.CAPTCHA_FAILED', _labels.errorCaptcha),
    (429, 'INQUIRY.TOO_MANY', _labels.errorTooMany),
  ]) {
    testWidgets('$code has its own sentence', (tester) async {
      await tester.pumpWidget(
        _page(FakeAdapter((_) => _refused(status, code))),
      );
      await _type(tester, ContactForm.bodyKey, _message);
      await _send(tester);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    });
  }

  for (final (name, answer) in [
    ('received', _received),
    ('refused', () => _refused(500, 'COMMON.INTERNAL')),
  ]) {
    testWidgets('leaving while it is sent is fine ($name)', (tester) async {
      final pending = Completer<ResponseBody>();
      var sent = 0;
      await tester.pumpWidget(
        _page(
          FakeAdapter((_) => pending.future),
          onSent: ({required hasEmail}) => sent++,
        ),
      );
      await _type(tester, ContactForm.bodyKey, _message);
      await _send(tester);
      await tester.pump(const Duration(milliseconds: 100));

      await tester.pumpWidget(const SizedBox());
      pending.complete(answer());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(sent, 0);
    });
  }

  testWidgets("the account's address fills in until the person types", (
    tester,
  ) async {
    final adapter = FakeAdapter((_) => _received());
    String email() => tester
        .widget<TextField>(find.byKey(ContactForm.emailKey))
        .controller!
        .text;
    await tester.pumpWidget(_page(adapter));
    expect(email(), '');
    await tester.pumpWidget(_page(adapter, defaultEmail: 'late@example.com'));
    expect(email(), 'late@example.com');

    await _type(tester, ContactForm.emailKey, '');
    await tester.pumpWidget(_page(adapter, defaultEmail: 'new@example.com'));
    expect(email(), '');
  });

  testWidgets('a human check holds the message back until it has a token', (
    tester,
  ) async {
    var resets = 0;
    InquiryCaptcha captcha(String? token) => InquiryCaptcha(
      token: token,
      reset: () => resets++,
      widget: const Text('the check'),
    );
    final adapter = FakeAdapter((_) => _refused(400, 'INQUIRY.CAPTCHA_FAILED'));
    await tester.pumpWidget(_page(adapter, captcha: captcha(null)));
    expect(find.text('the check'), findsOneWidget);
    await _type(tester, ContactForm.bodyKey, _message);
    await _send(tester);
    await tester.pumpAndSettle();
    expect(find.text(_labels.errorCaptcha), findsOneWidget);
    expect(adapter.requests, isEmpty);

    await tester.pumpWidget(_page(adapter, captcha: captcha('tok')));
    expect(find.text(_labels.errorCaptcha), findsNothing);
    await _send(tester);
    await tester.pumpAndSettle();
    expect((adapter.requests.single.data as Map)['captchaToken'], 'tok');
    // A token works once.
    expect(resets, 1);
  });

  testWidgets('the notice of the app is above the button', (tester) async {
    await tester.pumpWidget(
      _page(
        FakeAdapter((_) => _received()),
        beforeSubmit: const Text('the notice'),
      ),
    );
    expect(
      tester.getBottomLeft(find.text('the notice')).dy,
      lessThan(tester.getTopLeft(find.byKey(ContactForm.submitKey)).dy),
    );
  });

  testWidgets('a screen reader gets the names of the fields and the errors', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _page(FakeAdapter((_) => _refused(500, 'COMMON.INTERNAL'))),
    );
    for (final (key, name) in [
      (ContactForm.bodyKey, _labels.body),
      (ContactForm.emailKey, _labels.email),
    ]) {
      final node = tester.getSemantics(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(EditableText),
        ),
      );
      expect(node.label, contains(name));
      expect(node.flagsCollection.isTextField, isTrue);
    }

    await _send(tester);
    await tester.pumpAndSettle();
    final wrong = tester.getSemantics(
      find.text(_labels.bodyTooShort(10, 2000)),
    );
    expect(wrong.flagsCollection.isLiveRegion, isTrue);
    expect(wrong.label, _labels.bodyTooShort(10, 2000));

    await _type(tester, ContactForm.bodyKey, _message);
    await _send(tester);
    await tester.pumpAndSettle();
    final failed = tester.getSemantics(find.text(_labels.errorOther));
    expect(failed.flagsCollection.isLiveRegion, isTrue);
    expect(failed.label, _labels.errorOther);
    semantics.dispose();
  });

  for (final (name, labels) in [
    ('English', _labels),
    ('Korean', const InquiryLabels.ko()),
  ]) {
    testWidgets('320 wide with text twice as large fits ($name)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        _page(
          FakeAdapter((_) => _refused(500, 'COMMON.INTERNAL')),
          labels: labels,
        ),
      );
      await _type(tester, ContactForm.emailKey, 'me@');
      await _send(tester);
      await tester.pumpAndSettle();
      await _type(tester, ContactForm.bodyKey, _message);
      await _type(tester, ContactForm.emailKey, '');
      await _send(tester);
      await tester.pumpAndSettle();
      expect(find.text(labels.errorOther), findsOneWidget);
      // An overflow would have failed the test on its own.
      expect(tester.takeException(), isNull);
    });
  }
}
