import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_audio/skeleton_audio.dart';
import 'package:skeleton_audio/testing.dart';

class _Rig {
  _Rig({
    AudioSettings settings = const AudioSettings(),
    Duration fade = Duration.zero,
  }) : engine = FakeAudioEngine() {
    container = ProviderContainer(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        audioSettingsStoreProvider.overrideWithValue(
          MemoryAudioSettingsStore(),
        ),
        savedAudioSettingsProvider.overrideWithValue(settings),
        audioFadeProvider.overrideWithValue(fade),
      ],
    );
    addTearDown(container.dispose);
    audio = container.read(audioProvider);
  }

  final FakeAudioEngine engine;
  late final ProviderContainer container;
  late final Audio audio;

  AudioSettingsController get settings =>
      container.read(audioSettingsProvider.notifier);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> state(AppLifecycleState s) async {
    binding.handleAppLifecycleStateChanged(s);
    await pumpEventQueue();
  }

  group('background music', () {
    test('plays the file on a loop at the saved volume', () async {
      final rig = _Rig(settings: const AudioSettings(bgmVolume: 0.5));

      await rig.audio.playBgm('audio/a.mp3');

      expect(rig.engine.calls, ['startBgm audio/a.mp3 0.5']);
    });

    test('asking for the track that is playing does not restart it', () async {
      final rig = _Rig();
      await rig.audio.playBgm('audio/a.mp3');
      await rig.audio.playBgm('audio/a.mp3');

      expect(rig.engine.calls, ['startBgm audio/a.mp3 1.0']);
    });

    test('switched off: nothing reaches the player, and it starts when switched on', () async {
      final rig = _Rig(settings: const AudioSettings(bgmEnabled: false));

      await rig.audio.playBgm('audio/a.mp3');
      expect(rig.engine.calls, isEmpty);

      await rig.settings.setBgmEnabled(true);
      await pumpEventQueue();
      expect(rig.engine.calls, ['startBgm audio/a.mp3 1.0']);
    });

    test('volume 0: nothing reaches the player', () async {
      final rig = _Rig(settings: const AudioSettings(bgmVolume: 0));

      await rig.audio.playBgm('audio/a.mp3');

      expect(rig.engine.calls, isEmpty);
    });

    test('switching it off while it plays stops it', () async {
      final rig = _Rig();
      await rig.audio.playBgm('audio/a.mp3');

      await rig.settings.setBgmEnabled(false);
      await pumpEventQueue();

      expect(rig.engine.calls.last, 'stopBgm');
    });

    test('a volume change reaches the track that plays', () async {
      final rig = _Rig();
      await rig.audio.playBgm('audio/a.mp3');

      await rig.settings.setBgmVolume(0.25);
      await pumpEventQueue();

      expect(rig.engine.calls.last, 'setBgmVolume 0.25');
    });

    test('another track replaces it; stopBgm ends it and a later enable stays silent', () async {
      final rig = _Rig();
      await rig.audio.playBgm('audio/a.mp3');
      await rig.audio.playBgm('audio/b.mp3');
      expect(rig.engine.calls.last, 'startBgm audio/b.mp3 1.0');

      await rig.audio.stopBgm();
      expect(rig.engine.calls.last, 'stopBgm');

      final before = rig.engine.calls.length;
      await rig.settings.setBgmEnabled(false);
      await rig.settings.setBgmEnabled(true);
      await pumpEventQueue();
      expect(rig.engine.calls.length, before);
    });

    test(
      'the switch fades out, then in, and ends at the saved volume',
      () async {
        final rig = _Rig(
          settings: const AudioSettings(bgmVolume: 0.8),
          fade: const Duration(milliseconds: 40),
        );
        await rig.audio.playBgm('audio/a.mp3');
        rig.engine.calls.clear();

        await rig.audio.playBgm('audio/b.mp3');

        final calls = rig.engine.calls;
        final start = calls.indexOf('startBgm audio/b.mp3 0.0');
        expect(start, greaterThan(0), reason: '$calls');
        expect(calls.sublist(0, start).last, 'setBgmVolume 0.0');
        expect(calls.last, 'setBgmVolume 0.8');
      },
    );
  });

  group('a playlist', () {
    const a = BgmSource.asset('audio/a.mp3');
    const b = BgmSource.asset('audio/b.mp3');
    const f = BgmSource.file('/data/f.m4a');

    test('a file on the device plays like an asset', () async {
      final rig = _Rig();

      await rig.audio.playBgmList([f]);

      expect(rig.engine.calls, ['startBgm file:/data/f.m4a 1.0']);
    });

    test(
      'one track loops, several play once each, in the given order',
      () async {
        final rig = _Rig();

        await rig.audio.playBgmList([a, b]);

        expect(rig.engine.calls, ['startBgm audio/a.mp3 1.0 once']);
      },
    );

    test(
      'when a track ends the next one starts, and after the last the first',
      () async {
        final rig = _Rig();
        await rig.audio.playBgmList([a, b]);

        rig.engine.completeBgm();
        await pumpEventQueue();
        expect(rig.engine.calls.last, 'startBgm audio/b.mp3 1.0 once');

        rig.engine.completeBgm();
        await pumpEventQueue();
        expect(rig.engine.calls.last, 'startBgm audio/a.mp3 1.0 once');
      },
    );

    test(
      'a single track that "ends" (a loop turning round) is not restarted',
      () async {
        final rig = _Rig();
        await rig.audio.playBgmList([a]);

        rig.engine.completeBgm();
        await pumpEventQueue();

        expect(rig.engine.calls, ['startBgm audio/a.mp3 1.0']);
      },
    );

    test('nextBgm skips to the next track and wraps; with one track it does nothing', () async {
      final rig = _Rig();
      await rig.audio.playBgmList([a, b]);

      await rig.audio.nextBgm();
      expect(rig.engine.calls.last, 'startBgm audio/b.mp3 1.0 once');
      await rig.audio.nextBgm();
      expect(rig.engine.calls.last, 'startBgm audio/a.mp3 1.0 once');

      final one = _Rig();
      await one.audio.playBgmList([a]);
      await one.audio.nextBgm();
      expect(one.engine.calls, ['startBgm audio/a.mp3 1.0']);
    });

    test('startAt picks the first track', () async {
      final rig = _Rig();

      await rig.audio.playBgmList([a, b, f], startAt: 1);

      expect(rig.engine.calls, ['startBgm audio/b.mp3 1.0 once']);
    });

    test(
      'the same list again keeps the place, another start restarts it',
      () async {
        final rig = _Rig();
        await rig.audio.playBgmList([a, b]);
        await rig.audio.nextBgm();
        rig.engine.calls.clear();

        await rig.audio.playBgmList([a, b]);
        expect(rig.engine.calls, isEmpty);

        await rig.audio.playBgmList([a, b], startAt: 0);
        expect(rig.engine.calls.last, 'startBgm audio/a.mp3 1.0 once');
      },
    );

    test(
      'currentBgm follows the track that plays and is null when it ends',
      () async {
        final rig = _Rig();
        final seen = <BgmSource?>[];
        rig.audio.currentBgm.addListener(
          () => seen.add(rig.audio.currentBgm.value),
        );

        await rig.audio.playBgmList([a, b]);
        await rig.audio.nextBgm();
        await rig.audio.stopBgm();

        expect(seen, [a, b, null]);
      },
    );

    test('playBgm of one asset replaces a playlist', () async {
      final rig = _Rig();
      await rig.audio.playBgmList([a, b]);

      await rig.audio.playBgm('audio/c.mp3');

      expect(rig.engine.calls.last, 'startBgm audio/c.mp3 1.0');
      expect(rig.audio.currentBgm.value, const BgmSource.asset('audio/c.mp3'));
    });

    test('a track that cannot start is skipped', () async {
      final rig = _Rig();
      rig.engine.failingSources.add(a);

      await rig.audio.playBgmList([a, b]);

      expect(rig.engine.calls, ['startBgm audio/b.mp3 1.0 once']);
      expect(rig.audio.currentBgm.value, b);
    });

    test(
      'when every track fails it stops trying, and a new ask tries again',
      () async {
        final rig = _Rig();
        rig.engine.failingSources.addAll([a, b, f]);

        await rig.audio.playBgmList([a, b, f]);
        expect(rig.engine.startAttempts, 3);
        expect(rig.audio.currentBgm.value, isNull);

        rig.engine.failingSources.clear();
        await rig.audio.playBgmList([a, b, f]);
        expect(rig.engine.calls.last, 'startBgm audio/a.mp3 1.0 once');
      },
    );

    test('a broken track followed by a good one: the good one plays on (the failure comes twice)', () async {
      final rig = _Rig();
      rig.engine.failingSources.add(a);

      await rig.audio.playBgmList([a, b]);
      await pumpEventQueue();

      expect(rig.engine.calls, ['startBgm audio/b.mp3 1.0 once']);
      expect(rig.audio.currentBgm.value, b);
    });

    test('a track that ends while the next-track button is pressed does not skip two', () async {
      final rig = _Rig(fade: const Duration(milliseconds: 40));
      const c = BgmSource.asset('audio/c.mp3');
      await rig.audio.playBgmList([a, b, c]);

      final next = rig.audio.nextBgm();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      rig.engine.completeBgm(); // a ended while it faded out
      await next;
      await pumpEventQueue();

      expect(rig.audio.currentBgm.value, b);
      expect(
        rig.engine.calls,
        isNot(contains('startBgm audio/c.mp3 0.0 once')),
      );
    });

    test('a list that gets one more track goes on with the track that plays, no restart', () async {
      final rig = _Rig();
      await rig.audio.playBgmList([a]);

      await rig.audio.playBgmList([a, b]);

      expect(rig.engine.calls, [
        'startBgm audio/a.mp3 1.0',
        'setBgmLoop false',
      ]);
      rig.engine.completeBgm();
      await pumpEventQueue();
      expect(rig.engine.calls.last, 'startBgm audio/b.mp3 1.0 once');
    });

    test('a track that fails while playing is skipped; all failing does not loop forever', () async {
      final rig = _Rig();
      await rig.audio.playBgmList([a, b]);

      rig.engine.failBgm();
      await pumpEventQueue();
      expect(rig.engine.calls.last, 'startBgm audio/b.mp3 1.0 once');

      rig.engine.failBgm();
      await pumpEventQueue();
      expect(rig.engine.calls.last, 'stopBgm');
      expect(rig.audio.currentBgm.value, isNull);
      final attempts = rig.engine.startAttempts;

      rig.engine.failBgm();
      await pumpEventQueue();
      expect(rig.engine.startAttempts, attempts);
    });
  });

  group('what goes wrong', () {
    test(
      'a start that failed is tried again by asking for the same track',
      () async {
        final rig = _Rig();
        rig.engine.failNextStart = true;

        await rig.audio.playBgm('audio/a.mp3'); // does not throw
        expect(rig.engine.calls, isEmpty);

        await rig.audio.playBgm('audio/a.mp3');
        expect(rig.engine.calls, ['startBgm audio/a.mp3 1.0']);
      },
    );

    test(
      'going to the background in the middle of a fade stops the fade',
      () async {
        final rig = _Rig(fade: const Duration(milliseconds: 80));

        final playing = rig.audio.playBgm('audio/a.mp3');
        await pumpEventQueue();
        binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await playing;
        await pumpEventQueue();

        expect(rig.engine.calls.last, 'pauseBgm');
        expect(rig.engine.calls, isNot(contains('setBgmVolume 1.0')));
        await state(AppLifecycleState.resumed);
      },
    );

    test('an app that starts in the background plays nothing yet', () async {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      addTearDown(() => state(AppLifecycleState.resumed));
      final rig = _Rig();

      await rig.audio.playBgm('audio/a.mp3');
      await rig.audio.playSfx('audio/tap.wav');

      expect(rig.engine.calls, isEmpty);
    });
  });

  group('the app in the background', () {
    test('pauses the music and resumes it when the app comes back', () async {
      final rig = _Rig();
      await rig.audio.playBgm('audio/a.mp3');
      rig.engine.calls.clear();

      await state(AppLifecycleState.paused);
      expect(rig.engine.calls, ['pauseBgm']);

      await state(AppLifecycleState.resumed);
      expect(rig.engine.calls, ['pauseBgm', 'resumeBgm']);
    });

    test('a short interruption (inactive) does not stop it', () async {
      final rig = _Rig();
      await rig.audio.playBgm('audio/a.mp3');
      rig.engine.calls.clear();

      await state(AppLifecycleState.inactive);
      await state(AppLifecycleState.resumed);

      expect(rig.engine.calls, isEmpty);
    });

    test(
      'music asked for in the background starts when the app returns',
      () async {
        final rig = _Rig();
        await state(AppLifecycleState.paused);

        await rig.audio.playBgm('audio/a.mp3');
        expect(rig.engine.calls, isEmpty);

        await state(AppLifecycleState.resumed);
        expect(rig.engine.calls, ['startBgm audio/a.mp3 1.0']);
      },
    );
  });

  group('sound effects', () {
    test('several play at once, each at the saved volume', () async {
      final rig = _Rig(settings: const AudioSettings(sfxVolume: 0.5));

      await rig.audio.playSfx('audio/tap.wav');
      await rig.audio.playSfx('audio/tap.wav');
      await rig.audio.playSfx('audio/win.wav');

      expect(rig.engine.calls, [
        'sfx audio/tap.wav 0.5',
        'sfx audio/tap.wav 0.5',
        'sfx audio/win.wav 0.5',
      ]);
    });

    test('switched off or volume 0: nothing reaches the player', () async {
      final off = _Rig(settings: const AudioSettings(sfxEnabled: false));
      await off.audio.playSfx('audio/tap.wav');
      final silent = _Rig(settings: const AudioSettings(sfxVolume: 0));
      await silent.audio.playSfx('audio/tap.wav');

      expect(off.engine.calls, isEmpty);
      expect(silent.engine.calls, isEmpty);
    });

    test(
      'the two switches are separate: music off, effects still play',
      () async {
        final rig = _Rig(settings: const AudioSettings(bgmEnabled: false));

        await rig.audio.playSfx('audio/tap.wav');

        expect(rig.engine.calls, ['sfx audio/tap.wav 1.0']);
      },
    );
  });
}
