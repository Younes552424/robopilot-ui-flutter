import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final RoboPilotState state;

  const ProfileScreen({super.key, required this.state});

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Clair';
      case ThemeMode.dark:
        return 'Sombre';
      case ThemeMode.system:
        return 'Système';
    }
  }

  Future<void> _pickTheme(BuildContext context) async {
    final chosen = await showModalBottomSheet<ThemeMode>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Choisir un thème',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.light_mode_rounded),
              title: const Text('Clair'),
              onTap: () => Navigator.pop(ctx, ThemeMode.light),
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_rounded),
              title: const Text('Sombre'),
              onTap: () => Navigator.pop(ctx, ThemeMode.dark),
            ),
            ListTile(
              leading: const Icon(Icons.brightness_auto_rounded),
              title: const Text('Système'),
              onTap: () => Navigator.pop(ctx, ThemeMode.system),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      appThemeMode.value = chosen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.surface;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    return ListenableBuilder(
      listenable: Listenable.merge([
        state,
        AppLiveStore.instance,
        appThemeMode,
      ]),
      builder: (context, _) {
        final robot = state.selectedRobot;
        final commandsCount = AppLiveStore.instance.history
            .where((e) => e.category == 'command')
            .length;
        final eventsCount = AppLiveStore.instance.history
            .where((e) => e.category == 'event')
            .length;

        return Scaffold(
          appBar: AppBar(title: const Text('Profil')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              // Carte Avatar Engineer
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                  boxShadow: isDark ? null : AppColors.softShadow,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSoft : AppColors.softBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentBlue.withValues(alpha: 0.4),
                          width: 2.5,
                        ),
                      ),
                      child: Icon(
                        Icons.person_rounded,
                        size: 46,
                        color: isDark ? Colors.white : AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Engineer',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'engineer@robopilot.app',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Opérateur RoboPilot',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Statistiques réelles de la session
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      value: '$commandsCount',
                      label: 'Commandes',
                      cardColor: cardColor,
                      textColor: textColor,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      value: '$eventsCount',
                      label: 'Événements',
                      cardColor: cardColor,
                      textColor: textColor,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Text(
                'Informations & Préférences',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              Container(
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
                    ListTile(
                      leading: const Icon(Icons.smart_toy_outlined),
                      title: const Text('Robot actif'),
                      trailing: Text(
                        '${robot.name} ${robot.id}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      onTap: () =>
                          Navigator.pushNamed(context, '/robot-details'),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.dark_mode_outlined),
                      title: const Text('Thème'),
                      trailing: Text(
                        _themeLabel(appThemeMode.value),
                        style: const TextStyle(
                          color: AppColors.accentBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () => _pickTheme(context),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.history_rounded),
                      title: const Text('Historique'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(context, '/history'),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('À propos'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.pushNamed(context, '/about'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color cardColor;
  final Color textColor;
  final bool isDark;

  const _StatBox({
    required this.value,
    required this.label,
    required this.cardColor,
    required this.textColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
        boxShadow: isDark ? null : AppColors.softShadow,
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
