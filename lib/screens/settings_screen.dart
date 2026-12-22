import 'package:material_ui/material_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';
import '../widgets/robopilot_bottom_nav.dart';

class SettingsScreen extends StatefulWidget {
  final RoboPilotState state;

  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.surface;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.state,
        appThemeMode,
        appSoundEnabled,
      ]),
      builder: (context, _) {
        final speed = widget.state.speed;
        final currentMode = appThemeMode.value;
        final soundOn = appSoundEnabled.value;

        return Scaffold(
          appBar: AppBar(
            leading: const Icon(Icons.settings_rounded),
            title: const Text('Settings'),
            centerTitle: false,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              InkWell(
                onTap: () {
                  playUiFeedback();
                  Navigator.pushNamed(context, '/profile');
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.border,
                    ),
                    boxShadow: isDark ? null : AppColors.softShadow,
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.softBlue,
                        child: Icon(
                          Icons.person_rounded,
                          color: AppColors.navy,
                          size: 30,
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Engineer',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'engineer@robopilot.app',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'App Preferences',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                  boxShadow: isDark ? null : AppColors.softShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.palette_outlined),
                        SizedBox(width: 10),
                        Text(
                          'Thème de l’application',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ThemeChoiceChip(
                            label: 'Clair',
                            icon: Icons.light_mode_rounded,
                            selected: currentMode != ThemeMode.dark,
                            onTap: () {
                              appThemeMode.value = ThemeMode.light;
                              playUiFeedback();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ThemeChoiceChip(
                            label: 'Sombre',
                            icon: Icons.dark_mode_rounded,
                            selected: currentMode == ThemeMode.dark,
                            onTap: () {
                              appThemeMode.value = ThemeMode.dark;
                              playUiFeedback();
                            },
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.notifications_none_rounded),
                      title: const Text('Notifications'),
                      value: _notifications,
                      activeThumbColor: AppColors.accentBlue,
                      onChanged: (v) {
                        playUiFeedback();
                        setState(() => _notifications = v);
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.volume_up_outlined),
                      title: const Text('Sound Effects'),
                      subtitle: Text(
                        soundOn ? 'Actif (son + vibration)' : 'Désactivé',
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: soundOn,
                      activeThumbColor: AppColors.accentBlue,
                      onChanged: (v) {
                        appSoundEnabled.value = v;
                        if (v) playUiFeedback();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Paramètres robot',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                  boxShadow: isDark ? null : AppColors.softShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Vitesse par défaut',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$speed%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: speed.toDouble().clamp(0, 100),
                      min: 0,
                      max: 100,
                      activeColor: AppColors.accentBlue,
                      onChanged: (v) => widget.state.setSpeed(v.round()),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: const RoboPilotBottomNav(currentIndex: 2),
        );
      },
    );
  }
}

class _ThemeChoiceChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accentBlue
              : (isDark ? AppColors.darkSoft : AppColors.background),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.accentBlue
                : (isDark ? AppColors.darkBorder : AppColors.border),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? Colors.white
                  : (isDark ? Colors.white70 : AppColors.textPrimary),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white70 : AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
