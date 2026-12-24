import 'package:flutter/material.dart';

import 'stored_image.dart';

/// A [StoredImage] that keeps the picture it has drawn while a new address
/// loads. A signed address changes every time the server is asked again; the
/// plain image would show its waiting box in between and the picture would
/// blink. The new address is fetched ahead, and the picture is swapped when it
/// is there (or has failed, so the failure shows).
class HeldImage extends StatefulWidget {
  const HeldImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.semanticLabel,
    this.decodeWidth,
  });

  final String url;
  final int? width;
  final int? height;
  final BoxFit fit;
  final String? semanticLabel;

  /// As [StoredImage.decodeWidth]; the new address is fetched ahead at the
  /// same size.
  final int? decodeWidth;

  @override
  State<HeldImage> createState() => _HeldImageState();
}

class _HeldImageState extends State<HeldImage> {
  late var _shown = _wanted;

  ({String url, int? decodeWidth}) get _wanted =>
      (url: widget.url, decodeWidth: widget.decodeWidth);

  @override
  void didUpdateWidget(HeldImage old) {
    super.didUpdateWidget(old);
    if (widget.url != old.url || widget.decodeWidth != old.decodeWidth) {
      _swapWhenLoaded();
    }
  }

  Future<void> _swapWhenLoaded() async {
    final wanted = _wanted;
    // the very provider StoredImage draws with, so it is not decoded again
    final image = ResizeImage.resizeIfNeeded(
      wanted.decodeWidth,
      null,
      NetworkImage(wanted.url),
    );
    var failed = false;
    await precacheImage(image, context, onError: (_, _) => failed = true);
    // The same picture at another size (the phone was turned): a signed address
    // may be over by now, and what is drawn is better than a broken picture.
    if (failed && wanted.url == _shown.url) return;
    // A newer address may have come while this one loaded: it wins.
    if (mounted && _wanted == wanted) setState(() => _shown = wanted);
  }

  @override
  Widget build(BuildContext context) => StoredImage(
    url: _shown.url,
    decodeWidth: _shown.decodeWidth,
    width: widget.width,
    height: widget.height,
    fit: widget.fit,
    semanticLabel: widget.semanticLabel,
  );
}
