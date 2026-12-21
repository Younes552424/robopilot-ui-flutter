import 'package:material_ui/material_ui.dart';

import '../data/initial_data.dart';
import '../state/robo_pilot_state.dart';
import '../widgets/command_history_panel.dart';
import '../widgets/direction_pad.dart';
import '../widgets/speed_control_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/voice_command_panel.dart';

/// Écran de télécommande interactive en simulation locale pour le robot sélectionné.
class RemoteScreen extends StatefulWidget {
  /// État partagé de la simulation RoboPilot UI.
  final RoboPilotState state;

  /// Crée l'écran [RemoteScreen].
  const RemoteScreen({super.key, required this.state});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Sécurité quand l'app passe en arrière-plan ou devient inactive :
  /// ne jamais envoyer un vrai STOP (le node robot le maintient jusqu'à
  /// Reprendre). On maintient la dernière direction à vitesse 0 et on
  /// annule le but ROS en cours. S'il n'y a pas encore eu de commande
  /// directionnelle, on ne publie qu'une annulation de but (pas de STOP).
  void _onAppLifecyclePausedOrInactive() {
    final lastDirection = widget.state.lastCommand?.direction;
    if (lastDirection != null) {
      widget.state.publishCommand(lastDirection, speed: 0);
    }
    widget.state.cancelGoal();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _onAppLifecyclePausedOrInactive();
      case AppLifecycleState.resumed:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final robot = state.selectedRobot;
        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Télécommande'),
            actions: [
              IconButton(
                tooltip: 'Paramètres',
                icon: const Icon(Icons.tune),
                onPressed: () => Navigator.of(context).pushNamed('/settings'),
              ),
              IconButton(
                tooltip: 'Historique',
                icon: const Icon(Icons.history),
                onPressed: () => Navigator.of(context).pushNamed('/history'),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _RobotSummaryCard(
                  robotName: robot.name,
                  robotId: robot.id,
                  battery: robot.battery,
                  isConnected: robot.isConnected,
                  speed: state.speed,
                  safeMode: state.safeMode,
                  isStopped: state.isStopped,
                ),
                const SizedBox(height: 14),
                DirectionPad(
                  isConnected: robot.isConnected,
                  isStopped: state.isStopped,
                  isRealMode: state.isRealMode,
                  onDirectionPressed: state.recordCommand,
                  onDirectionRepublish: state.publishCommand,
                  onStopPressed: () {
                    state.recordCommand(stopDirection);
                    state.publishCommand(stopDirection);
                  },
                  onResumePressed: state.resume,
                ),
                const SizedBox(height: 14),
                SpeedControlCard(
                  speed: state.speed,
                  safeMode: state.safeMode,
                  onSpeedChanged: state.setSpeed,
                  onSafeModeChanged: state.setSafeMode,
                ),
                const SizedBox(height: 14),
                VoiceCommandPanel(
                  onExecuteVoiceCommand: state.executeVoiceCommand,
                ),
                if (state.statusMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    key: const ValueKey<String>('status-feedback-banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: colorScheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.statusMessage!,
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                CommandHistoryPanel(
                  lastCommand: state.lastCommand,
                  commands: state.commands,
                ),
                const SizedBox(height: 20),
                Text(
                  'Raccourcis de navigation',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/settings'),
                        icon: const Icon(Icons.tune),
                        label: const Text('Paramètres'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/history'),
                        icon: const Icon(Icons.history),
                        label: const Text('Historique'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/planner'),
                        icon: const Icon(Icons.route),
                        label: const Text('Planificateur'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RobotSummaryCard extends StatelessWidget {
  final String robotName;
  final String robotId;
  final int battery;
  final bool isConnected;
  final int speed;
  final bool safeMode;
  final bool isStopped;

  const _RobotSummaryCard({
    required this.robotName,
    required this.robotId,
    required this.battery,
    required this.isConnected,
    required this.speed,
    required this.safeMode,
    required this.isStopped,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final batteryColor = battery >= 60
        ? Colors.teal.shade700
        : (battery >= 30 ? Colors.orange.shade800 : Colors.red.shade700);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  child: const Icon(Icons.smart_toy_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        robotName,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Identifiant : $robotId',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: isConnected ? 'Connecté' : 'Déconnecté',
                  icon: isConnected ? Icons.wifi : Icons.wifi_off,
                  color: isConnected
                      ? Colors.green.shade700
                      : Colors.grey.shade700,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      key: const ValueKey<String>('battery-progress'),
                      value: battery / 100,
                      minHeight: 8,
                      color: batteryColor,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(
                  label: 'Batterie : $battery %',
                  icon: Icons.battery_std,
                  color: batteryColor,
                ),
              ],
            ),
            if (battery <= RoboPilotState.lowBatteryThreshold) ...[
              const SizedBox(height: 12),
              Container(
                key: const ValueKey<String>('remote-low-battery-alert'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: colorScheme.error,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Alerte batterie faible ($battery %) : recharge simulée recommandée.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                StatusBadge(
                  label: 'Vitesse : $speed %',
                  icon: Icons.speed,
                  color: colorScheme.primary,
                ),
                StatusBadge(
                  label: safeMode
                      ? 'Mode prudent : Actif (max 40 %)'
                      : 'Mode prudent : Inactif',
                  icon: Icons.shield_outlined,
                  color: safeMode
                      ? Colors.amber.shade900
                      : Colors.blueGrey.shade700,
                ),
                StatusBadge(
                  label: isStopped
                      ? 'Arrêt local : Actif'
                      : 'Arrêt local : Inactif',
                  icon: isStopped
                      ? Icons.pause_circle_outline
                      : Icons.play_circle_outline,
                  color: isStopped
                      ? Colors.red.shade700
                      : Colors.green.shade700,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
