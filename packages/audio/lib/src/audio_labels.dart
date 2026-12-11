/// The texts of [AudioSettingsSection]. The package does not translate: the app
/// passes its own (defaults are English).
class AudioLabels {
  const AudioLabels({
    this.bgm = 'Background music',
    this.sfx = 'Sound effects',
    this.volume = 'Volume',
  });

  /// Korean texts, in the polite 해요 style.
  const AudioLabels.ko() : this(bgm: '배경음', sfx: '효과음', volume: '음량');

  final String bgm;
  final String sfx;

  /// The word beside each volume slider.
  final String volume;
}
