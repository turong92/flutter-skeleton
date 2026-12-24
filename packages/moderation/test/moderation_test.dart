import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_moderation/skeleton_moderation.dart';

const _meta = {'timestamp': '2026-01-01T00:00:00Z'};

ResponseBody _error(int status, String code) =>
    FakeAdapter.json(status, {'code': code, 'title': 'x', 'status': status});

Map<String, Object?> _row(int id, String? name) => {
  'id': 'b$id',
  'displayName': name,
  'tag': null,
  'createdAt': '2026-01-01T00:00:00Z',
};

/// A server with one list of blocked people.
class _Server {
  List<Map<String, Object?>> rows = [];

  /// Wins over the defaults when it returns something.
  ResponseBody? Function(RequestOptions o)? respond;

  /// While set, every answer waits for it.
  Completer<void>? hold;

  late final adapter = FakeAdapter((o) async {
    await hold?.future;
    final custom = respond?.call(o);
    if (custom != null) return custom;
    switch (o.method) {
      case 'POST' when o.path == '/reports':
        return FakeAdapter.empty(204);
      case 'POST' when o.path == '/blocks':
        return FakeAdapter.json(200, {'value': _row(9, 'Bob'), 'meta': _meta});
      case 'DELETE':
        rows.removeWhere((r) => o.path == '/blocks/${r['id']}');
        return FakeAdapter.empty(204);
    }
    final page = o.queryParameters['page']! as int;
    final size = o.queryParameters['size']! as int;
    final hasNext = (page + 1) * size < rows.length;
    return FakeAdapter.json(200, {
      'values': rows.skip(page * size).take(size).toList(),
      'pagination': {
        'page': page,
        'size': size,
        'totalElements': rows.length,
        'totalPages': 1,
        'hasNext': hasNext,
        'hasPrevious': page > 0,
      },
      'meta': _meta,
    });
  });

  Iterable<RequestOptions> where(String method, [String? path]) => adapter
      .requests
      .where((r) => r.method == method && (path == null || r.path == path));
}

class _Account extends Notifier<String?> {
  @override
  String? build() => 'ann';

  void change(String? to) => state = to;
}

final _account = NotifierProvider<_Account, String?>(_Account.new);

void main() {
  late _Server server;
  late ProviderContainer container;
  var blocked = 0;
  var signIn = 0;
  var unblocked = 0;

  setUp(() {
    server = _Server();
    blocked = signIn = unblocked = 0;
  });

  Future<void> pump(WidgetTester tester, Widget child) async {
    container = ProviderContainer(
      overrides: [
        moderationApiProvider.overrideWithValue(
          ModerationApi(
            ApiClient(baseUrl: 'http://x/api/v1', adapter: server.adapter),
          ),
        ),
        moderationAccountProvider.overrideWith((ref) => ref.watch(_account)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: Scaffold(body: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget menu({bool canBlock = true}) => ModerationMenu(
    target: const ModerationTarget('board.post', '7'),
    canBlock: canBlock,
    onBlocked: () => blocked++,
    onSignIn: () => signIn++,
  );

  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.byType(ModerationMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  testWidgets('a report goes out once, and the block is offered after it', (
    tester,
  ) async {
    await pump(tester, menu());
    await choose(tester, 'Report');

    // no reason yet: told, nothing sent
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Choose a reason.'), findsOneWidget);
    expect(server.where('POST'), isEmpty);

    await tester.tap(find.text('Spam or advertising'));
    await tester.enterText(find.byKey(ReportSheet.noteKey), ' Look at this ');
    await tester.pump();
    server.hold = Completer();
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pump();
    server.hold!.complete();
    server.hold = null;
    await tester.pumpAndSettle();

    expect(server.where('POST', '/reports').single.data, {
      'kind': 'board.post',
      'id': '7',
      'reason': 'spam',
      'note': 'Look at this',
    });
    expect(find.byType(ReportSheet), findsNothing);
    expect(find.text('We got your report'), findsOneWidget);
    expect(server.where('POST', '/blocks'), isEmpty);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(blocked, 0);
    expect(server.where('POST', '/blocks'), isEmpty);
  });

  testWidgets('a report that failed says why, keeps the words and goes again', (
    tester,
  ) async {
    await pump(tester, menu(canBlock: false));
    await tester.tap(find.byType(ModerationMenu));
    await tester.pumpAndSettle();
    expect(find.text('Block this person'), findsNothing);
    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();

    server.respond = (_) => _error(429, 'COMMON.TOO_MANY_REQUESTS');
    await tester.tap(find.text('Other'));
    // the server counts UTF-16 units, so a long note is stopped here
    await tester.enterText(find.byKey(ReportSheet.noteKey), 'a' * 501);
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pumpAndSettle();
    expect(server.where('POST'), isEmpty);

    await tester.enterText(find.byKey(ReportSheet.noteKey), 'why');
    await tester.pump();
    await tester.ensureVisible(find.byKey(ReportSheet.submitKey));
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('a lot of requests'), findsOneWidget);
    expect(find.text('why'), findsOneWidget);

    server.respond = null;
    await tester.ensureVisible(find.byKey(ReportSheet.submitKey));
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pumpAndSettle();
    expect(find.byType(ReportSheet), findsNothing);
    // the author cannot be blocked: thanks, and no question
    expect(find.text('We got your report'), findsOneWidget);
    expect(find.text('Block'), findsNothing);
  });

  testWidgets('a block that failed can be tried again, and is told once', (
    tester,
  ) async {
    await pump(tester, menu());
    server.respond = (_) => _error(500, 'COMMON.INTERNAL');
    await choose(tester, 'Block this person');
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(find.text('That did not work. Please try again.'), findsOneWidget);
    expect(blocked, 0);

    server.respond = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(server.where('POST', '/blocks'), hasLength(2));
    expect(server.where('POST', '/blocks').last.data, {
      'kind': 'board.post',
      'id': '7',
    });
    expect(blocked, 1);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a refusal that stays gives its reason and no second try', (
    tester,
  ) async {
    await pump(tester, menu());
    server.respond = (_) => _error(409, 'USER_BLOCK.LIMIT_REACHED');
    await choose(tester, 'Block this person');
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('cannot block more people'), findsOneWidget);
    expect(blocked, 0);
  });

  testWidgets(
    'a block that fails after a report does not read as a report that '
    'failed, and names another way when the thing is gone',
    (tester) async {
      await pump(tester, menu());
      await choose(tester, 'Report');
      await tester.tap(find.text('Other'));
      await tester.pump();
      await tester.tap(find.byKey(ReportSheet.submitKey));
      await tester.pumpAndSettle();

      server.respond = (_) => _error(500, 'COMMON.INTERNAL');
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(find.text('We got your report'), findsNothing);
      expect(find.text('Block this person?'), findsOneWidget);

      server.respond = (_) => _error(404, 'COMMON.NOT_FOUND');
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.textContaining('another post or comment of theirs'),
        findsOneWidget,
      );
      expect(blocked, 0);
    },
  );

  test('an account the server lets write nothing yet is told what is missing, '
      'with no second try', () {
    for (final (code, words) in [
      ('ACCOUNT.EMAIL_REQUIRED', 'Add an email address'),
      ('ACCOUNT.LOGIN_ID_REQUIRED', 'Choose a login ID'),
    ]) {
      final problem = moderationProblem(
        ApiRequestError(ApiError(code: code, title: 'x', status: 403)),
      );
      expect(problem.retryable, isFalse);
      expect(const ModerationLabels().problemText(problem), contains(words));
    }
  });

  testWidgets('a report that goes through under another page closes the sheet '
      'and not that page', (tester) async {
    await pump(tester, menu(canBlock: false));
    await choose(tester, 'Report');
    await tester.tap(find.text('Other'));
    await tester.pump();
    server.hold = Completer();
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pump();
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('a push message')),
            ),
          ),
    );
    await tester.pump(const Duration(seconds: 1));
    server.hold!.complete();
    server.hold = null;
    await tester.pumpAndSettle();
    expect(find.text('a push message'), findsOneWidget);
    expect(find.byType(ReportSheet, skipOffstage: false), findsNothing);
  });

  testWidgets('signed out, the menu leads to the sign-in and calls nothing', (
    tester,
  ) async {
    await pump(tester, menu());
    container.read(_account.notifier).change(null);
    await tester.pump();
    await choose(tester, 'Report');
    expect(signIn, 1);
    expect(find.byType(ReportSheet), findsNothing);
    expect(server.adapter.requests, isEmpty);
  });

  Widget list() => BlockedUsersView(onUnblocked: () => unblocked++);

  testWidgets('another account never sees the list of the one before', (
    tester,
  ) async {
    server.rows = [_row(1, 'Bob')];
    await pump(tester, list());
    expect(find.text('Bob'), findsOneWidget);

    server.hold = Completer();
    container.read(_account.notifier).change('ben');
    await tester.pump();
    expect(find.text('Bob'), findsNothing);

    // and not when the read of the new account fails
    server.respond = (_) => _error(500, 'COMMON.INTERNAL');
    server.hold!.complete();
    server.hold = null;
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsNothing);
    expect(find.text('Could not load the list.'), findsOneWidget);

    server
      ..respond = null
      ..rows = [_row(2, null)];
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Unknown'), findsOneWidget);
  });

  testWidgets(
    'unblocking takes the row away and skips nobody on the next page',
    (tester) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      server.rows = [for (var i = 1; i <= 25; i++) _row(i, 'P$i')];
      await pump(tester, list());
      expect(find.text('P20'), findsOneWidget);
      expect(find.text('P21'), findsNothing);

      await tester.tap(find.text('Unblock').first);
      await tester.pumpAndSettle();
      expect(server.where('DELETE'), isEmpty);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Unblock'),
        ),
      );
      await tester.pumpAndSettle();
      expect(server.where('DELETE').single.path, '/blocks/b1');
      expect(unblocked, 1);
      expect(find.text('P1'), findsNothing);

      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      // the 21st person moved to the first page of the server
      expect(find.text('P21'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      for (var i = 2; i <= 25; i++) {
        expect(find.text('P$i'), findsOneWidget);
      }
      expect(find.text('Load more'), findsNothing);
    },
  );

  testWidgets('a block taken back while the next page is on its way hides '
      'nobody', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    server.rows = [for (var i = 1; i <= 45; i++) _row(i, 'P$i')];
    await pump(tester, list());
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    server.hold = Completer();
    await tester.tap(find.text('Load more'));
    await tester.pump();
    // the server took the row away before it read the page
    server.rows.removeAt(0);
    container.read(blockedUsersProvider('ann').notifier).removed('b1');
    server.hold!.complete();
    server.hold = null;
    await tester.pumpAndSettle();
    if (find.text('Load more').evaluate().isNotEmpty) {
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Load more'), findsNothing);
    for (var i = 2; i <= 45; i++) {
      expect(find.text('P$i'), findsOneWidget);
    }
  });
}
