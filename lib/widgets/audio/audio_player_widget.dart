import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:just_audio/just_audio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../../utils/audio_cache_manager.dart';
import '../../services/background_music_service.dart';
import '../common/brand_card.dart';

class AudioPlayerWidget extends StatefulWidget {
  final String? audioUrl;
  final String title;

  const AudioPlayerWidget({super.key, this.audioUrl, required this.title});

  @override
  State<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  late AudioPlayer _player;
  bool _isPlaying = false;
  bool _isLoaded = false;
  double _playbackSpeed = 1.0;
  static const List<double> _speeds = [1.0, 0.75, 0.5];

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
  }

  @override
  void didUpdateWidget(covariant AudioPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioUrl != widget.audioUrl) {
      _player.stop();
      _isLoaded = false;
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _toggleSpeed() {
    final nextIndex = (_speeds.indexOf(_playbackSpeed) + 1) % _speeds.length;
    final nextSpeed = _speeds[nextIndex];
    if (mounted) setState(() => _playbackSpeed = nextSpeed);
    _player.setSpeed(nextSpeed);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Playback speed set to ${nextSpeed}x${nextSpeed < 1.0 ? ' (Slow Motion)' : ''}',
          ),
          duration: const Duration(milliseconds: 1200),
        ),
      );
    }
  }

  Future<void> _playAudio() async {
    final rawUrl = widget.audioUrl;
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Reference audio is currently unavailable for this item.',
            ),
          ),
        );
      }
      return;
    }

    try {
      if (!_isLoaded) {
        final trimmed = rawUrl.trim();
        if (trimmed.startsWith('assets/')) {
          await _player.setAsset(trimmed);
        } else {
          final cachedPath = await AudioCacheManager.getOrCacheAudio(trimmed);
          if (cachedPath != null) {
            if (cachedPath.startsWith('assets/')) {
              await _player.setAsset(cachedPath);
            } else if (kIsWeb ||
                cachedPath.startsWith('http://') ||
                cachedPath.startsWith('https://')) {
              await _player.setUrl(cachedPath);
            } else {
              await _player.setFilePath(cachedPath);
            }
          } else {
            final connectivityResults = await Connectivity()
                .checkConnectivity();
            final isOffline =
                connectivityResults.isEmpty ||
                connectivityResults.contains(ConnectivityResult.none);
            if (isOffline) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Offline mode: Reference audio is not cached locally. Connect to internet once to download.',
                    ),
                  ),
                );
              }
              return;
            }

            final resolvedUrl = AudioHelper.resolveSupabaseAudioUrl(trimmed);
            if (resolvedUrl != null) {
              await _player.setUrl(resolvedUrl);
            }
          }
        }
        _isLoaded = true;
      }
      await _player.setSpeed(_playbackSpeed);
      if (mounted) setState(() => _isPlaying = true);
      await _player.seek(Duration.zero);
      BackgroundMusicService.instance.pauseForAudioPlayback();
      await _player.play();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Audio playback note: $e')));
      }
    } finally {
      BackgroundMusicService.instance.resumeForAudioPlayback();
      if (mounted) {
        setState(() => _isPlaying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BrandCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          GestureDetector(
            onTap: _playAudio,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_isPlaying)
                  Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold500.withValues(alpha: 0.3),
                        ),
                      )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scale(
                        begin: const Offset(1.0, 1.0),
                        end: const Offset(1.22, 1.22),
                        duration: 700.ms,
                        curve: Curves.easeInOut,
                      ),
                Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.gold500,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold700, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold700.withValues(alpha: 0.7),
                            offset: const Offset(0, 3),
                            blurRadius: _isPlaying ? 8 : 0,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 28,
                        color: AppColors.forest900,
                      ),
                    )
                    .animate(target: _isPlaying ? 1.0 : 0.0)
                    .scale(
                      begin: const Offset(1.0, 1.0),
                      end: const Offset(1.08, 1.08),
                      duration: 250.ms,
                      curve: Curves.easeOutBack,
                    ),
              ],
            ),
          ),
          if (_isPlaying) ...[
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(4, (index) {
                return Container(
                      width: 3.5,
                      height: 20,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.gold400, AppColors.gold600],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleY(
                      begin: 0.25,
                      end: 1.25,
                      duration: Duration(milliseconds: 220 + (index * 110)),
                      curve: Curves.easeInOut,
                    );
              }),
            ),
          ],
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: AppTypography.lessonTitle.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.audioUrl != null
                      ? 'Tap play to listen to native speaker'
                      : 'Audio reference pending linguistic review',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.creamBorder,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          // Speed Toggle Button Chip (1.0x -> 0.75x -> 0.5x)
          GestureDetector(
            onTap: _toggleSpeed,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _playbackSpeed < 1.0
                    ? AppColors.gold500
                    : AppColors.forest800,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(color: AppColors.gold500, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_playbackSpeed < 1.0)
                    const Icon(
                      Icons.slow_motion_video,
                      size: 14,
                      color: AppColors.forest900,
                    ),
                  if (_playbackSpeed < 1.0) const SizedBox(width: 4),
                  Text(
                    '${_playbackSpeed}x',
                    style: AppTypography.labelBold.copyWith(
                      color: _playbackSpeed < 1.0
                          ? AppColors.forest900
                          : AppColors.gold400,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
