import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_board/skeleton_board.dart';

import 'support/fake_board.dart';
import 'support/pump.dart';

Widget _view() => PostDetailView(
  board: 'general',
  postId: 1,
  onEdit: (_) {},
  onDeleted: () {},
  postActions: (context, post) => Text('post menu ${post.id}'),
  commentActions: (context, post, comment) =>
      Text('comment menu ${comment.id}'),
);

void main() {
  testWidgets("the app's places are on what somebody else wrote only", (
    tester,
  ) async {
    final server = FakeBoard()
      ..comments = [
        commentJson(11),
        commentJson(12, mine: true),
        commentJson(13, body: null, status: 'DELETED'),
      ];
    await pumpBoard(tester, server, _view());
    expect(find.text('post menu 1'), findsOneWidget);
    expect(find.text('comment menu 11'), findsOneWidget);
    expect(find.text('comment menu 12'), findsNothing);
    expect(find.text('comment menu 13'), findsNothing);
  });

  testWidgets('my own post has no such place', (tester) async {
    final server = FakeBoard()..detail = postJson(1, body: 'b', mine: true);
    await pumpBoard(tester, server, _view());
    expect(find.text('post menu 1'), findsNothing);
  });

  testWidgets('a comment of a blocked person keeps its place and its replies, '
      'with nothing to press', (tester) async {
    final server = FakeBoard()
      ..comments = [
        {
          ...commentJson(
            11,
            body: null,
            replies: [
              commentJson(12, body: 'an answer', parentId: 11, depth: 1),
            ],
          ),
          'authorName': null,
        },
      ];
    await pumpBoard(tester, server, _view());
    expect(find.text('A comment by someone you blocked.'), findsOneWidget);
    expect(find.textContaining('Unknown'), findsNothing);
    expect(find.text('comment menu 11'), findsNothing);
    expect(find.byKey(const ValueKey('reply-11')), findsNothing);
    expect(find.text('an answer'), findsOneWidget);
    expect(find.byKey(const ValueKey('reply-12')), findsOneWidget);
  });

  test('what reports hid gets its own sentence when the author shows it', () {
    final error = ApiRequestError(
      ApiError(code: 'BOARD.HIDDEN_BY_REPORTS', title: 'x', status: 409),
    );
    expect(
      const BoardLabels().errorText(error, 'other'),
      const BoardLabels().hiddenByReports,
    );
  });
}
