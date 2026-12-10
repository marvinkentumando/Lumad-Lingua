import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../utils/constants.dart';
import '../../utils/audio_helper.dart';
import '../../utils/audio_cache_manager.dart';
import '../../utils/app_localizations.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/localization_provider.dart';
import '../../providers/background_music_provider.dart';
import '../../services/background_music_service.dart';
import '../../services/notification_service.dart';
import '../../services/database_service.dart';
import '../../providers/dictionary_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/lumad_background.dart';
import '../../widgets/common/lumad_detail_navbar.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _dailyReminder = NotificationService().isDailyReminderEnabled;
  int _reminderHour = NotificationService().reminderHour;
  int _reminderMinute = NotificationService().reminderMinute;

  String _formatReminderTime(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m $period';
  }

  Future<void> _selectReminderTime() async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.gold500,
              onPrimary: AppColors.forest900,
              surface: AppColors.forest800,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (!mounted) return;
      setState(() {
        _reminderHour = picked.hour;
        _reminderMinute = picked.minute;
      });
      await NotificationService().scheduleDailyReminder(
        hour: picked.hour,
        minute: picked.minute,
      );
      if (!mounted) return;
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Daily practice reminder set for ${_formatReminderTime(picked.hour, picked.minute)}!',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;
    final isElderMode = ref.watch(elderModeProvider);
    final currentLang = ref.watch(localizationProvider);
    final culturalSkin = ref.watch(culturalThemeProvider);
    final soundEffects = ref.watch(soundEffectsProvider);
    final bgMusicEnabled = ref.watch(backgroundMusicEnabledProvider);
    final bgMusicTrack = ref.watch(backgroundMusicTrackProvider);
    final bgMusicVolume = ref.watch(backgroundMusicVolumeProvider);
    final hapticFeedback = ref.watch(hapticFeedbackProvider);
    final offlineDictionary = ref.watch(offlineDictionaryProvider);
    final user = ref.watch(authStateProvider).value;
    final hasCustomThemePass =
        user?.inventory.contains('custom_theme_pass') ?? false;
    final isCustomAccentActive = ref.watch(customThemeAccentProvider);

    return Scaffold(
      appBar: LumadDetailNavbar(
        title: RegionalStrings.get(currentLang, 'appSettings'),
      ),
      body: LumadBackground(
        child: ListView(
          key: const PageStorageKey('settings_list_view'),
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(
              RegionalStrings.get(currentLang, 'securityAndAccount'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: ListTile(
                leading: const Icon(Icons.lock_reset, color: AppColors.gold500),
                title: Text(
                  RegionalStrings.get(currentLang, 'changePassword'),
                  style: AppTypography.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  RegionalStrings.get(currentLang, 'updatePasswordSecurly'),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.creamBorder,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.creamBorder,
                ),
                onTap: () => context.push('/change-password'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'preferences'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          RegionalStrings.get(currentLang, 'soundEffects'),
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (soundEffects)
                          GestureDetector(
                            onTap: () {
                              AudioHelper.playSfx(AudioHelper.sfxClick, enabled: true);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.gold500.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.gold500, width: 1),
                              ),
                              child: Text(
                                'TEST 🔊',
                                style: AppTypography.caption.copyWith(color: AppColors.gold400, fontWeight: FontWeight.bold, fontSize: 10),
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      RegionalStrings.get(currentLang, 'soundEffectsDesc'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    value: soundEffects,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) {
                      ref.read(soundEffectsProvider.notifier).toggle(val);
                      if (val) {
                        AudioHelper.playSfx(AudioHelper.sfxClick, enabled: true);
                      }
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  SwitchListTile(
                    title: Text(
                      'Background Music',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Ambient soundtrack on menus & dashboards (auto-pauses during pronunciation & drills)',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    value: bgMusicEnabled,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) {
                      ref.read(backgroundMusicEnabledProvider.notifier).toggle(val);
                    },
                  ),
                  if (bgMusicEnabled) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Track Theme:',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.creamBorder,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                label: Text(
                                  'Lumad Ethnic',
                                  style: AppTypography.caption.copyWith(
                                    color: bgMusicTrack == BackgroundMusicService.trackEthnic
                                        ? AppColors.forest900
                                        : Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                selected: bgMusicTrack == BackgroundMusicService.trackEthnic,
                                selectedColor: AppColors.gold500,
                                backgroundColor: AppColors.forest900,
                                onSelected: (sel) {
                                  if (sel) {
                                    ref.read(backgroundMusicTrackProvider.notifier).setTrack(BackgroundMusicService.trackEthnic);
                                  }
                                },
                              ),
                              ChoiceChip(
                                label: Text(
                                  'Ancestral Forest',
                                  style: AppTypography.caption.copyWith(
                                    color: bgMusicTrack == BackgroundMusicService.trackForest
                                        ? AppColors.forest900
                                        : Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                selected: bgMusicTrack == BackgroundMusicService.trackForest,
                                selectedColor: AppColors.gold500,
                                backgroundColor: AppColors.forest900,
                                onSelected: (sel) {
                                  if (sel) {
                                    ref.read(backgroundMusicTrackProvider.notifier).setTrack(BackgroundMusicService.trackForest);
                                  }
                                },
                              ),
                              ChoiceChip(
                                label: Text(
                                  'Playful Rhythm',
                                  style: AppTypography.caption.copyWith(
                                    color: bgMusicTrack == BackgroundMusicService.trackFun
                                        ? AppColors.forest900
                                        : Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                selected: bgMusicTrack == BackgroundMusicService.trackFun,
                                selectedColor: AppColors.gold500,
                                backgroundColor: AppColors.forest900,
                                onSelected: (sel) {
                                  if (sel) {
                                    ref.read(backgroundMusicTrackProvider.notifier).setTrack(BackgroundMusicService.trackFun);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                'Volume: ${(bgMusicVolume * 100).toInt()}%',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.creamBorder,
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: bgMusicVolume,
                                  min: 0.05,
                                  max: 1.0,
                                  divisions: 19,
                                  activeColor: AppColors.gold500,
                                  inactiveColor: AppColors.forest700,
                                  onChanged: (val) {
                                    ref.read(backgroundMusicVolumeProvider.notifier).setVolume(val);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Divider(color: AppColors.forest700),
                  SwitchListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'hapticFeedback'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      RegionalStrings.get(currentLang, 'hapticFeedbackDesc'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    value: hapticFeedback,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) =>
                        ref.read(hapticFeedbackProvider.notifier).toggle(val),
                  ),
                  if (hapticFeedback) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Row(
                        children: [
                          Text('Intensity: ', style: AppTypography.caption.copyWith(color: AppColors.creamBorder)),
                          const SizedBox(width: 8),
                          ...HapticIntensity.values.where((e) => e != HapticIntensity.off).map((level) {
                            final isSelected = ref.watch(hapticIntensityProvider) == level;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  level.name.toUpperCase(),
                                  style: AppTypography.caption.copyWith(
                                    color: isSelected ? AppColors.forest900 : Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 10,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: AppColors.gold500,
                                backgroundColor: AppColors.forest900,
                                onSelected: (sel) {
                                  if (sel) {
                                    ref.read(hapticIntensityProvider.notifier).setIntensity(level);
                                    HapticFeedback.lightImpact();
                                  }
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                  const Divider(color: AppColors.forest700),
                  SwitchListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'darkMode'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      RegionalStrings.get(currentLang, 'darkModeDesc'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    value: isDarkMode,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) {
                      ref.read(themeModeProvider.notifier).toggleTheme(val);
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  SwitchListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'offlineDictionaryMode'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      RegionalStrings.get(currentLang, 'offlineDictionaryDesc'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    value: offlineDictionary,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) {
                      ref.read(offlineDictionaryProvider.notifier).toggle(val);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            val
                                ? 'Offline dictionary mode enabled!'
                                : 'Offline dictionary mode disabled.',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'accessibilityElderSupport'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: SwitchListTile(
                title: Text(
                  RegionalStrings.get(currentLang, 'largeTextEasyRead'),
                  style: AppTypography.bodyLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  RegionalStrings.get(currentLang, 'largeTextEasyReadDesc'),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.creamBorder,
                  ),
                ),
                value: isElderMode,
                activeThumbColor: AppColors.gold500,
                onChanged: (val) {
                  ref.read(elderModeProvider.notifier).setElderMode(val);
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        val
                            ? 'Large Text & Easy-Read Mode activated!'
                            : 'Standard text scaling restored.',
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'regionalUiLanguage'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      'English',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: currentLang == 'en'
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref.read(localizationProvider.notifier).setLanguage('en');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('UI Language set to English'),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    title: Text(
                      'Cebuano (Binisaya)',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: currentLang == 'ceb'
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(localizationProvider.notifier)
                          .setLanguage('ceb');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'UI Language set to Cebuano (Binisaya)',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    title: Text(
                      'Tagalog (Filipino)',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: currentLang == 'tl'
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref.read(localizationProvider.notifier).setLanguage('tl');
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'UI Language set to Tagalog (Filipino)',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'culturalThemePresets'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.forest500,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.palette, color: AppColors.gold500, size: 16),
                    ),
                    title: Text(
                      'Ancestral Forest Green',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Deep mountain foliage & gold accents',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    trailing: culturalSkin == CulturalThemeSkin.ancestralForest
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(culturalThemeProvider.notifier)
                          .setThemeSkin(CulturalThemeSkin.ancestralForest);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Ancestral Forest Green theme applied!',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFFA91D3A),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.palette, color: AppColors.gold500, size: 16),
                    ),
                    title: Text(
                      'Earthy Abaca Weave',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Sacred red & natural earth-fiber motifs',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    trailing: culturalSkin == CulturalThemeSkin.abacaWeave
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(culturalThemeProvider.notifier)
                          .setThemeSkin(CulturalThemeSkin.abacaWeave);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Earthy Abaca Weave theme applied!'),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F4C81),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.palette, color: AppColors.gold500, size: 16),
                    ),
                    title: Text(
                      'Indigo Geometric Weave',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Deep indigo blue & teal geometric patterns',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    trailing: culturalSkin == CulturalThemeSkin.indigoGeometric
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(culturalThemeProvider.notifier)
                          .setThemeSkin(CulturalThemeSkin.indigoGeometric);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Indigo Geometric Weave theme applied!',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF800020),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.palette, color: AppColors.gold500, size: 16),
                    ),
                    title: Text(
                      'Royal Crimson & Gold',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Majestic crimson gradient with gold accents',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    trailing: culturalSkin == CulturalThemeSkin.royalCrimson
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(culturalThemeProvider.notifier)
                          .setThemeSkin(CulturalThemeSkin.royalCrimson);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Royal Crimson & Gold theme applied!'),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    leading: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F3A1A),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.palette, color: AppColors.gold500, size: 16),
                    ),
                    title: Text(
                      'Solid Forest Gradient',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Clean minimalist ancestral green gradient',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    trailing: culturalSkin == CulturalThemeSkin.solidForest
                        ? const Icon(
                            Icons.check_circle,
                            color: AppColors.gold500,
                          )
                        : null,
                    onTap: () {
                      ref
                          .read(culturalThemeProvider.notifier)
                          .setThemeSkin(CulturalThemeSkin.solidForest);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Solid Forest Gradient theme applied!'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Custom Theme Pass Section (Unlocked via Shop)
            if (hasCustomThemePass) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Custom Theme Pass (Unlocked)',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.gold500,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppCard(
                child: SwitchListTile(
                  title: Text(
                    'Royal Crimson & Gold Accent',
                    style: AppTypography.h3.copyWith(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Apply special seasonal UI palette unlocked via Crystal Shop pass',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.creamBorder,
                    ),
                  ),
                  value: isCustomAccentActive,
                  activeThumbColor: AppColors.gold500,
                  onChanged: (val) {
                    ref.read(customThemeAccentProvider.notifier).setAccent(val);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          val
                              ? 'Royal Crimson & Gold theme accent activated!'
                              : 'Standard theme restored.',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'notificationsTitle'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'dailyPracticeReminders'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      _dailyReminder
                          ? 'Remind me to maintain my streak daily at ${_formatReminderTime(_reminderHour, _reminderMinute)}'
                          : 'Daily practice reminders are disabled',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    value: _dailyReminder,
                    activeThumbColor: AppColors.gold500,
                    onChanged: (val) async {
                      setState(() => _dailyReminder = val);
                      await NotificationService().setDailyReminderEnabled(val);
                    },
                  ),
                  if (_dailyReminder) ...[
                    const Divider(color: AppColors.forest700),
                    ListTile(
                      onTap: _selectReminderTime,
                      title: Text(
                        RegionalStrings.get(currentLang, 'reminderTime'),
                        style: AppTypography.bodyLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Tap to choose custom daily notification time',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.creamBorder,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold500.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadius.chip),
                          border: Border.all(color: AppColors.gold500),
                        ),
                        child: Text(
                          _formatReminderTime(_reminderHour, _reminderMinute),
                          style: AppTypography.labelBold.copyWith(
                            color: AppColors.gold400,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'dataAndStorage'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'refreshDictionaryDownloads'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      RegionalStrings.get(currentLang, 'refreshDictionaryDesc'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          backgroundColor: AppColors.cardColor(dialogContext),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.modal),
                          ),
                          title: Text(
                            'Refresh Dictionary Downloads?',
                            style: AppTypography.h3.copyWith(
                              color: AppColors.textColor(dialogContext),
                            ),
                          ),
                          content: Text(
                            'This will clear local dictionary caches and re-download the latest vocabulary data.',
                            style: AppTypography.body.copyWith(
                              color: AppColors.textColor(dialogContext),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(dialogContext).pop(false),
                              child: Text(
                                'Cancel',
                                style: AppTypography.body.copyWith(
                                  color: AppColors.subtitleColor(dialogContext),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(dialogContext).pop(true),
                              child: const Text(
                                'Refresh',
                                style: TextStyle(
                                  color: AppColors.gold500,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirm != true) return;

                      if (!kIsWeb) {
                        await DatabaseService().clear();
                      }
                      ref.invalidate(dictionaryPaginationProvider);
                      ref.invalidate(partsOfSpeechProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Dictionary data refreshed! Latest words will be synced.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    title: Text(
                      'Clear Local Audio Cache',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'Frees up temporary audio storage and recorded audio files',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await AudioCacheManager.clearCache();
                      messenger.clearSnackBars();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Local audio cache cleared successfully!',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
            Text(
              RegionalStrings.get(currentLang, 'aboutLumadLingua'),
              style: AppTypography.labelBold.copyWith(
                color: AppColors.subtitleColor(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'version'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: Text(
                      '1.0.0+1',
                      style: AppTypography.mono.copyWith(
                        color: AppColors.gold500,
                      ),
                    ),
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    title: Text(
                      RegionalStrings.get(currentLang, 'preservingMansakaLanguage'),
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.gold500,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      RegionalStrings.get(currentLang, 'builtForHeritage'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                  ),
                  const Divider(color: AppColors.forest700),
                  ListTile(
                    title: Text(
                      'Lumad Lingua v1.0.0 (Build 2026)',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      'Dedicated to indigenous cultural preservation & education',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.creamBorder,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
