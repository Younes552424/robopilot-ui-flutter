import 'package:material_ui/material_ui.dart';

import '../models/robot.dart';
import '../state/robo_pilot_state.dart';
import 'status_badge.dart';

/// Carte présentant un robot simulé et permettant de le sélectionner ou de le piloter.
class RobotCard extends StatelessWidget {
  /// Robot affiché dans la carte.
  final Robot robot;

  /// Indique si ce robot correspond actuellement à `selectedRobotId`.
  final bool isSelected;

  /// Action déclenchée lors d'un appui sur la carte.
  final VoidCallback onSelect;

  /// Action déclenchée lors d'un appui sur le bouton « Piloter ».
  final VoidCallback onPilot;

  /// Crée une carte [RobotCard].
  const RobotCard({
    super.key,
    required this.robot,
    required this.isSelected,
    required this.onSelect,
    required this.onPilot,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final connectionColor =
        robot.isConnected ? Colors.green.shade700 : Colors.grey.shade700;
    final batteryColor = _batteryColor(robot.battery);

    return Card(
      key: ValueKey<String>('robot-card-${robot.id}'),
      elevation: isSelected ? 3 : 1,
      clipBehavior: Clip.antiAlias,
      color: isSelected
          ? colorScheme.primaryContainer.withValues(alpha: 0.35)
          : colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: isSelected
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                    foregroundColor: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurfaceVariant,
                    child: const Icon(Icons.smart_toy_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                robot.name,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                robot.id,
                                style: textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label:
                                  robot.isConnected ? 'Connecté' : 'Déconnecté',
                              icon: robot.isConnected
                                  ? Icons.wifi
                                  : Icons.wifi_off,
                              color: connectionColor,
                            ),
                            StatusBadge(
                              label: '${robot.battery} %',
                              icon: _batteryIcon(robot.battery),
                              color: batteryColor,
                            ),
                            if (robot.battery <=
                                RoboPilotState.lowBatteryThreshold)
                              StatusBadge(
                                key: ValueKey<String>(
                                  'low-battery-badge-${robot.id}',
                                ),
                                label: 'Batterie faible',
                                icon: Icons.warning_amber_rounded,
                                color: Colors.red.shade700,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    StatusBadge(
                      label: 'Sélectionné',
                      icon: Icons.check_circle,
                      color: colorScheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Vitesse : ${robot.speed} %',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'Mode prudent : ${robot.safeMode ? 'Actif' : 'Inactif'}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    key: ValueKey<String>('pilot-button-${robot.id}'),
                    onPressed: onPilot,
                    icon: const Icon(Icons.gamepad_outlined, size: 18),
                    label: const Text('Piloter'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _batteryIcon(int battery) {
    if (battery >= 80) return Icons.battery_full;
    if (battery >= 40) return Icons.battery_4_bar;
    return Icons.battery_2_bar;
  }

  Color _batteryColor(int battery) {
    if (battery >= 60) return Colors.teal.shade700;
    if (battery >= 30) return Colors.orange.shade800;
    return Colors.red.shade700;
  }
}
