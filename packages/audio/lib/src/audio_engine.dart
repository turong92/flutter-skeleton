import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bgm_source.dart';

/// The boundary over the sound player, so tests run without a platform. Sound
/// effects are Flutter assets, named as in `pubspec.yaml` without the
/// `assets/` folder `audioplayers` adds (`audio/tap.wav` =
/// `assets/audio/tap.wav`); the music is a [BgmSource].
abstract class AudioEngine {
  /// Play [source] at [volume], replacing the music that plays: on a loop when
  /// [loop], else once (then [bgmEnded] says so).
  Future<void> startBgm(BgmSource source, double volume, {bool loop = true});

  /// The music that plays reached its end (`false`; a looping track too, each
  /// time it turns round) or broke off with an error (`true`).
  Stream<bool> get bgmEnded;
  Future<void> setBgmVolume(double volume);

  /// Loop the music that plays, or let it end (see [startBgm]) — no restart.
  Future<void> setBgmLoop(bool loop);
  Future<void> pauseBgm();
  Future<void> resumeBgm();
  Future<void> stopBgm();

  /// Play a short sound once; calls overlap.
  Future<void> playSfx(String asset, double volume);

  Future<void> dispose();
}

final audioEngineProvider = Provider<AudioEngine>(
  (ref) => AudioplayersEngine(),
);

/// The session of a game's music (see README): iOS `ambient` (follows the
/// silent switch, mixes with other apps' music), Android game usage that does
/// not take the audio focus from other apps.
final ambientAudioContext = AudioContext(
  iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  android: const AudioContextAndroid(
    usageType: AndroidUsageType.game,
    contentType: AndroidContentType.music,
    audioFocus: AndroidAudioFocus.none,
  ),
);

/// [AudioEngine] over `audioplayers`: one player for the music, and
/// up to four players per effect file, used in turn.
class AudioplayersEngine implements AudioEngine {
  AudioplayersEngine({AudioContext? context})
    : _context = context ?? ambientAudioContext {
    _subscriptions = [
      _bgm.onPlayerComplete.listen((_) => _ended.add(false)),
      // a failure of the platform comes down the event stream as an error
      _bgm.eventStream.listen(null, onError: (Object _) => _ended.add(true)),
    ];
  }

  final AudioContext _context;
  final _bgm = AudioPlayer();
  final _ended = StreamController<bool>.broadcast();
  late final List<StreamSubscription<void>> _subscriptions;
  final _sfx = <String, List<AudioPlayer>>{};
  static const _maxSfxAtOnce = 4;
  Future<void>? _ready;

  /// The session is set on the music player itself: a player copies the
  /// default context when it is made, so the global one comes too late for it.
  /// A failed setup is tried again by the next call.
  Future<void> _ensureReady() => _ready ??= _setUp().onError((e, s) {
    _ready = null;
    Error.throwWithStackTrace(e!, s);
  });

  Future<void> _setUp() async {
    await AudioPlayer.global.setAudioContext(_context);
    await _bgm.setAudioContext(_context);
  }

  @override
  Stream<bool> get bgmEnded => _ended.stream;

  @override
  Future<void> startBgm(
    BgmSource source,
    double volume, {
    bool loop = true,
  }) async {
    await _ensureReady();
    await _bgm.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await _bgm.play(
      source.isFile ? DeviceFileSource(source.path) : AssetSource(source.path),
      volume: volume,
    );
  }

  @override
  Future<void> setBgmVolume(double volume) => _bgm.setVolume(volume);

  @override
  Future<void> setBgmLoop(bool loop) =>
      _bgm.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);

  @override
  Future<void> pauseBgm() => _bgm.pause();

  @override
  Future<void> resumeBgm() => _bgm.resume();

  @override
  Future<void> stopBgm() => _bgm.stop();

  @override
  Future<void> playSfx(String asset, double volume) async {
    await _ensureReady();
    final players = _sfx.putIfAbsent(asset, () => []);
    var player = players
        .where((p) => p.state != PlayerState.playing)
        .firstOrNull;
    if (player == null) {
      // A fifth sound of one file at once is dropped: the players are made
      // once, so nothing grows with the number of calls.
      if (players.length >= _maxSfxAtOnce) return;
      player = AudioPlayer();
      players.add(player);
      await player.setAudioContext(_context);
    }
    await player.play(AssetSource(asset), volume: volume);
  }

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _ended.close();
    final all = [_bgm, for (final players in _sfx.values) ...players];
    _sfx.clear();
    for (final player in all) {
      try {
        await player.dispose();
      } on Object {
        // go on with the others
      }
    }
  }
}
