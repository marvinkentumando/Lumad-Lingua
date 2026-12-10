import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BackgroundMusicService {
  static final BackgroundMusicService instance = BackgroundMusicService._internal();

  BackgroundMusicService._internal();

  static const String keyEnabled = 'bg_music_enabled';
  static const String keyTrack = 'bg_music_track';
  static const String keyVolume = 'bg_music_volume';

  static const String trackEthnic = 'assets/audio/ethnic_bg.mp3';
  static const String trackForest = 'assets/audio/forest_bg.MP3';
  static const String trackFun = 'assets/audio/fun_bg.ogg';

  final AudioPlayer _player = AudioPlayer();
  bool _initialized = false;
  bool _isEnabled = true;
  String _currentTrack = trackEthnic;
  double _volume = 0.25;
  int _pauseCounter = 0;
  bool _pausedForAudioPlayback = false;

  bool get isEnabled => _isEnabled;
  String get currentTrack => _currentTrack;
  double get volume => _volume;
  bool get isPlaying => _player.playing;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _isEnabled = prefs.getBool(keyEnabled) ?? true;
      _currentTrack = prefs.getString(keyTrack) ?? trackEthnic;
      _volume = prefs.getDouble(keyVolume) ?? 0.25;

      await _player.setLoopMode(LoopMode.one);
      await _player.setVolume(_volume);

      if (_isEnabled) {
        await _loadAndPlayTrack(_currentTrack);
      }
    } catch (e) {
      debugPrint('BackgroundMusicService initialization error: $e');
    }
  }

  Future<void> _loadAndPlayTrack(String track) async {
    try {
      await _player.setAsset(track);
      if (_isEnabled && _pauseCounter == 0 && !_pausedForAudioPlayback) {
        await _player.play();
      }
    } catch (e) {
      debugPrint('BackgroundMusicService error loading asset $track: $e');
    }
  }

  Future<void> setEnabled(bool enabled) async {
    _isEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyEnabled, enabled);

      if (enabled) {
        if (_player.audioSource == null) {
          await _loadAndPlayTrack(_currentTrack);
        } else if (_pauseCounter == 0 && !_pausedForAudioPlayback) {
          await _player.play();
        }
      } else {
        await _player.pause();
      }
    } catch (e) {
      debugPrint('BackgroundMusicService setEnabled error: $e');
    }
  }

  Future<void> setTrack(String track) async {
    if (_currentTrack == track && _player.audioSource != null) return;
    _currentTrack = track;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(keyTrack, track);

      await _player.stop();
      await _loadAndPlayTrack(track);
    } catch (e) {
      debugPrint('BackgroundMusicService setTrack error: $e');
    }
  }

  Future<void> setVolume(double newVolume) async {
    _volume = newVolume.clamp(0.0, 1.0);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(keyVolume, _volume);
      await _player.setVolume(_volume);
    } catch (e) {
      debugPrint('BackgroundMusicService setVolume error: $e');
    }
  }

  void pauseForScreen() {
    _pauseCounter++;
    if (_player.playing) {
      _player.pause();
    }
  }

  void resumeForScreen() {
    if (_pauseCounter > 0) {
      _pauseCounter--;
    }
    if (_pauseCounter == 0 && _isEnabled && !_pausedForAudioPlayback && !_player.playing) {
      _player.play();
    }
  }

  void pauseForAudioPlayback() {
    _pausedForAudioPlayback = true;
    if (_player.playing) {
      _player.pause();
    }
  }

  void resumeForAudioPlayback() {
    _pausedForAudioPlayback = false;
    if (_pauseCounter == 0 && _isEnabled && !_player.playing) {
      _player.play();
    }
  }

  void handleAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (_player.playing) {
        _player.pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_isEnabled && _pauseCounter == 0 && !_pausedForAudioPlayback && !_player.playing) {
        _player.play();
      }
    }
  }

  Future<void> dispose() async {
    await _player.stop();
    await _player.dispose();
  }
}
