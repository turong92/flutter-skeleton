/// Where a music track is: a Flutter asset the app ships, or a file on the
/// device (a track the app downloaded).
class BgmSource {
  /// A Flutter asset, named as in `pubspec.yaml` without the `assets/` folder
  /// `audioplayers` adds (`audio/theme.mp3` = `assets/audio/theme.mp3`).
  const BgmSource.asset(this.path) : isFile = false;

  /// A file on the device, by its absolute path.
  const BgmSource.file(this.path) : isFile = true;

  final String path;
  final bool isFile;

  @override
  bool operator ==(Object other) =>
      other is BgmSource && other.path == path && other.isFile == isFile;

  @override
  int get hashCode => Object.hash(path, isFile);

  @override
  String toString() => isFile ? 'file:$path' : path;
}
