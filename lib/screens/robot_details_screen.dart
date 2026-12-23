import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';

class RobotDetailsScreen extends StatelessWidget {
  final RoboPilotState state;

  const RobotDetailsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([state, AppLiveStore.instance]),
      builder: (context, _) {
        final robot = state.selectedRobot;
        final connected = AppLiveStore.instance.isConnected;

        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                onPressed: () {
                  playUiFeedback();
                  Navigator.pushNamed(context, '/settings');
                },
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 240,
                    height: 220,
                    decoration: BoxDecoration(
                      color: (isDark ? AppColors.darkSoft : AppColors.haloBlue)
                          .withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Image.asset(
                      'assets/images/limo_mini.png',
                      height: 170,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${robot.name} ${robot.id}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 5,
                      backgroundColor: connected
                          ? AppColors.online
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      connected ? 'Connecté' : 'Déconnecté',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: isDark ? null : AppColors.softShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Robot Info',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _InfoRow('Modèle', '${robot.name} ${robot.id}'),
                      const Divider(height: 20),
                      _InfoRow('IP Address', '${state.rosHost}:${state.rosPort}'),
                      const Divider(height: 20),
                      _InfoRow(
                        'Mode',
                        state.isRealMode ? 'Réel (ROS 2)' : 'Simulation',
                      ),
                      const Divider(height: 20),
                      _InfoRow('Statut', connected ? 'En ligne' : 'Hors ligne'),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () {
                      playUiFeedback(alert: connected);
                      AppLiveStore.instance.setConnected(
                        !connected,
                        robotName: '${robot.name} ${robot.id}',
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            !connected
                                ? '${robot.name} reconnecté.'
                                : '${robot.name} déconnecté.',
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: connected
                          ? AppColors.danger
                          : AppColors.online,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: Icon(
                      connected ? Icons.link_off_rounded : Icons.link_rounded,
                    ),
                    label: Text(
                      connected ? 'Déconnecter' : 'Reconnecter',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
