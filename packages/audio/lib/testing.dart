/// Test doubles for apps that test against `audio`: import from tests only
/// (`package:skeleton_audio/testing.dart`).
library;

import 'dart:async';

import 'src/audio_engine.dart';
import 'src/audio_settings.dart';
import 'src/audio_settings_store.dart';
import 'src/bgm_source.dart';

/// A store that keeps the settings in memory; [saved] is the last one written.
class MemoryAudioSettingsStore implements AudioSettingsStore {
  MemoryAudioSettingsStore([this.saved]);

  AudioSettings? saved;

  @override
  Future<AudioSettings> load() async => saved ?? const AudioSettings();

  @override
  Future<void> save(AudioSettings settings) async => saved = settings;
}

/// An engine that plays nothing and writes down what it was asked, one line
/// each: `startBgm <source> <volume>` (a device file shows as `file:<path>`,
/// a track that plays once has ` once` after it), `setBgmVolume <v>`,
/// `setBgmLoop <bool>`, `pauseBgm`, `resumeBgm`, `stopBgm`, `sfx <asset> <volume>`.
class FakeAudioEngine implements AudioEngine {
  final calls = <String>[];

  /// The next `startBgm` throws (and is not written down).
  bool failNextStart = false;

  /// Every `startBgm` of one of these throws (and is not written down), and
  /// `bgmEnded` says `true` too, as the real player does.
  final failingSources = <BgmSource>{};

  /// How many times `startBgm` was called, the ones that threw too.
  int startAttempts = 0;

  final _ended = StreamController<bool>.broadcast();

  /// The music that plays reached its end.
  void completeBgm() => _ended.add(false);

  /// The music that plays broke off with an error.
  void failBgm() => _ended.add(true);

  @override
  Stream<bool> get bgmEnded => _ended.stream;

  @override
  Future<void> startBgm(
    BgmSource source,
    double volume, {
    bool loop = true,
  }) async {
    startAttempts++;
    if (failNextStart || failingSources.contains(source)) {
      failNextStart = false;
      // as audioplayers does: the failure is an error event too
      failBgm();
      throw StateError('the player could not start');
    }
    calls.add('startBgm $source $volume${loop ? '' : ' once'}');
  }

  @override
  Future<void> setBgmLoop(bool loop) async => calls.add('setBgmLoop $loop');

  @override
  Future<void> setBgmVolume(double volume) async =>
      calls.add('setBgmVolume $volume');

  @override
  Future<void> pauseBgm() async => calls.add('pauseBgm');

  @override
  Future<void> resumeBgm() async => calls.add('resumeBgm');

  @override
  Future<void> stopBgm() async => calls.add('stopBgm');

  @override
  Future<void> playSfx(String asset, double volume) async =>
      calls.add('sfx $asset $volume');

  @override
  Future<void> dispose() => _ended.close();
}
