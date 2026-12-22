import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppColors {
  // Light
  static const Color navy = Color(0xFF0A224E);
  static const Color accentBlue = Color(0xFF2B6EF2);
  static const Color background = Color(0xFFF3F6FC);
  static const Color surface = Colors.white;
  static const Color softBlue = Color(0xFFE6EEFB);
  static const Color haloBlue = Color(0xFFDCE7FA);
  static const Color textPrimary = Color(0xFF0E1B36);
  static const Color textSecondary = Color(0xFF6B7A99);
  static const Color online = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color border = Color(0xFFE2E8F5);

  // Dark
  static const Color darkBg = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF131D31);
  static const Color darkSoft = Color(0xFF1C2B47);
  static const Color darkBorder = Color(0xFF263858);

  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x140A224E), blurRadius: 18, offset: Offset(0, 6)),
  ];
}

const String _kThemeKey = 'robopilot_theme_dark';
const String _kSoundKey = 'robopilot_sound_enabled';

/// Contrôleur global du thème (Clair ou Sombre uniquement).
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.light);

/// Contrôleur global des effets sonores et haptiques.
final ValueNotifier<bool> appSoundEnabled = ValueNotifier(true);

bool _prefsListenersAttached = false;

/// Charge le thème et les effets sonores sauvegardés au démarrage.
Future<void> loadAppPreferences() async {
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool(_kThemeKey) ?? false;
  final soundOn = prefs.getBool(_kSoundKey) ?? true;

  appThemeMode.value = isDark ? ThemeMode.dark : ThemeMode.light;
  appSoundEnabled.value = soundOn;

  if (!_prefsListenersAttached) {
    _prefsListenersAttached = true;
    appThemeMode.addListener(() async {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kThemeKey, appThemeMode.value == ThemeMode.dark);
    });
    appSoundEnabled.addListener(() async {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kSoundKey, appSoundEnabled.value);
    });
  }
}

/// Joue un retour sonore/haptique si les effets sonores sont activés.
void playUiFeedback({bool alert = false}) {
  if (!appSoundEnabled.value) return;
  if (alert) {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.mediumImpact();
  } else {
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
  }
}

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accentBlue,
      brightness: Brightness.light,
      primary: AppColors.navy,
      surface: AppColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: AppColors.textPrimary,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    ),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accentBlue,
      brightness: Brightness.dark,
      primary: AppColors.accentBlue,
      surface: AppColors.darkSurface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: Colors.white,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
  );
}
