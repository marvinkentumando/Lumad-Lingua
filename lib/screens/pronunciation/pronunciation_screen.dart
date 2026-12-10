import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../../providers/theme_provider.dart';
import '../../config/app_config.dart';
import '../../data/mock_lessons.dart';
import '../../models/daily_quest_model.dart';
import '../../providers/daily_quests_provider.dart';
import '../../providers/progress_provider.dart';
import '../../providers/pronunciation_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/localization_provider.dart';
import '../../utils/app_localizations.dart';
import '../../services/local_ml_service.dart';
import '../../services/admin_config_service.dart';
import '../../services/background_music_service.dart';
import '../../widgets/common/brand_button.dart';
import '../../widgets/common/brand_card.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';
import '../../widgets/common/loading_widget.dart';
import '../../widgets/common/guest_lock_dialog.dart';
import '../../widgets/audio/recording_button.dart';
import '../../widgets/audio/audio_player_widget.dart';
import '../../widgets/audio/audio_waveform_widget.dart';
import '../../widgets/audio/pitch_contour_widget.dart';
import 'pronunciation_history_screen.dart';

class PronunciationPhrase {
  final String mansaka;
  final String meaning;
  final String? audioPath;

  const PronunciationPhrase({
    required this.mansaka,
    required this.meaning,
    this.audioPath,
  });
}

class PronunciationScreen extends ConsumerStatefulWidget {
  const PronunciationScreen({super.key});

  @override
  ConsumerState<PronunciationScreen> createState() =>
      _PronunciationScreenState();
}

class _PronunciationScreenState extends ConsumerState<PronunciationScreen> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  late AudioPlayer _audioPlayer;
  bool _isPlayingRecorded = false;
  Timer? _amplitudeTimer;
  Timer? _recordingTimer;
  int _recordingSeconds = 0;
  final ValueNotifier<List<double>> _amplitudesNotifier =
      ValueNotifier<List<double>>(
        List.generate(24, (_) => 12.0, growable: true),
      );
  int _currentPhraseIndex = 0;
  double? _lastScore;
  int? _lastEarnedXp;
  int? _lastEarnedCrystals;
  final List<String> _recordedTempFilePaths = [];

  List<PronunciationPhrase> _phrases = [
    const PronunciationPhrase(
      mansaka: 'Madyaw na masurom',
      meaning: 'Good morning',
      audioPath:
          'dataset/madyaw_na_masurom/madyaw_na_masurom_1__RUN-2026-0003.wav',
    ),
    const PronunciationPhrase(
      mansaka: 'Madyaw na gabila',
      meaning: 'Good afternoon',
      audioPath:
          'dataset/madyaw_na_gabila/madyaw_na_gabila_1__RUN-2026-0003.wav',
    ),
    const PronunciationPhrase(
      mansaka: 'Madyaw na gabi',
      meaning: 'Good evening / Good night',
      audioPath: 'dataset/madyaw_na_gabi/madyaw_na_gabi_1__RUN-2026-0003.wav',
    ),
    const PronunciationPhrase(
      mansaka: 'Tabi kanmo',
      meaning: 'Excuse me (addressing someone)',
      audioPath: 'dataset/tabi_kanmo/tabi_kanmo_1__RUN-2026-0003.wav',
    ),
    const PronunciationPhrase(
      mansaka: 'Ama',
      meaning: 'Father',
      audioPath: 'dataset/ama/ama_1__RUN-2026-0003.wav',
    ),
  ];
  bool _isLoadingPhrases = true;
  bool _micPermissionDenied = false;

  @override
  void initState() {
    super.initState();
    BackgroundMusicService.instance.pauseForScreen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).value;
      final isGuest = user == null || user.id == 'guest';
      if (isGuest && mounted) {
        showGuestLockDialog(
          context,
          title: 'Feature Locked for Guests',
          message: 'Pronunciation Lab is reserved for registered learners. Sign in or register to practice pronunciation, record audio, and earn XP!',
        );
        Navigator.of(context).pop();
      }
    });
    _audioPlayer = AudioPlayer();
    _loadPhrasesFromDatabase();
  }

  Future<void> _loadPhrasesFromDatabase() async {
    try {
      List<PronunciationPhrase> extractedPhrases = [];

      if (AppConfig.isMockBackend) {
        for (var lesson in mockLessons) {
          for (var f in lesson.flashcards) {
            if (f.mansaka.isNotEmpty &&
                f.audioPath != null &&
                f.audioPath!.trim().isNotEmpty) {
              if (!extractedPhrases.any((p) => p.mansaka == f.mansaka)) {
                String path = f.audioPath!;
                if (path.startsWith('audio/')) {
                  path = path.substring(6);
                }
                extractedPhrases.add(
                  PronunciationPhrase(
                    mansaka: f.mansaka,
                    meaning: f.english,
                    audioPath: path,
                  ),
                );
              }
            }
          }
        }
      } else {
        final snapshot = await FirebaseFirestore.instance
            .collection('lessons')
            .get();
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final rawFlashcards = data['flashcards'] as List<dynamic>? ?? [];
          for (var f in rawFlashcards) {
            final flashcard = Map<String, dynamic>.from(f as Map);
            final mansaka =
                flashcard['mansaka'] as String? ??
                flashcard['targetMansaka'] as String? ??
                '';
            final english =
                flashcard['english'] as String? ??
                flashcard['targetEnglish'] as String? ??
                '';
            final audioPath =
                flashcard['audioPath'] as String? ??
                flashcard['audioAssetPath'] as String?;

            if (mansaka.isNotEmpty &&
                audioPath != null &&
                audioPath.trim().isNotEmpty) {
              if (!extractedPhrases.any((p) => p.mansaka == mansaka)) {
                String path = audioPath;
                if (path.startsWith('audio/')) {
                  path = path.substring(6);
                }
                extractedPhrases.add(
                  PronunciationPhrase(
                    mansaka: mansaka,
                    meaning: english,
                    audioPath: path,
                  ),
                );
              }
            }
          }
        }
      }

      if (extractedPhrases.isNotEmpty && mounted) {
        setState(() {
          _phrases = extractedPhrases;
          _isLoadingPhrases = false;
        });
      } else {
        if (mounted) setState(() => _isLoadingPhrases = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingPhrases = false);
    }
  }

  @override
  void dispose() {
    BackgroundMusicService.instance.resumeForScreen();
    _stopAmplitudePolling();
    _stopRecordingTimer();
    _audioRecorder.stop();
    _audioRecorder.dispose();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    _amplitudesNotifier.dispose();
    for (final path in _recordedTempFilePaths) {
      try {
        final file = File(path);
        file.exists().then((exists) {
          if (exists) file.delete();
        });
      } catch (_) {}
    }
    super.dispose();
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _startRecordingTimer() {
    _recordingTimer?.cancel();
    _recordingSeconds = 0;
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _recordingSeconds++;
        });
        if (_recordingSeconds >= 20) {
          _toggleRecording();
        }
      }
    });
  }

  void _stopRecordingTimer() {
    _recordingTimer?.cancel();
    _recordingTimer = null;
  }

  void _startAmplitudePolling() {
    _amplitudeTimer?.cancel();
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 100), (
      timer,
    ) async {
      try {
        final amp = await _audioRecorder.getAmplitude();
        final dbfs = amp.current; // -160.0 to 0.0
        final normalized = ((dbfs + 45) / 45).clamp(0.05, 1.0);
        final height = 12.0 + (normalized * 75.0);

        final current = List<double>.from(_amplitudesNotifier.value);
        current.add(height);
        if (current.length > 30) {
          current.removeAt(0);
        }
        _amplitudesNotifier.value = current;
      } catch (_) {
        final current = List<double>.from(_amplitudesNotifier.value);
        current.add(15.0);
        if (current.length > 30) {
          current.removeAt(0);
        }
        _amplitudesNotifier.value = current;
      }
    });
  }

  void _stopAmplitudePolling() {
    _amplitudeTimer?.cancel();
    _amplitudeTimer = null;
  }

  Future<void> _toggleRecording() async {
    final notifier = ref.read(pronunciationProvider.notifier);
    final state = ref.read(pronunciationProvider);

    if (state.isRecording) {
      _stopAmplitudePolling();
      _stopRecordingTimer();
      final path = await _audioRecorder.stop();
      BackgroundMusicService.instance.resumeForAudioPlayback();
      if (path != null) {
        notifier.stopRecording(path, Duration(seconds: _recordingSeconds));
      }
    } else {
      if (state.hasRecording) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppColors.cardColor(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.modal),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.mic_none_rounded,
                  color: AppColors.gold500,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  'Re-record Phrase?',
                  style: AppTypography.h3.copyWith(
                    color: AppColors.textColor(context),
                  ),
                ),
              ],
            ),
            content: Text(
              'Starting a new recording will overwrite your current voice attempt.',
              style: AppTypography.body.copyWith(
                color: AppColors.textColor(context),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  'Cancel',
                  style: AppTypography.body.copyWith(
                    color: AppColors.subtitleColor(context),
                  ),
                ),
              ),
              BrandButton(
                text: 'Re-record',
                type: BrandButtonType.gold,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
          ),
        );

        if (confirm != true) return;
      }

      final permission = await Permission.microphone.request();
      if (permission.isGranted) {
        setState(() {
          _micPermissionDenied = false;
        });
        if (await _audioRecorder.hasPermission()) {
          String recordPath = '';
          if (!kIsWeb) {
            final directory = await getTemporaryDirectory();
            recordPath =
                '${directory.path}/mock_recording_${DateTime.now().millisecondsSinceEpoch}.wav';
            _recordedTempFilePaths.add(recordPath);
          }
          _amplitudesNotifier.value = List.generate(24, (_) => 12.0);
          setState(() {
            _lastScore = null;
          });
          notifier.startRecording();
          BackgroundMusicService.instance.pauseForAudioPlayback();
          await _audioRecorder.start(
            const RecordConfig(encoder: AudioEncoder.wav),
            path: recordPath,
          );
          _startAmplitudePolling();
          _startRecordingTimer();
        }
      } else {
        if (mounted) {
          setState(() {
            _micPermissionDenied = true;
          });
          if (permission.isPermanentlyDenied) {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: AppColors.forest800,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.modal),
                ),
                title: Text(
                  'Microphone Permission Required',
                  style: AppTypography.h3.copyWith(color: Colors.white),
                ),
                content: Text(
                  'Microphone permission is permanently denied. Please enable microphone access in your device settings to practice pronunciation.',
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColors.creamBorder,
                  ),
                ),
                actions: [
                  BrandButton(
                    text: 'Cancel',
                    type: BrandButtonType.secondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  BrandButton(
                    text: 'Open Settings',
                    type: BrandButtonType.primary,
                    onPressed: () {
                      Navigator.of(context).pop();
                      openAppSettings();
                    },
                  ),
                ],
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Microphone permission is required to practice pronunciation.',
                ),
              ),
            );
          }
        }
      }
    }
  }

  Future<void> _playRecordedAudio() async {
    final state = ref.read(pronunciationProvider);
    if (state.audioPath != null && state.audioPath!.isNotEmpty) {
      try {
        setState(() => _isPlayingRecorded = true);
        BackgroundMusicService.instance.pauseForAudioPlayback();
        await _audioPlayer.setFilePath(state.audioPath!);
        await _audioPlayer.play();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Playback error: $e')));
        }
      } finally {
        BackgroundMusicService.instance.resumeForAudioPlayback();
        if (mounted) {
          setState(() => _isPlayingRecorded = false);
        }
      }
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No recorded audio found.')));
    }
  }

  Future<void> _submitAssessment() async {
    final notifier = ref.read(pronunciationProvider.notifier);
    notifier.setEvaluating(true);

    final state = ref.read(pronunciationProvider);
    final phraseObj = _phrases[_currentPhraseIndex];

    final adminConfig = AdminConfigService();
    final config = await adminConfig.getActiveAlgorithmConfig();
    final algoMode = config['pronunciation_algorithm'] as String? ?? 'dtw_hmm';

    final finalScore =
        await LocalMlService.evaluatePronunciationFromFileWithConfig(
          state.audioPath,
          algoMode,
          phrase: phraseObj.mansaka,
          referenceAudioPath: phraseObj.audioPath,
        );

    notifier.addAttempt(phraseObj.mansaka, finalScore, state.audioPath);

    int earnedXp = 10;
    int earnedCrystals = 2;
    if (finalScore >= 80) {
      earnedXp = 50;
      earnedCrystals = 15;
    } else if (finalScore >= 60) {
      earnedXp = 40;
      earnedCrystals = 12;
    } else if (finalScore >= 40) {
      earnedXp = 30;
      earnedCrystals = 8;
    } else if (finalScore >= 20) {
      earnedXp = 20;
      earnedCrystals = 5;
    } else {
      earnedXp = 10;
      earnedCrystals = 2;
    }

    final user = ref.read(authStateProvider).value;
    if (user != null && finalScore >= 20) {
      ref.read(authStateProvider.notifier).addXp(earnedXp);
      ref
          .read(authStateProvider.notifier)
          .updateCrystals(user.crystals + earnedCrystals);
    }

    ref
        .read(dailyQuestsProvider.notifier)
        .incrementProgress(QuestType.pronunciation);
    ref
        .read(userProgressNotifierProvider.notifier)
        .incrementPronunciationPractice();

    notifier.setEvaluating(false);

    if (mounted) {
      setState(() {
        _lastScore = finalScore;
        _lastEarnedXp = earnedXp;
        _lastEarnedCrystals = earnedCrystals;
      });
      AudioHelper.playSfx(
        finalScore >= 70 ? AudioHelper.sfxSuccess : AudioHelper.sfxError,
        enabled: ref.read(soundEffectsProvider),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pronunciationProvider);
    final langCode = ref.watch(localizationProvider);
    final phraseObj = _phrases[_currentPhraseIndex];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: LumadDetailNavbar(
        title: RegionalStrings.get(langCode, 'pronunciationLab'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: AppColors.gold500),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const PronunciationHistoryScreen(),
                ),
              );
            },
            tooltip: 'Practice History',
          ),
        ],
      ),
      body: LumadBackground(
        child: _isLoadingPhrases
            ? const LoadingWidget()
            : SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios,
                              size: 18,
                              color: AppColors.gold500,
                            ),
                            onPressed: () {
                              setState(() {
                                _currentPhraseIndex =
                                    (_currentPhraseIndex - 1) % _phrases.length;
                                if (_currentPhraseIndex < 0) {
                                  _currentPhraseIndex = _phrases.length - 1;
                                }
                                _lastScore = null;
                              });
                              ref.read(pronunciationProvider.notifier).reset();
                            },
                          ),
                          Text(
                            'PHRASE ${_currentPhraseIndex + 1} OF ${_phrases.length}',
                            style: AppTypography.labelBold.copyWith(
                              color: AppColors.gold500,
                              letterSpacing: 1.2,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_forward_ios,
                              size: 18,
                              color: AppColors.gold500,
                            ),
                            onPressed: () {
                              setState(() {
                                _currentPhraseIndex =
                                    (_currentPhraseIndex + 1) % _phrases.length;
                                _lastScore = null;
                              });
                              ref.read(pronunciationProvider.notifier).reset();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        phraseObj.mansaka,
                        style: AppTypography.flashcard.copyWith(
                          color: AppColors.textColor(context),
                          fontSize: 32,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Meaning: "${phraseObj.meaning}"',
                        style: AppTypography.bodyLarge.copyWith(
                          color: AppColors.subtitleColor(context),
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      AudioPlayerWidget(
                        audioUrl: phraseObj.audioPath,
                        title: 'Mansaka Speaker',
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      if (_lastScore != null) ...[
                        FutureBuilder<List<double>>(
                          future: LocalMlService.extractPitchContourFromFile(
                            state.audioPath,
                          ),
                          builder: (context, snapshot) {
                            final learnerPitch =
                                snapshot.data ??
                                const [
                                  28.0,
                                  42.0,
                                  58.0,
                                  72.0,
                                  62.0,
                                  48.0,
                                  42.0,
                                  52.0,
                                  68.0,
                                  78.0,
                                  58.0,
                                  32.0,
                                ];
                            final referencePitch =
                                LocalMlService.generateReferencePitchContour(
                                  phraseObj.mansaka,
                                );

                            return PitchContourWidget(
                              referencePitchPoints: referencePitch,
                              learnerPitchPoints: learnerPitch,
                              score: _lastScore!,
                              phraseTitle: phraseObj.mansaka,
                              earnedXp: _lastEarnedXp,
                              earnedCrystals: _lastEarnedCrystals,
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        BrandButton(
                          text: 'Practice Again',
                          type: BrandButtonType.secondary,
                          onPressed: () {
                            setState(() {
                              _lastScore = null;
                            });
                            ref.read(pronunciationProvider.notifier).reset();
                          },
                        ),
                      ] else ...[
                        if (_micPermissionDenied) ...[
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            margin: const EdgeInsets.only(bottom: AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.semanticRed.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.card),
                              border: Border.all(color: AppColors.semanticRed, width: 1.5),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.mic_off, color: AppColors.semanticRed, size: 24),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        'Microphone Access Required',
                                        style: AppTypography.h3.copyWith(color: AppColors.semanticRed),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Please grant microphone permission to record and practice your pronunciation.',
                                  style: AppTypography.body.copyWith(color: AppColors.textColor(context)),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: BrandButton(
                                    text: 'Open Settings',
                                    type: BrandButtonType.primary,
                                    onPressed: () => openAppSettings(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        ValueListenableBuilder<List<double>>(
                          valueListenable: _amplitudesNotifier,
                          builder: (context, amplitudes, child) {
                            return AudioWaveformWidget(
                              isRecording: state.isRecording,
                              amplitudes: amplitudes,
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),

                        RecordingButton(
                          isRecording: state.isRecording,
                          onTap: _toggleRecording,
                        ),
                        if (state.isRecording) ...[
                          const SizedBox(height: AppSpacing.lg),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.semanticRed.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                              border: Border.all(
                                color: AppColors.semanticRed,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.semanticRed,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatTimer(_recordingSeconds),
                                  style: AppTypography.labelBold.copyWith(
                                    color: AppColors.semanticRed,
                                    fontSize: 16,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          state.isRecording
                              ? 'Recording... Tap to stop'
                              : (state.hasRecording
                                    ? 'Recording Saved'
                                    : 'Tap microphone to start recording'),
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.textColor(context),
                          ),
                        ),
                        if (state.hasRecording) ...[
                          const SizedBox(height: AppSpacing.md),
                          BrandCard(
                            child: Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    _isPlayingRecorded
                                        ? Icons.pause_circle_filled
                                        : Icons.play_circle_fill,
                                    size: 36,
                                    color: AppColors.gold500,
                                  ),
                                  onPressed: _playRecordedAudio,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    RegionalStrings.get(
                                      langCode,
                                      'yourRecordingPreview',
                                    ),
                                    style: AppTypography.h3.copyWith(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.semanticRed,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _lastScore = null;
                                    });
                                    ref
                                        .read(pronunciationProvider.notifier)
                                        .reset();
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          BrandButton(
                            text: state.isEvaluating
                                ? 'Evaluating Pronunciation...'
                                : 'Check My Pronunciation',
                            type: BrandButtonType.gold,
                            onPressed: state.isEvaluating
                                ? null
                                : _submitAssessment,
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
