import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';

class RemoteScreen extends StatelessWidget {
  final RoboPilotState state;

  const RemoteScreen({super.key, required this.state});

  void _send(BuildContext context, String command) {
    if (!AppLiveStore.instance.isConnected) {
      playUiFeedback(alert: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Robot déconnecté : reconnectez-le pour envoyer des commandes.',
          ),
        ),
      );
      return;
    }

    if (command.toUpperCase() != 'STOP' && AppLiveStore.instance.battery <= 0) {
      playUiFeedback(alert: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Batterie épuisée (0%) : impossible d’avancer.'),
        ),
      );
      return;
    }

    playUiFeedback(alert: command == 'STOP');
    state.recordCommand(command);
    AppLiveStore.instance.logCommand(command, source: 'Console');
  }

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
    final textColor = isDark ? Colors.white : AppColors.textPrimary;

    return ListenableBuilder(
      listenable: Listenable.merge([state, AppLiveStore.instance]),
      builder: (context, _) {
        final connected = AppLiveStore.instance.isConnected;
        final battery = AppLiveStore.instance.battery;
        final speed = state.speed;
        final ledColor = connected ? AppColors.accentBlue : AppColors.warning;
        final batteryColor = battery > 25
            ? AppColors.online
            : AppColors.warning;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Console'),
            actions: [
              IconButton(
                tooltip: 'Changer le thème',
                onPressed: _toggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
              IconButton(
                tooltip: connected ? 'Déconnecter' : 'Reconnecter',
                onPressed: () {
                  playUiFeedback(alert: connected);
                  AppLiveStore.instance.setConnected(
                    !connected,
                    robotName:
                        '${state.selectedRobot.name} ${state.selectedRobot.id}',
                  );
                },
                icon: Icon(
                  connected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  color: connected ? AppColors.online : AppColors.warning,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                        width: 1.5,
                      ),
                      boxShadow: isDark ? null : AppColors.softShadow,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkBg
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: ledColor.withValues(alpha: 0.55),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ledColor.withValues(alpha: 0.22),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: ledColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      connected
                                          ? '${state.selectedRobot.name} · PRÊT'
                                          : 'DÉCONNECTÉ',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1,
                                        color: ledColor,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$battery%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: batteryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: 248,
                          height: 248,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 236,
                                height: 236,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark
                                      ? AppColors.darkBg
                                      : AppColors.background,
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.darkBorder
                                        : AppColors.border,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 14,
                                child: _ConsoleRoundButton(
                                  icon: Icons.keyboard_arrow_up_rounded,
                                  label: 'AV',
                                  enabled: connected && battery > 0,
                                  isDark: isDark,
                                  onTap: () => _send(context, 'Avancer'),
                                ),
                              ),
                              Positioned(
                                bottom: 14,
                                child: _ConsoleRoundButton(
                                  icon: Icons.keyboard_arrow_down_rounded,
                                  label: 'AR',
                                  enabled: connected && battery > 0,
                                  isDark: isDark,
                                  onTap: () => _send(context, 'Reculer'),
                                ),
                              ),
                              Positioned(
                                left: 14,
                                child: _ConsoleRoundButton(
                                  icon: Icons.keyboard_arrow_left_rounded,
                                  label: 'G',
                                  enabled: connected && battery > 0,
                                  isDark: isDark,
                                  onTap: () => _send(context, 'Gauche'),
                                ),
                              ),
                              Positioned(
                                right: 14,
                                child: _ConsoleRoundButton(
                                  icon: Icons.keyboard_arrow_right_rounded,
                                  label: 'D',
                                  enabled: connected && battery > 0,
                                  isDark: isDark,
                                  onTap: () => _send(context, 'Droite'),
                                ),
                              ),
                              Material(
                                color: connected
                                    ? AppColors.danger
                                    : AppColors.textSecondary,
                                shape: const CircleBorder(),
                                elevation: connected ? 8 : 0,
                                shadowColor: AppColors.danger.withValues(
                                  alpha: 0.45,
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: connected
                                      ? () => _send(context, 'STOP')
                                      : null,
                                  child: const SizedBox(
                                    width: 80,
                                    height: 80,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.stop_rounded,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                        Text(
                                          'STOP',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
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
                            Row(
                              children: [
                                Icon(
                                  Icons.speed_rounded,
                                  color: isDark ? Colors.white : AppColors.navy,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Vitesse',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$speed%',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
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
                          onChanged: connected
                              ? (v) => state.setSpeed(v.round())
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () {
                      playUiFeedback();
                      Navigator.pushNamed(context, '/voice');
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.border,
                        ),
                        boxShadow: isDark ? null : AppColors.softShadow,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSoft
                                  : AppColors.softBlue,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.mic_rounded,
                              color: isDark ? Colors.white : AppColors.navy,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Commande vocale',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                                const Text(
                                  'Appuyer pour parler au robot',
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
                          const Icon(
                            Icons.graphic_eq_rounded,
                            color: AppColors.accentBlue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ConsoleRoundButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool isDark;
  final VoidCallback onTap;

  const _ConsoleRoundButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? AppColors.darkSoft : AppColors.surface;
    final fgColor = isDark ? Colors.white : AppColors.navy;

    return Material(
      color: bgColor,
      shape: const CircleBorder(),
      elevation: enabled ? 5 : 0,
      shadowColor: AppColors.navy.withValues(alpha: 0.25),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: enabled
                  ? (isDark ? AppColors.darkBorder : AppColors.haloBlue)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 26,
                color: enabled ? fgColor : AppColors.textSecondary,
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: enabled
                      ? AppColors.accentBlue
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
