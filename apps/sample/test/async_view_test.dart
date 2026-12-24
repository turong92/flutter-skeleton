import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sample/screens/social_link_screen.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
import 'package:skeleton_social_login/skeleton_social_login.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

void main() {
  testWidgets('a failed read can be tried again at once, one try at a time', (
    tester,
  ) async {
    var reads = 0;
    final second = Completer<void>();
    final adapter = FakeAdapter((_) async {
      reads++;
      if (reads > 1) await second.future;
      return FakeAdapter.json(500, {'code': 'X', 'title': 'x', 'status': 500});
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(
            ApiClient(baseUrl: 'http://x/api/v1', adapter: adapter),
          ),
          availableSocialProvidersProvider.overrideWith(
            (ref) async => const [],
          ),
        ],
        child: const MaterialApp(home: SocialLinkScreen()),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 5));
    }
    final retry = find.descendant(
      of: find.byType(ErrorView),
      matching: find.byType(Button),
    );
    expect(tester.widget<Button>(retry).loading, isFalse);

    await tester.tap(retry);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 5));
    }
    expect(reads, 2);
    expect(tester.widget<Button>(retry).loading, isTrue);
    await tester.tap(retry, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 5));
    expect(reads, 2);

    second.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<Button>(retry).loading, isFalse);
  });
}
