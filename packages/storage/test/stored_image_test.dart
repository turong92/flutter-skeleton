import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_storage/skeleton_storage.dart';

void main() {
  testWidgets('decodes at the width given, else the picture as it is', (
    tester,
  ) async {
    Future<ImageProvider> drawn(StoredImage image) async {
      await tester.pumpWidget(MaterialApp(home: image));
      return tester.widget<Image>(find.byType(Image)).image;
    }

    const url = 'https://cdn.example.com/a.jpg';
    expect(await drawn(const StoredImage(url: url)), const NetworkImage(url));
    final sized = await drawn(const StoredImage(url: url, decodeWidth: 300));
    expect((sized as ResizeImage).width, 300);
    expect(sized.height, isNull);
    expect(sized.imageProvider, const NetworkImage(url));
  });

  test('a path address is taken from the host of the API', () {
    expect(
      resolveStoredUrl('/files/public/a.jpg', 'https://api.example.com/api/v1'),
      'https://api.example.com/files/public/a.jpg',
    );
  });

  test('a full address stays as it is', () {
    expect(
      resolveStoredUrl(
        'https://cdn.example.com/a.jpg?x=1',
        'https://api.example.com/api/v1',
      ),
      'https://cdn.example.com/a.jpg?x=1',
    );
  });
}
