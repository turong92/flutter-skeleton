import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_storage/skeleton_storage.dart';

List<String> _networkUrls(WidgetTester t) => [
  for (final i in t.widgetList<Image>(find.byType(Image)))
    if (i.image is NetworkImage) (i.image as NetworkImage).url,
];

void main() {
  testWidgets('keeps the picture drawn while a new signed address loads, '
      'then swaps', (t) async {
    final next = Completer<ImageInfo>();
    imageCache.clear();
    addTearDown(imageCache.clear);
    imageCache.putIfAbsent(
      const NetworkImage('https://cdn.example.com/new'),
      () => OneFrameImageStreamCompleter(next.future),
    );
    Future<void> show(String url) =>
        t.pumpWidget(MaterialApp(home: HeldImage(url: url)));

    await show('https://cdn.example.com/old');
    expect(_networkUrls(t), ['https://cdn.example.com/old']);

    await show('https://cdn.example.com/new');
    await t.pump();
    expect(_networkUrls(t), [
      'https://cdn.example.com/old',
    ], reason: 'the new one is not there yet');

    final image = await t.runAsync(() => createTestImage(width: 1, height: 1));
    next.complete(ImageInfo(image: image!));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump();
    expect(_networkUrls(t), ['https://cdn.example.com/new']);
  });

  testWidgets('fetches ahead at the size it draws, so the swap is instant', (
    t,
  ) async {
    const next = ResizeImage(
      NetworkImage('https://cdn.example.com/new'),
      width: 300,
    );
    final loaded = Completer<ImageInfo>();
    imageCache.clear();
    addTearDown(imageCache.clear);
    final key = await next.obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(loaded.future),
    );
    Future<void> show(String url) =>
        t.pumpWidget(MaterialApp(home: HeldImage(url: url, decodeWidth: 300)));
    ImageProvider drawn() => t.widget<Image>(find.byType(Image)).image;

    await show('https://cdn.example.com/old');
    final old = drawn();
    await show('https://cdn.example.com/new');
    await t.pump();
    expect(drawn(), old, reason: 'the one at this size is not there yet');

    final image = await t.runAsync(() => createTestImage(width: 1, height: 1));
    loaded.complete(ImageInfo(image: image!));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump();
    expect(await drawn().obtainKey(ImageConfiguration.empty), key);
    expect(
      t.widget<RawImage>(find.byType(RawImage)).image,
      isNotNull,
      reason: 'no waiting box in between',
    );
  });

  testWidgets('keeps the picture drawn while another size of it loads', (
    t,
  ) async {
    Future<void> show(int width) => t.pumpWidget(
      MaterialApp(
        home: HeldImage(url: 'https://cdn.example.com/a', decodeWidth: width),
      ),
    );
    ResizeImage drawn() =>
        t.widget<Image>(find.byType(Image)).image as ResizeImage;

    final loaded = Completer<ImageInfo>();
    imageCache.clear();
    addTearDown(imageCache.clear);
    final key = await const ResizeImage(
      NetworkImage('https://cdn.example.com/a'),
      width: 600,
    ).obtainKey(ImageConfiguration.empty);
    imageCache.putIfAbsent(
      key,
      () => OneFrameImageStreamCompleter(loaded.future),
    );

    await show(300);
    await show(600);
    await t.pump();
    expect(drawn().width, 300);

    final image = await t.runAsync(() => createTestImage(width: 1, height: 1));
    loaded.complete(ImageInfo(image: image!));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump();
    expect(drawn().width, 600);
  });

  testWidgets('keeps the picture drawn when another size of it fails', (
    t,
  ) async {
    Future<void> show(int width) => t.pumpWidget(
      MaterialApp(
        home: HeldImage(url: 'https://cdn.example.com/a', decodeWidth: width),
      ),
    );
    await show(300);
    await show(600);
    // the test client answers 400 to every picture
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    while (t.takeException() != null) {}

    final drawn = t.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect(drawn.width, 300);
  });

  testWidgets('hands its size and label on to the picture', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: HeldImage(
          url: 'https://cdn.example.com/a',
          width: 4,
          height: 3,
          semanticLabel: 'a walk',
        ),
      ),
    );
    final ratio = t.widget<AspectRatio>(find.byType(AspectRatio));
    expect(ratio.aspectRatio, closeTo(4 / 3, 0.001));
    expect(t.widget<Image>(find.byType(Image)).semanticLabel, 'a walk');
  });
}
