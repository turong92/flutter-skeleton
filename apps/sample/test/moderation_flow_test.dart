import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sample/main.dart';
import 'package:sample/router.dart';
import 'package:sample/wiring.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeleton_ads/skeleton_ads.dart';
import 'package:skeleton_ads/testing.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
import 'package:skeleton_iap/skeleton_iap.dart';
import 'package:skeleton_moderation/skeleton_moderation.dart';
import 'package:skeleton_social_login/skeleton_social_login.dart';

const _meta = {'timestamp': '2026-01-01T00:00:00Z'};

/// A board that leaves out what the people an account blocked wrote, as the
/// server does: their posts are not there, their comments keep their place
/// without a name and a text.
class ModeratedBoard {
  /// id, author id, author name, title.
  final posts = [
    (7, 'acc_alice', 'Alice', 'A post of Alice'),
    (8, 'acc_bob', 'Bob', 'A post of Bob'),
  ];

  /// By account: the author ids it blocked.
  final blocks = <String, List<String>>{};

  /// While set, `POST` and `DELETE` of reports and blocks wait for it.
  Completer<void>? hold;

  late final adapter = FakeAdapter(_handle);

  Iterable<RequestOptions> sent(String method, String path) => adapter.requests
      .where((r) => r.method == method && r.path.startsWith(path));

  static String _name(String author) =>
      '${author[4].toUpperCase()}${author.substring(5)}';

  static ResponseBody _value(Object? value) =>
      FakeAdapter.json(200, {'value': value, 'meta': _meta});

  static ResponseBody _page(List<Object?> values) => FakeAdapter.json(200, {
    'values': values,
    'pagination': {
      'page': 0,
      'size': 20,
      'totalElements': values.length,
      'totalPages': 1,
      'hasNext': false,
      'hasPrevious': false,
    },
    'meta': _meta,
  });

  static ResponseBody get _gone => FakeAdapter.json(404, {
    'code': 'COMMON.NOT_FOUND',
    'title': 'Not found',
    'status': 404,
  });

  Map<String, Object?> _post((int, String, String, String) post) => {
    'id': post.$1,
    'boardCode': 'general',
    'authorId': post.$2,
    'title': post.$4,
    'excerpt': 'excerpt',
    'body': 'The words of ${post.$3}.',
    'status': 'PUBLISHED',
    'pinned': false,
    'viewCount': 3,
    'commentCount': 2,
    'reactionCounts': <String, int>{},
    'myReactions': <String>[],
    'attachmentCount': 0,
    'attachments': <String>[],
    'createdAt': '2026-01-01T00:00:00Z',
    'updatedAt': '2026-01-01T00:00:00Z',
    'authorDeleted': false,
    'authorName': post.$3,
    'authorTag': null,
    'mine': false,
    'authorGuest': false,
  };

  Map<String, Object?> _comment(
    int id,
    String author,
    String body, {
    required List<String> blocked,
    int? parentId,
    List<Object?>? replies,
  }) {
    final hidden = blocked.contains(author);
    return {
      'id': id,
      'postId': 7,
      'parentId': parentId,
      'rootId': parentId ?? id,
      'depth': parentId == null ? 0 : 1,
      'authorId': author,
      'body': hidden ? null : body,
      'status': 'PUBLISHED',
      'reactionCounts': <String, int>{},
      'myReactions': <String>[],
      'replyCount': replies?.length ?? 0,
      'createdAt': '2026-01-01T00:00:00Z',
      'updatedAt': '2026-01-01T00:00:00Z',
      'replies': ?replies,
      'authorDeleted': false,
      'authorName': hidden ? null : _name(author),
      'authorTag': null,
      'mine': false,
      'authorGuest': false,
    };
  }

  Map<String, Object?> _principal(String account) => {
    'accountId': account,
    'email': '$account@example.com',
    'roles': ['USER'],
    'permissions': <String>[],
  };

  Future<ResponseBody> _handle(RequestOptions o) async {
    final path = o.path;
    if (path == '/auth/login') {
      final account = '${(o.data as Map)['email']}'.split('@').first;
      return _value({
        // The account is the token, so every call says who it is.
        'accessToken': account,
        'tokenType': 'Bearer',
        'expiresAt': '2026-01-01T00:15:00Z',
        'principal': _principal(account),
        'refreshToken': 'refresh-$account',
      });
    }
    final me = '${o.headers['Authorization']}'.replaceFirst('Bearer ', '');
    final blocked = blocks.putIfAbsent(me, () => []);
    Map<String, Object?> row(String author) => {
      'id': 'block-$author',
      'displayName': _name(author),
      'tag': null,
      'createdAt': '2026-01-01T00:00:00Z',
    };
    if (o.method != 'GET' &&
        (path == '/reports' || path.startsWith('/blocks'))) {
      await hold?.future;
      if (path == '/reports') return FakeAdapter.empty(204);
      if (o.method == 'DELETE') {
        blocked.remove(path.replaceFirst('/blocks/block-', ''));
        return FakeAdapter.empty(204);
      }
      final target = o.data as Map;
      final author = target['kind'] == 'board.comment'
          ? 'acc_bob'
          : posts.firstWhere((p) => '${p.$1}' == target['id']).$2;
      if (!blocked.contains(author)) blocked.insert(0, author);
      return _value(row(author));
    }
    final shown = posts.where((p) => !blocked.contains(p.$2));
    switch (path) {
      case '/auth/logout':
        return FakeAdapter.empty(204);
      case '/auth/me':
        return _value(_principal(me));
      case '/blocks':
        return _page(blocked.map(row).toList());
      case '/boards/config':
        return _value({
          'reactionTypes': ['LIKE'],
          'reactionMode': 'SINGLE',
          'maxCommentDepth': 2,
          'titleMaxLength': 40,
          'bodyMaxLength': 200,
          'commentMaxLength': 100,
          'maxPageSize': 50,
          'canModerate': false,
          'authorRequired': false,
          'guestEnabled': false,
          'guestSecret': 'PASSWORD',
          'guestNameMaxLength': 20,
          'captchaRequired': false,
          'commentMaxAttachments': 0,
        });
      case '/boards/general/posts':
        return _page(shown.map(_post).toList());
      case '/boards/general/posts/7/comments':
        return _page([
          _comment(
            11,
            'acc_bob',
            'A comment of Bob',
            blocked: blocked,
            replies: [
              _comment(
                12,
                'acc_cara',
                'An answer of Cara',
                blocked: blocked,
                parentId: 11,
              ),
            ],
          ),
        ]);
      case '/boards/general/posts/8/comments':
        return _page([]);
    }
    for (final post in shown) {
      if (path == '/boards/general/posts/${post.$1}') {
        return _value(_post(post));
      }
    }
    return _gone;
  }
}

Widget _app(ModeratedBoard server) => ProviderScope(
  overrides: [
    authConfigProvider.overrideWithValue(
      const AuthConfig(apiBaseUrl: 'http://localhost:8080/api/v1'),
    ),
    tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
    signUpAttemptStoreProvider.overrideWithValue(MemorySignUpAttemptStore()),
    httpAdapterProvider.overrideWithValue(server.adapter),
    ...sampleWiring,
    // no provider SDK, store or ad SDK in a widget test
    socialProvidersProvider.overrideWithValue(const []),
    iapPlatformProvider.overrideWithValue(null),
    adsSdkProvider.overrideWithValue(FakeAdsSdk()),
  ],
  child: const SampleApp(),
);

Future<void> _signIn(WidgetTester tester, String account) async {
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(LoginForm.emailKey), '$account@x.example');
  await tester.enterText(find.byKey(LoginForm.passwordKey), 'password');
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
}

Future<void> _openBlockedList(WidgetTester tester) async {
  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Blocked people'));
  await tester.tap(find.text('Blocked people'));
  await tester.pumpAndSettle();
}

/// The menu of the post is the first one, the comments' come after it.
Future<void> _choose(WidgetTester tester, Finder menu, String item) async {
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

/// Two taps with no frame between them.
Future<void> _tapTwice(WidgetTester tester, Finder button) async {
  await tester.tap(button);
  await tester.tap(button, warnIfMissed: false);
  await tester.pumpAndSettle();
}

void main() {
  late ModeratedBoard server;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = ModeratedBoard();
  });

  String location(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(SampleApp)))
          .read(routerProvider)
          .state
          .uri
          .path;

  final block = find.widgetWithText(FilledButton, 'Block');

  testWidgets('blocking the author of the open post goes back to a list '
      'without them; taking it back in the settings brings the posts back', (
    tester,
  ) async {
    await tester.pumpWidget(_app(server));
    await _signIn(tester, 'ann');
    await tester.tap(find.text('A post of Alice'));
    await tester.pumpAndSettle();
    await _choose(
      tester,
      find.byType(ModerationMenu).first,
      'Block this person',
    );
    await _tapTwice(tester, block);

    expect(server.sent('POST', '/blocks'), hasLength(1));
    expect(location(tester), '/board');
    expect(find.text('Blocked.'), findsOneWidget);
    expect(find.text('A post of Alice'), findsNothing);
    expect(find.text('A post of Bob'), findsOneWidget);

    await _openBlockedList(tester);
    expect(find.text('Alice'), findsOneWidget);
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    await _tapTwice(tester, find.widgetWithText(FilledButton, 'Unblock').last);
    expect(server.sent('DELETE', '/blocks'), hasLength(1));
    expect(find.text('You have not blocked anyone'), findsOneWidget);
    expect(location(tester), '/settings/blocked');

    await tester.tap(find.text('Board').last);
    await tester.pumpAndSettle();
    expect(find.text('A post of Alice'), findsOneWidget);
  });

  testWidgets('a block that goes through after the person went to another tab '
      'does not bring them back', (tester) async {
    await tester.pumpWidget(_app(server));
    await _signIn(tester, 'ann');
    await tester.tap(find.text('A post of Alice'));
    await tester.pumpAndSettle();
    await _choose(
      tester,
      find.byType(ModerationMenu).first,
      'Block this person',
    );
    server.hold = Completer();
    await tester.tap(block);
    await tester.pump();
    ProviderScope.containerOf(tester.element(find.byType(SampleApp)))
        .read(routerProvider)
        .go('/settings');
    await tester.pump(const Duration(seconds: 1));
    server.hold!.complete();
    await tester.pumpAndSettle();
    expect(server.blocks['ann'], ['acc_alice']);
    expect(location(tester), '/settings');
  });

  testWidgets('a report is thanked for with the offer to block; saying yes on '
      'a comment empties it and keeps the post and the answers', (
    tester,
  ) async {
    await tester.pumpWidget(_app(server));
    await _signIn(tester, 'ann');
    await tester.tap(find.text('A post of Alice'));
    await tester.pumpAndSettle();
    await _choose(tester, find.byType(ModerationMenu).at(1), 'Report');
    await tester.tap(find.text('Spam or advertising'));
    await tester.pump();
    await _tapTwice(tester, find.byKey(ReportSheet.submitKey));

    final report = server.sent('POST', '/reports').single;
    expect(report.data, {
      'kind': 'board.comment',
      'id': '11',
      'reason': 'spam',
    });
    expect(find.byType(ReportSheet), findsNothing);
    expect(find.text('We got your report'), findsOneWidget);
    expect(server.sent('POST', '/blocks'), isEmpty);

    await tester.tap(block);
    await tester.pumpAndSettle();
    expect(server.sent('POST', '/blocks').single.data, {
      'kind': 'board.comment',
      'id': '11',
    });
    expect(location(tester), '/board/7');
    expect(find.text('A comment of Bob'), findsNothing);
    expect(find.text('A comment by someone you blocked.'), findsOneWidget);
    expect(find.text('An answer of Cara'), findsOneWidget);
  });

  testWidgets('saying no to the offer blocks nobody', (tester) async {
    await tester.pumpWidget(_app(server));
    await _signIn(tester, 'ann');
    await tester.tap(find.text('A post of Alice'));
    await tester.pumpAndSettle();
    await _choose(tester, find.byType(ModerationMenu).first, 'Report');
    await tester.tap(find.text('Other'));
    await tester.pump();
    await tester.tap(find.byKey(ReportSheet.submitKey));
    await tester.pumpAndSettle();
    await _tapTwice(tester, find.text('Not now'));

    expect(server.sent('POST', '/blocks'), isEmpty);
    // the second tap did not close the post under the dialog
    expect(location(tester), '/board/7');
    expect(find.text('The words of Alice.'), findsOneWidget);
  });

  testWidgets('the next account sees its own list, also when a call of the one '
      'before ends after the change', (tester) async {
    server.blocks['ann'] = ['acc_alice', 'acc_bob'];
    server.blocks['ben'] = ['acc_cara'];
    await tester.pumpWidget(_app(server));
    await _signIn(tester, 'ann');
    await _openBlockedList(tester);
    expect(find.text('Alice'), findsOneWidget);

    // ann takes a block back, and is signed out before the server answers
    server.hold = Completer();
    await tester.tap(find.text('Unblock').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Unblock').last);
    await tester.pump();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SampleApp)),
    );
    unawaited(container.read(authSessionProvider.notifier).logout());
    await tester.pump(const Duration(seconds: 1));
    server.hold!.complete();
    await tester.pumpAndSettle();
    expect(location(tester), '/login');
    expect(find.text('Alice'), findsNothing);

    await _signIn(tester, 'ben');
    await _openBlockedList(tester);
    expect(find.text('Cara'), findsOneWidget);
    expect(find.text('Alice'), findsNothing);
    expect(find.text('Bob'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
