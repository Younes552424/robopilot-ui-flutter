import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';
import '../widgets/robopilot_bottom_nav.dart';
import '../widgets/wave_background.dart';

class HomeScreen extends StatelessWidget {
  final RoboPilotState state;

  const HomeScreen({super.key, required this.state});

  void _toggleTheme() {
    appThemeMode.value = appThemeMode.value == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    playUiFeedback();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.surface;
    final tileColor = isDark ? AppColors.darkSoft : AppColors.softBlue;
    final textColor = isDark ? Colors.white : AppColors.textPrimary;
    final iconColor = isDark ? Colors.white : AppColors.navy;

    return ListenableBuilder(
      listenable: Listenable.merge([state, AppLiveStore.instance]),
      builder: (context, _) {
        final robot = state.selectedRobot;
        final connected = AppLiveStore.instance.isConnected;
        final battery = robot.battery.clamp(0, 100);
        final speedMs = (state.speed / 100 * 1.15).toStringAsFixed(1);
        final batteryColor = battery > 25
            ? AppColors.online
            : AppColors.warning;

        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, Engineer! 👋',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Prêt à piloter votre robot ?',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Changer le thème',
                        onPressed: _toggleTheme,
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          color: iconColor,
                          size: 24,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Notifications',
                        onPressed: () {
                          playUiFeedback();
                          Navigator.pushNamed(context, '/notifications');
                        },
                        icon: Icon(
                          Icons.notifications_rounded,
                          color: iconColor,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () {
                      playUiFeedback();
                      Navigator.pushNamed(context, '/robot-details');
                    },
                    borderRadius: BorderRadius.circular(26),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? [
                                  const Color(0xFF172540),
                                  const Color(0xFF0F192D),
                                ]
                              : [Colors.white, const Color(0xFFEAF2FF)],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.border,
                        ),
                        boxShadow: isDark ? null : AppColors.softShadow,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          if (!isDark)
                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: BottomWave(height: 82),
                            ),
                          Positioned(
                            right: -30,
                            top: -30,
                            child: Container(
                              width: 130,
                              height: 130,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    (connected
                                            ? AppColors.accentBlue
                                            : AppColors.textSecondary)
                                        .withValues(
                                          alpha: isDark ? 0.14 : 0.08,
                                        ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${robot.name} ${robot.id}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 17,
                                              color: textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  (connected
                                                          ? AppColors.online
                                                          : AppColors.warning)
                                                      .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                CircleAvatar(
                                                  radius: 4,
                                                  backgroundColor: connected
                                                      ? AppColors.online
                                                      : AppColors.warning,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  connected
                                                      ? 'En ligne'
                                                      : 'Déconnecté',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: connected
                                                        ? AppColors.online
                                                        : AppColors.warning,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: cardColor.withValues(alpha: 0.9),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isDark
                                              ? AppColors.darkBorder
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.battery_charging_full_rounded,
                                            color: batteryColor,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '$battery%',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: textColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Center(
                                  child: Image.asset(
                                    'assets/images/limo_mini.png',
                                    height: 120,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: battery / 100.0,
                                    minHeight: 6,
                                    backgroundColor: isDark
                                        ? AppColors.darkSoft
                                        : AppColors.softBlue,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      batteryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          icon: Icons.speed_rounded,
                          value: '$speedMs m/s',
                          label: 'Vitesse',
                          cardColor: cardColor,
                          textColor: textColor,
                          iconColor: AppColors.accentBlue,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MetricCard(
                          icon: Icons.thermostat_rounded,
                          value: '26°C',
                          label: 'Température',
                          cardColor: cardColor,
                          textColor: textColor,
                          iconColor: iconColor,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Actions rapides',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          playUiFeedback();
                          Navigator.pushNamed(context, '/add-robot');
                        },
                        child: const Text(
                          'Ajouter >',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.accentBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionTile(
                          icon: Icons.sports_esports_rounded,
                          label: 'Console',
                          tileColor: tileColor,
                          iconColor: iconColor,
                          onTap: () {
                            playUiFeedback();
                            Navigator.pushNamed(context, '/remote');
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickActionTile(
                          icon: Icons.mic_rounded,
                          label: 'Voix',
                          tileColor: tileColor,
                          iconColor: iconColor,
                          onTap: () {
                            playUiFeedback();
                            Navigator.pushNamed(context, '/voice');
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickActionTile(
                          icon: Icons.location_on_rounded,
                          label: 'Explorer',
                          tileColor: tileColor,
                          iconColor: iconColor,
                          onTap: () {
                            playUiFeedback();
                            Navigator.pushNamed(context, '/planner');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    onTap: () {
                      playUiFeedback();
                      Navigator.pushNamed(context, '/remote');
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.accentBlue : AppColors.navy,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: isDark ? null : AppColors.softShadow,
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.smart_toy_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Prêt à démarrer ?',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  'Ouvrir la console de commande',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: const RoboPilotBottomNav(
            currentIndex: 0,
            showCenterAction: true,
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color cardColor;
  final Color textColor;
  final Color iconColor;
  final bool isDark;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.cardColor,
    required this.textColor,
    required this.iconColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
        boxShadow: isDark ? null : AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),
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
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color tileColor;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.tileColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
        decoration: BoxDecoration(
          color: tileColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: iconColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
