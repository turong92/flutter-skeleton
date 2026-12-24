import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_storage/skeleton_storage.dart';

import 'support/fakes.dart';

Future<List<String>> pumpField(
  WidgetTester tester,
  FakeStorage server, {
  List<UploadFile> picks = const [],
  List<String> initial = const [],
  int max = 10,
  StorageFileRules rules = const StorageFileRules(),
}) async {
  var keys = initial;
  late StateSetter rebuild;
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return ImageUploadField(
              uploader: server.uploader(rules: rules),
              value: keys,
              max: max,
              pickPhotos: (limit) async => picks.take(limit).toList(),
              labels: const ImageUploadLabels(
                reasons: {'SIZE_TOO_LARGE': 'Too big.'},
              ),
              onChanged: (next) => rebuild(() => keys = next),
            );
          },
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const ValueKey('photo-add')));
  await tester.pumpAndSettle();
  return keys;
}

MemoryUpload photo(String name, [int size = 100]) =>
    MemoryUpload(name, 'image/png', Uint8List(size));

/// A 1x1 GIF of two frames.
final twoFrames = Uint8List.fromList([
  ...'GIF89a'.codeUnits, 1, 0, 1, 0, 0x80, 0, 0, 0, 0, 0, 255, 255, 255, //
  for (final color in [0x44, 0x4c]) ...[
    0x21, 0xf9, 4, 0, 10, 0, 0, 0, //
    0x2c, 0, 0, 0, 0, 1, 0, 1, 0, 0, 2, 2, color, 1, 0, //
  ],
  0x3b,
]);

/// Pictures are decoded outside the fake clock: gives them the time.
Future<void> decodePictures(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets(
    'a picked photo is uploaded and its key is handed to the parent',
    (tester) async {
      final server = FakeStorage();
      await pumpField(tester, server, picks: [photo('a.png'), photo('b.png')]);

      final field = tester.widget<ImageUploadField>(
        find.byType(ImageUploadField),
      );
      expect(field.value, ['u/1/a.png', 'u/1/b.png']);
      expect(server.puts, hasLength(2));
      expect(find.byKey(const ValueKey('photo-remove')), findsNWidgets(2));
    },
  );

  testWidgets('an uploaded photo is kept as a small preview, not as the file', (
    tester,
  ) async {
    final png = await tester.runAsync(() async {
      final image = await createTestImage(width: 1024, height: 768);
      final data = await image.toByteData(format: ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    final server = FakeStorage();
    await pumpField(
      tester,
      server,
      picks: [MemoryUpload('a.png', 'image/png', png!)],
    );
    await decodePictures(tester);

    final tile = find.byKey(const ValueKey('photo-u/1/a.png'));
    final drawn = tester.widget<Image>(
      find.descendant(of: tile, matching: find.byType(Image)),
    );
    final kept =
        ((drawn.image as ResizeImage).imageProvider as MemoryImage).bytes;
    expect(kept, isNot(same(png)));
    final size = await tester.runAsync(() async {
      final image = await decodeImageFromList(kept);
      return (image.width, image.height);
    });
    expect(size, (256, 192));
    expect(server.putBodies.single, png, reason: 'the whole file is sent');
  });

  testWidgets('a photo that cannot be decoded shows the broken picture', (
    tester,
  ) async {
    await pumpField(tester, FakeStorage(), picks: [photo('a.png')]);
    await decodePictures(tester);

    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
  });

  testWidgets('a moving picture is kept whole so that it moves', (
    tester,
  ) async {
    await pumpField(
      tester,
      FakeStorage(),
      picks: [MemoryUpload('a.gif', 'image/gif', twoFrames)],
    );
    await decodePictures(tester);

    final drawn = tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect((drawn.imageProvider as MemoryImage).bytes, same(twoFrames));
  });

  testWidgets('after a failed upload the same photo can be sent again whole', (
    tester,
  ) async {
    final server = FakeStorage()..putStatus = 500;
    final picked = MemoryUpload(
      'a.png',
      'image/png',
      Uint8List.fromList([for (var i = 0; i < 100; i++) i]),
    );
    await pumpField(tester, server, picks: [picked]);
    expect(find.text(const ImageUploadLabels().failed), findsOneWidget);

    server.putStatus = 200;
    await tester.tap(find.byKey(const ValueKey('photo-add')));
    await tester.pumpAndSettle();

    final field = tester.widget<ImageUploadField>(
      find.byType(ImageUploadField),
    );
    expect(field.value, ['u/1/a.png']);
    expect(server.putBodies.last, picked.bytes);
  });

  testWidgets('removing a photo takes its key out', (tester) async {
    final server = FakeStorage();
    await pumpField(tester, server, picks: [photo('a.png')]);

    await tester.tap(find.byKey(const ValueKey('photo-remove')));
    await tester.pumpAndSettle();

    final field = tester.widget<ImageUploadField>(
      find.byType(ImageUploadField),
    );
    expect(field.value, isEmpty);
  });

  testWidgets('a refused file shows its reason and adds no key', (
    tester,
  ) async {
    final server = FakeStorage();
    await pumpField(
      tester,
      server,
      picks: [photo('big.png', 500)],
      rules: const StorageFileRules(maxSizeBytes: 100),
    );

    expect(find.text('Too big.'), findsOneWidget);
    final field = tester.widget<ImageUploadField>(
      find.byType(ImageUploadField),
    );
    expect(field.value, isEmpty);
    expect(server.puts, isEmpty);
  });

  testWidgets('the parent is told while an upload runs', (tester) async {
    final server = FakeStorage();
    final busy = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ImageUploadField(
            uploader: server.uploader(),
            value: const [],
            onChanged: (_) {},
            onBusyChanged: busy.add,
            pickPhotos: (limit) async => [photo('a.png')],
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('photo-add')));
    await tester.pumpAndSettle();

    expect(busy, [true, false]);
  });

  testWidgets('at the limit the add button is off', (tester) async {
    final server = FakeStorage();
    await pumpField(
      tester,
      server,
      initial: ['u/1/x.png'],
      max: 1,
      picks: [photo('a.png')],
    );

    expect(find.text('No more photos can be added.'), findsOneWidget);
    expect(server.puts, isEmpty);
  });
}
