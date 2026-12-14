import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';
import '../widgets/robot_card.dart';

/// Écran d'accueil « Mes robots » listant les robots simulés disponibles.
class HomeScreen extends StatelessWidget {
  /// État partagé de la simulation locale RoboPilot UI.
  final RoboPilotState state;

  /// Crée l'écran [HomeScreen].
  const HomeScreen({
    super.key,
    required this.state,
  });

  void _selectAndOpenRemote(BuildContext context, String robotId) {
    state.selectRobot(robotId);
    Navigator.of(context).pushNamed('/remote');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;
        final robots = state.robots;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Mes robots'),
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
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.science_outlined,
                      color: colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mode simulation locale • Sélectionnez un robot pour '
                        'synchroniser l\'état ou ouvrez sa télécommande.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final robot in robots) ...[
                RobotCard(
                  robot: robot,
                  isSelected: robot.id == state.selectedRobotId,
                  onSelect: () => state.selectRobot(robot.id),
                  onPilot: () => _selectAndOpenRemote(context, robot.id),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 8),
              Text(
                'Accès rapide',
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
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
