import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum CulturalThemeSkin {
  ancestralForest, // Ancestral Forest Green & Gold (Woven Waves)
  abacaWeave, // Earthy Abaca Crimson & Earth Brown Weave
  indigoGeometric, // Indigo Blue & Teal Geometric Motif
  royalCrimson, // Royal Crimson & Gold Gradient
  solidForest, // Clean Minimalist Forest Gradient
}

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void toggleTheme(bool isDark) {
    state = isDark ? ThemeMode.dark : ThemeMode.light;
  }
}

class CustomThemeAccentNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setAccent(bool value) => state = value;
}

class ElderModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setElderMode(bool value) => state = value;
}

class BackgroundPatternNotifier extends Notifier<String> {
  @override
  String build() => 'woven_waves';

  void setPattern(String pattern) {
    state = pattern;
    if (pattern == 'woven_waves') {
      ref
          .read(culturalThemeProvider.notifier)
          .setThemeSkin(CulturalThemeSkin.ancestralForest);
    } else if (pattern == 'tribal_geom') {
      ref
          .read(culturalThemeProvider.notifier)
          .setThemeSkin(CulturalThemeSkin.indigoGeometric);
    } else if (pattern == 'royal_crimson') {
      ref
          .read(culturalThemeProvider.notifier)
          .setThemeSkin(CulturalThemeSkin.royalCrimson);
    } else if (pattern == 'solid_forest') {
      ref
          .read(culturalThemeProvider.notifier)
          .setThemeSkin(CulturalThemeSkin.solidForest);
    }
  }
}

class CulturalThemeNotifier extends Notifier<CulturalThemeSkin> {
  @override
  CulturalThemeSkin build() => CulturalThemeSkin.ancestralForest;

  void setThemeSkin(CulturalThemeSkin skin) {
    state = skin;
  }
}

class SoundEffectsNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle(bool val) => state = val;
}

class HapticFeedbackNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle(bool val) => state = val;
}

class OfflineDictionaryNotifier extends Notifier<bool> {
  @override
  bool build() => true;
  void toggle(bool val) => state = val;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(() {
  return ThemeModeNotifier();
});

final customThemeAccentProvider =
    NotifierProvider<CustomThemeAccentNotifier, bool>(() {
      return CustomThemeAccentNotifier();
    });

final elderModeProvider = NotifierProvider<ElderModeNotifier, bool>(() {
  return ElderModeNotifier();
});

final backgroundPatternProvider =
    NotifierProvider<BackgroundPatternNotifier, String>(() {
      return BackgroundPatternNotifier();
    });

final culturalThemeProvider =
    NotifierProvider<CulturalThemeNotifier, CulturalThemeSkin>(() {
      return CulturalThemeNotifier();
    });

final soundEffectsProvider = NotifierProvider<SoundEffectsNotifier, bool>(() {
  return SoundEffectsNotifier();
});

enum HapticIntensity { off, light, medium, heavy }

class HapticIntensityNotifier extends Notifier<HapticIntensity> {
  @override
  HapticIntensity build() => HapticIntensity.light;

  void setIntensity(HapticIntensity level) {
    state = level;
    if (level == HapticIntensity.off) {
      ref.read(hapticFeedbackProvider.notifier).toggle(false);
    } else {
      ref.read(hapticFeedbackProvider.notifier).toggle(true);
    }
  }
}

final hapticIntensityProvider =
    NotifierProvider<HapticIntensityNotifier, HapticIntensity>(() {
  return HapticIntensityNotifier();
});

final hapticFeedbackProvider = NotifierProvider<HapticFeedbackNotifier, bool>(
  () {
    return HapticFeedbackNotifier();
  },
);

final offlineDictionaryProvider =
    NotifierProvider<OfflineDictionaryNotifier, bool>(() {
      return OfflineDictionaryNotifier();
    });
