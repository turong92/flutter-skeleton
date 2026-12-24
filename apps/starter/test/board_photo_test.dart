// #file board storage
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_board/skeleton_board.dart';
import 'package:skeleton_storage/skeleton_storage.dart';
import 'package:starter/screens/board_screens.dart';

const _meta = {'timestamp': '2026-01-01T00:00:00Z'};

const _config = {
  'reactionTypes': <String>[],
  'reactionMode': 'SINGLE',
  'maxCommentDepth': 2,
  'titleMaxLength': 40,
  'bodyMaxLength': 200,
  'commentMaxLength': 100,
  'maxPageSize': 50,
  'canModerate': false,
  'authorRequired': false,
  'guestEnabled': true,
  'guestSecret': 'PASSWORD',
  'guestNameMaxLength': 20,
  'captchaRequired': false,
  'commentMaxAttachments': 0,
};

/// A post with a converted photo, one with only an address, and one the
/// server gives a signed address for.
const _post = {
  'id': 1,
  'boardCode': 'general',
  'authorId': 'acc_other',
  'title': 'Title',
  'excerpt': 'excerpt',
  'body': 'Body',
  'status': 'PUBLISHED',
  'pinned': false,
  'viewCount': 0,
  'commentCount': 0,
  'reactionCounts': <String, int>{},
  'myReactions': <String>[],
  'attachmentCount': 3,
  'attachments': ['k1', 'k2', 'k3'],
  'attachmentImages': {
    'k1': {
      'thumb': 'https://cdn.example.com/1t.jpg',
      'display': 'https://cdn.example.com/1.jpg',
      'width': 1600,
      'height': 400,
    },
  },
  'attachmentUrls': {'k2': 'https://cdn.example.com/2.jpg'},
  'createdAt': '2026-01-01T00:00:00Z',
  'updatedAt': '2026-01-01T00:00:00Z',
  'authorDeleted': false,
  'authorName': 'Alice',
  'authorTag': '0001',
  'mine': true,
  'authorGuest': false,
};

final _server = FakeAdapter((o) {
  Object value(Object? v) => {'value': v, 'meta': _meta};
  if (o.path == '/boards/config') return FakeAdapter.json(200, value(_config));
  if (o.path.endsWith('/comments')) {
    return FakeAdapter.json(200, {
      'values': <Object>[],
      'pagination': {
        'page': 0,
        'size': 20,
        'totalElements': 0,
        'totalPages': 1,
        'hasNext': false,
        'hasPrevious': false,
      },
      'meta': _meta,
    });
  }
  if (o.path.endsWith('/attachments')) {
    return FakeAdapter.json(
      200,
      value({'url': 'https://cdn.example.com/3.jpg', 'expiresInSeconds': 60}),
    );
  }
  return FakeAdapter.json(200, value(_post));
});

/// Decode width by address of the pictures on screen.
Map<String, int?> _decodeWidths(WidgetTester tester) => {
  for (final image in tester.widgetList<Image>(find.byType(Image)))
    if (image.image case ResizeImage(
      :final width,
      imageProvider: NetworkImage(:final url),
    ))
      url: width
    else if (image.image case NetworkImage(:final url))
      url: null,
};

void main() {
  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          boardApiProvider.overrideWithValue(
            BoardApi(ApiClient(baseUrl: 'http://x/api/v1', adapter: _server)),
          ),
          uploaderProvider.overrideWithValue(
            Uploader(
              api: StorageApi(
                ApiClient(baseUrl: 'http://x/api/v1', adapter: _server),
              ),
            ),
          ),
        ],
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the photos of a post are decoded for the screen width', (
    tester,
  ) async {
    await pump(tester, const PostDetailScreen(postId: 1));

    // 400 x 3 = 1200 pixels, rounded up to a step of 256
    expect(_decodeWidths(tester), {
      'https://cdn.example.com/1.jpg': 1280,
      'https://cdn.example.com/2.jpg': 1280,
      'https://cdn.example.com/3.jpg': 1280,
    });
  });

  testWidgets('the tiles of the editor are decoded for the tile', (
    tester,
  ) async {
    await pump(tester, PostEditorScreen(post: PostDetail.fromJson(_post)));

    // twice the 96 x 3 of the tile: it crops a wide photo to its height
    expect(_decodeWidths(tester), {
      'https://cdn.example.com/1t.jpg': 576,
      'https://cdn.example.com/2.jpg': 576,
    });
  });
}
