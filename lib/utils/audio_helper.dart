import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_cache_manager.dart';

class AudioHelper {
  static const String _supabaseBaseUrl =
      'https://ovdwgowtnlujnbcyldkk.supabase.co';
  static const String _bucketName = 'audio';
  static final AudioPlayer _player = AudioPlayer();

  // Sound Effect Asset Constants
  static const String sfxClick = 'assets/audio/click.MP3';
  static const String sfxCorrect = 'assets/audio/correct.MP3';
  static const String sfxError = 'assets/audio/error.MP3';
  static const String sfxSuccess =
      'assets/audio/success_1.MP3'; // Level up & quest completion

  /// Plays system native tap sound (instant zero-latency tactile feedback)
  static Future<void> playSystemClick({bool enabled = true}) async {
    if (!enabled) return;
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Resolves relative audio paths into public Supabase Storage URLs.
  static String? resolveSupabaseAudioUrl(String? audioPath) {
    if (audioPath == null || audioPath.trim().isEmpty) {
      return null;
    }

    final trimmed = audioPath.trim();

    // If already absolute URL
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    // Clean path: strip leading slash and leading 'audio/' prefix
    String cleanPath = trimmed;
    if (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }
    if (cleanPath.startsWith('audio/')) {
      cleanPath = cleanPath.substring(6);
    }

    return '$_supabaseBaseUrl/storage/v1/object/public/$_bucketName/$cleanPath';
  }

  /// Plays audio from path or URL (supports local asset paths, cached disk paths, and remote Supabase URLs)
  static Future<void> playAudio(String audioPath) async {
    try {
      final trimmed = audioPath.trim();
      if (trimmed.startsWith('assets/')) {
        await _player.setAsset(trimmed);
        await _player.play();
      } else {
        // First attempt to resolve and play from local disk cache
        final cachedPath = await AudioCacheManager.getOrCacheAudio(trimmed);
        if (cachedPath != null) {
          await _player.setFilePath(cachedPath);
          await _player.play();
        } else {
          // Fallback to streaming via remote URL
          final url = resolveSupabaseAudioUrl(trimmed);
          if (url != null) {
            await _player.setUrl(url);
            await _player.play();
          }
        }
      }
    } catch (_) {}
  }

  /// Plays a sound effect asset or online CDN URL if enabled, with native system sound fallback.
  static Future<void> playSfx(String assetOrUrl, {bool enabled = true}) async {
    if (!enabled) return;
    final sfxPlayer = AudioPlayer();
    try {
      final trimmed = assetOrUrl.trim();

      if (trimmed.startsWith('assets/')) {
        await sfxPlayer.setAsset(trimmed);
      } else if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        final cachedPath = await AudioCacheManager.getOrCacheAudio(trimmed);
        if (cachedPath != null) {
          await sfxPlayer.setFilePath(cachedPath);
        } else {
          await sfxPlayer.setUrl(trimmed);
        }
      } else {
        // Fall back to system click for unspecified assets
        sfxPlayer.dispose();
        await playSystemClick(enabled: enabled);
        return;
      }

      sfxPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          sfxPlayer.dispose();
        }
      });
      await sfxPlayer.play();
    } catch (_) {
      sfxPlayer.dispose();
      // Fallback to system click if asset or network playback fails
      await playSystemClick(enabled: enabled);
    }
  }

  /// Stops any currently active audio playback
  static Future<void> stopAudio() async {
    try {
      await _player.stop();
    } catch (_) {}
  }
}
