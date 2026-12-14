import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';

/// Panneau de réglage de la vitesse (`Slider`) et du mode prudent (`Switch`).
class SpeedControlCard extends StatelessWidget {
  /// Vitesse courante effective (`0..100`).
  final int speed;

  /// Indique si le mode prudent (plafonné à 40 %) est activé.
  final bool safeMode;

  /// Callback appelé lors du déplacement du curseur de vitesse.
  final ValueChanged<int> onSpeedChanged;

  /// Callback appelé lors du basculement du mode prudent.
  final ValueChanged<bool> onSafeModeChanged;

  /// Crée le widget [SpeedControlCard].
  const SpeedControlCard({
    super.key,
    required this.speed,
    required this.safeMode,
    required this.onSpeedChanged,
    required this.onSafeModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Vitesse et sécurité',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$speed %',
                  key: const ValueKey<String>('speed-value-text'),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Slider(
              key: const ValueKey<String>('speed-slider'),
              value: speed.toDouble(),
              min: RoboPilotState.minSpeed.toDouble(),
              max: RoboPilotState.maxSpeed.toDouble(),
              divisions: RoboPilotState.maxSpeed,
              label: '$speed %',
              onChanged: (value) => onSpeedChanged(value.round()),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '0 %',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  safeMode
                      ? 'Plafond mode prudent : ${RoboPilotState.safeModeMaxSpeed} %'
                      : 'Plage complète : 0..100 %',
                  style: textTheme.labelSmall?.copyWith(
                    color: safeMode
                        ? Colors.amber.shade900
                        : colorScheme.onSurfaceVariant,
                    fontWeight: safeMode ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                Text(
                  '100 %',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 6),
            SwitchListTile(
              key: const ValueKey<String>('safe-mode-switch'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                Icons.shield_outlined,
                color: safeMode
                    ? Colors.amber.shade900
                    : colorScheme.onSurfaceVariant,
              ),
              title: const Text('Mode prudent'),
              subtitle: const Text(
                'Plafonne la vitesse simulée à 40 % maximum.',
              ),
              value: safeMode,
              onChanged: onSafeModeChanged,
            ),
          ],
        ),
      ),
    );
  }
}
