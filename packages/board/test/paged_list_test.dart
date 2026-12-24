import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_board/skeleton_board.dart';

import 'support/fake_board.dart';
import 'support/pump.dart';

ProviderContainer _containerOf(FakeBoard server) => ProviderContainer(
  overrides: [boardApiProvider.overrideWithValue(server.api)],
);

void main() {
  final posts = boardPostListProvider('general');

  test(
    'a list invalidated while the next page loads drops that page',
    () async {
      final server = FakeBoard()
        ..postPages = [
          [postJson(1)],
          [postJson(2)],
        ];
      final container = _containerOf(server);
      addTearDown(container.dispose);
      container.listen(posts, (_, _) {});
      await container.read(posts.future);

      final loading = container.read(posts.notifier).loadMore();
      container.invalidate(posts);
      final fresh = container.read(posts.future);
      await loading;
      await fresh;

      final state = container.read(posts).requireValue;
      expect(state.items.map((p) => p.id), [1]);
      expect(state.loadingMore, false);
    },
  );

  test('a next page asked for while the list is read again does not bring the '
      'old rows back', () async {
    final server = FakeBoard()
      ..postPages = [
        [postJson(1)],
        [postJson(2)],
      ];
    final container = _containerOf(server);
    addTearDown(container.dispose);
    container.listen(posts, (_, _) {});
    await container.read(posts.future);

    server.postPages = [
      [postJson(9)],
      [postJson(2)],
    ];
    container.invalidate(posts);
    final fresh = container.read(posts.future);
    final loading = container.read(posts.notifier).loadMore();
    await fresh;
    await loading;

    final state = container.read(posts).requireValue;
    expect(state.items.map((p) => p.id), [9]);
    expect(state.loadingMore, false);
  });

  test('a list closed while the next page loads raises nothing', () async {
    for (final failing in [false, true]) {
      final server = FakeBoard()
        ..postPages = [
          [postJson(1)],
          [postJson(2)],
        ]
        ..respond = (o) => failing && o.queryParameters['page'] == 1
            ? errorBody(500, 'COMMON.INTERNAL')
            : null;
      final container = _containerOf(server);
      container.listen(posts, (_, _) {});
      await container.read(posts.future);

      final loading = container.read(posts.notifier).loadMore();
      container.dispose();

      await expectLater(loading, completes);
    }
  });

  test(
    'a post pushed onto the next page by a new one is not shown twice',
    () async {
      final server = FakeBoard()
        ..postPages = [
          [postJson(3), postJson(2)],
          [postJson(2), postJson(1)],
        ];
      final container = _containerOf(server);
      addTearDown(container.dispose);
      container.listen(posts, (_, _) {});
      await container.read(posts.future);

      await container.read(posts.notifier).loadMore();

      expect(container.read(posts).requireValue.items.map((p) => p.id), [
        3,
        2,
        1,
      ]);
    },
  );

  test(
    'a comment that comes again on the next page is not shown twice',
    () async {
      final server = FakeBoard()
        ..respond = (o) {
          if (o.path != '/boards/general/posts/1/comments') return null;
          final first = o.queryParameters['page'] == 0;
          return pageBody(
            first
                ? [commentJson(1), commentJson(2)]
                : [commentJson(2), commentJson(3)],
            hasNext: first,
          );
        };
      final container = _containerOf(server);
      addTearDown(container.dispose);
      final comments = boardCommentsProvider((board: 'general', postId: 1));
      container.listen(comments, (_, _) {});
      await container.read(comments.future);

      await container.read(comments.notifier).loadMore();

      expect(container.read(comments).requireValue.items.map((c) => c.id), [
        1,
        2,
        3,
      ]);
    },
  );
}
