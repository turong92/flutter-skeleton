import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio_engine.dart';
import 'audio_settings.dart';
import 'audio_settings_providers.dart';
import 'bgm_source.dart';

/// How long the music takes to fade out and in when the track changes.
final audioFadeProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 400),
);

/// What the app calls to make sound. Read it once where the app starts, so the
/// app lifecycle is followed from the first frame.
final audioProvider = Provider<Audio>((ref) {
  final audio = Audio._(
    ref.watch(audioEngineProvider),
    ref.watch(audioFadeProvider),
    ref.read(audioSettingsProvider),
  );
  ref.listen(audioSettingsProvider, (_, next) => audio._settingsChanged(next));
  ref.onDispose(audio._dispose);
  return audio;
});

/// Music and effects, held to the person's [AudioSettings] and to the app's
/// state: music asked for while it is switched off, turned down to 0 or the app
/// is in the background does not reach the player, and plays when it may.
class Audio with WidgetsBindingObserver {
  Audio._(this._engine, this._fade, this._settings) {
    final binding = WidgetsBinding.instance..addObserver(this);
    // the app may already be in the background when this is made
    _background = _inBackground(binding.lifecycleState);
    _ended = _engine.bgmEnded.listen(_bgmEnded);
  }

  static bool _inBackground(AppLifecycleState? state) =>
      state == AppLifecycleState.paused || state == AppLifecycleState.hidden;

  final AudioEngine _engine;
  final Duration _fade;
  AudioSettings _settings;

  late final StreamSubscription<bool> _ended;
  List<BgmSource> _list = const []; // what the app asked for
  int _index = 0; // the track of [_list] that is wanted now
  int _gen = 0; // counts the starts: an end event of an older track is stale
  bool _starting = false; // a start is in flight: it reports its own failure
  int _failures = 0; // tracks of [_list] that failed since the last ask or end
  BgmSource? _loaded; // what the player holds
  // [_loaded] as the app sees it: it keeps the track that just ended until the
  // next one has started, so a screen that names it does not blink.
  final _current = ValueNotifier<BgmSource?>(null);
  bool _loadedLoop = true; // the player holds it on a loop
  bool _paused = false; // the player holds it paused
  double _volume = 0; // the volume the player is at
  bool _background = false;
  Future<void> _tail = Future.value();

  BgmSource? get _wanted => _list.isEmpty ? null : _list[_index];

  /// The track the player holds now, for a screen that names it; null when
  /// nothing plays (it is stopped, switched off, turned to 0 or has failed).
  /// Kept while the app is paused in the background.
  ValueListenable<BgmSource?> get currentBgm => _current;

  /// Play the asset [asset] as the background music, on a loop; the track that
  /// plays now fades out first. The same track again does nothing.
  Future<void> playBgm(String asset) => playBgmList([BgmSource.asset(asset)]);

  /// Play [tracks] in the given order (the app shuffles, not this): when one
  /// ends the next starts, after the last the first again. One track loops.
  /// Starts at [startAt]; when null, the same list that plays already goes on
  /// where it is, any other starts at its first track. A track that fails to
  /// start or breaks off is skipped; when every track of the list has failed
  /// it stops trying until it is asked again. An empty list is [stopBgm].
  Future<void> playBgmList(List<BgmSource> tracks, {int? startAt}) {
    final asked = List<BgmSource>.unmodifiable(tracks);
    // the list changes in its turn of the queue, never under a change that runs
    return _reconcile(
      before: () async {
        final same = listEquals(asked, _list);
        _list = asked;
        _index = asked.isEmpty
            ? 0
            : (startAt ?? (same ? _index : 0)).clamp(0, asked.length - 1);
        _failures = 0;
        return true;
      },
    );
  }

  /// Skip to the next track of the list (the first after the last). Nothing
  /// when the list has fewer than two tracks.
  Future<void> nextBgm() => _reconcile(
    before: () async {
      if (_list.length < 2) return false;
      _index = (_index + 1) % _list.length;
      _failures = 0;
      return true;
    },
  );

  /// End the music (it fades out).
  Future<void> stopBgm() => _reconcile(
    before: () async {
      _list = const [];
      _index = 0;
      return true;
    },
  );

  /// Play a short sound; calls overlap. Nothing when effects are off or at 0,
  /// or while the app is in the background. Never throws.
  Future<void> playSfx(String asset) async {
    if (!_settings.sfxAudible || _background) return;
    try {
      await _engine.playSfx(asset, _settings.sfxVolume);
    } on Object catch (e) {
      debugPrint('skeleton_audio: sound effect $asset failed: $e');
    }
  }

  void _settingsChanged(AudioSettings next) {
    _settings = next;
    _reconcile();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `inactive` is a call, the control center, a dialog: the music goes on.
    if (_inBackground(state)) {
      _background = true;
    } else if (state == AppLifecycleState.resumed) {
      _background = false;
    } else {
      return;
    }
    _reconcile();
  }

  Future<void> _dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _ended.cancel();
    await _tail;
    await _engine.dispose();
    _current.dispose();
  }

  /// The track the player holds ended or broke off. Only counts while it plays
  /// (a stale event of a track that was replaced does not), and a looping
  /// single track turning round is not an end.
  Future<bool> _trackEnded(bool failed, int gen) async {
    if (gen != _gen ||
        _loaded == null ||
        _paused ||
        _background ||
        _list.isEmpty) {
      return false;
    }
    if (!failed) {
      if (_loadedLoop) return false;
      _failures = 0;
      _index = (_index + 1) % _list.length;
    } else if (!_skipFailed()) {
      // every track failed: no use going round again
      _loaded = null;
      _current.value = null;
      await _engine.stopBgm();
      return false;
    }
    _loaded = null; // it is over: nothing to fade out
    return true;
  }

  void _bgmEnded(bool failed) {
    // A start that fails says so by throwing; the error event of the player
    // that comes with it is the same failure.
    if (_starting) return;
    final gen = _gen; // the track that ended is the one of this count
    _reconcile(before: () => _trackEnded(failed, gen));
  }

  /// Count the track that failed and move to the next. False when this was the
  /// last of the list to fail: the caller gives up.
  bool _skipFailed() {
    if (++_failures >= _list.length) {
      _index = 0; // asked again later, it starts from the first
      return false;
    }
    _index = (_index + 1) % _list.length;
    return true;
  }

  // One change at a time, each looking at what is wanted when its turn comes.
  // [before] runs in its turn, first, and says (false) that there is nothing
  // to do after all. A failure is written to the log and not thrown: a caller
  // that does not await must not get an uncaught error, and the next call
  // tries again.
  Future<void> _reconcile({Future<bool> Function()? before}) {
    final run = _tail
        .then((_) async {
          if (before != null && !await before()) return;
          await _apply();
        })
        .catchError((Object e) {
          debugPrint('skeleton_audio: the music could not be changed: $e');
        });
    _tail = run;
    return run;
  }

  /// The music may not play now (background, switched off or turned to 0).
  bool get _muted => _background || !_settings.bgmAudible;

  Future<void> _apply() async {
    final want = _wanted;
    final settings = _settings;
    if (want == null || !settings.bgmAudible) {
      if (_loaded == null) return;
      if (want == null && !_muted && !_paused) {
        if (!await _ramp(0)) return _apply();
      }
      _loaded = null;
      _current.value = null;
      _paused = false;
      await _engine.stopBgm();
      return;
    }
    if (_background) {
      if (_loaded != null && !_paused) {
        _paused = true;
        await _engine.pauseBgm();
      }
      return;
    }
    final loop = _list.length == 1;
    if (_loaded == want) {
      if (_loadedLoop != loop) {
        await _engine.setBgmLoop(loop);
        _loadedLoop = loop;
      }
      if (_paused) {
        _paused = false;
        await _engine.resumeBgm();
      }
      if (_volume != settings.bgmVolume) await _setVolume(settings.bgmVolume);
      return;
    }
    if (_loaded != null && !_paused) {
      if (!await _ramp(0)) return _apply();
    }
    // Not "loaded" until the player took it: a start that fails is asked for
    // again by the next call for the same track.
    _loaded = null;
    _paused = false;
    _volume = _fade == Duration.zero ? settings.bgmVolume : 0;
    _gen++;
    _starting = true;
    try {
      await _engine.startBgm(want, _volume, loop: loop);
    } on Object {
      // the next track of the list, unless every one of them has failed
      if (_skipFailed()) return _apply();
      _current.value = null;
      rethrow;
    } finally {
      _starting = false;
    }
    _loaded = want;
    _current.value = want;
    _loadedLoop = loop;
    if (_fade != Duration.zero && !await _ramp(settings.bgmVolume)) {
      return _apply();
    }
  }

  Future<void> _setVolume(double volume) async {
    _volume = volume;
    await _engine.setBgmVolume(volume);
  }

  /// A short straight ramp of the music volume to [to]. False when it was cut
  /// short because the music may not play any more (the caller looks again).
  Future<bool> _ramp(double to) async {
    if (_fade == Duration.zero) return true;
    const steps = 8;
    final from = _volume;
    for (var i = 1; i <= steps; i++) {
      await Future<void>.delayed(_fade ~/ steps);
      if (_muted) return false;
      await _setVolume(i == steps ? to : from + (to - from) * i / steps);
    }
    return true;
  }
}
