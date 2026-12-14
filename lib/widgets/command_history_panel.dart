import 'package:material_ui/material_ui.dart';

import '../models/robot_command.dart';
import 'status_badge.dart';

/// Panneau affichant la dernière commande simulée et l'historique des 10 plus récentes.
class CommandHistoryPanel extends StatelessWidget {
  /// Dernière commande enregistrée localement, ou `null` si aucune.
  final RobotCommand? lastCommand;

  /// Liste ordonnée des commandes récentes (la plus récente en tête, max 10).
  final List<RobotCommand> commands;

  /// Crée le widget [CommandHistoryPanel].
  const CommandHistoryPanel({
    super.key,
    required this.lastCommand,
    required this.commands,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const ValueKey<String>('last-command-card'),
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
                Text(
                  'Dernière commande',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (lastCommand == null)
                  Text(
                    'Aucune commande simulée enregistrée pour le moment.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: lastCommand!.direction,
                        icon: Icons.navigation_outlined,
                        color: colorScheme.primary,
                      ),
                      StatusBadge(
                        label: '${lastCommand!.speed} %',
                        icon: Icons.speed,
                        color: Colors.teal.shade700,
                      ),
                      StatusBadge(
                        label: lastCommand!.formatTime(),
                        icon: Icons.schedule,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          key: const ValueKey<String>('recent-commands-card'),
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
                      'Journal des 10 dernières commandes',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${commands.length}/10',
                      key: const ValueKey<String>('commands-count-text'),
                      style: textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (commands.isEmpty)
                  Text(
                    'Le journal local est vide.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: commands.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final cmd = commands[index];
                      return ListTile(
                        key: ValueKey<String>('command-item-$index'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          cmd.direction == 'STOP'
                              ? Icons.stop_circle_outlined
                              : Icons.subdirectory_arrow_right,
                          color: cmd.direction == 'STOP'
                              ? colorScheme.error
                              : colorScheme.primary,
                        ),
                        title: Text(
                          '${cmd.direction} • ${cmd.speed} %',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text('Robot ${cmd.robotId}'),
                        trailing: Text(
                          cmd.formatTime(),
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
