import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/background_music_service.dart';

class BackgroundMusicEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    return BackgroundMusicService.instance.isEnabled;
  }

  Future<void> toggle(bool enabled) async {
    state = enabled;
    await BackgroundMusicService.instance.setEnabled(enabled);
  }
}

class BackgroundMusicTrackNotifier extends Notifier<String> {
  @override
  String build() {
    return BackgroundMusicService.instance.currentTrack;
  }

  Future<void> setTrack(String track) async {
    state = track;
    await BackgroundMusicService.instance.setTrack(track);
  }
}

class BackgroundMusicVolumeNotifier extends Notifier<double> {
  @override
  double build() {
    return BackgroundMusicService.instance.volume;
  }

  Future<void> setVolume(double volume) async {
    state = volume;
    await BackgroundMusicService.instance.setVolume(volume);
  }
}

final backgroundMusicEnabledProvider =
    NotifierProvider<BackgroundMusicEnabledNotifier, bool>(() {
  return BackgroundMusicEnabledNotifier();
});

final backgroundMusicTrackProvider =
    NotifierProvider<BackgroundMusicTrackNotifier, String>(() {
  return BackgroundMusicTrackNotifier();
});

final backgroundMusicVolumeProvider =
    NotifierProvider<BackgroundMusicVolumeNotifier, double>(() {
  return BackgroundMusicVolumeNotifier();
});
