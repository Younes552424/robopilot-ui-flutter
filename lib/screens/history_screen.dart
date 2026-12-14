import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';
import '../widgets/status_badge.dart';

/// Écran d'historique local affichant les commandes simulées du plus récent au plus ancien.
class HistoryScreen extends StatelessWidget {
  /// État partagé de la simulation RoboPilot UI.
  final RoboPilotState state;

  /// Crée l'écran [HistoryScreen].
  const HistoryScreen({super.key, required this.state});

  Future<void> _confirmClearHistory(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Effacer l\'historique ?'),
          content: const Text(
            'Toutes les commandes enregistrées dans la simulation locale '
            'seront supprimées.',
          ),
          actions: [
            TextButton(
              key: const ValueKey<String>('cancel-clear-history-button'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const ValueKey<String>('confirm-clear-history-button'),
              onPressed: () {
                state.clearCommands();
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Confirmer'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final commands = state.commands;
        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Historique'),
            actions: [
              TextButton.icon(
                key: const ValueKey<String>('clear-history-button'),
                onPressed: commands.isEmpty
                    ? null
                    : () => _confirmClearHistory(context),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Effacer'),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: commands.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_toggle_off,
                          size: 56,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Aucune commande simulée enregistrée localement pour le moment.',
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Les commandes enregistrées depuis la télécommande '
                          'apparaîtront ici de la plus récente à la plus ancienne.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Commandes simulées récentes',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          StatusBadge(
                            label: '${commands.length}/10',
                            icon: Icons.history,
                            color: colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: commands.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final command = commands[index];
                          final robotName =
                              state.robotNameById(command.robotId) ??
                              command.robotId;
                          final isStop = command.direction == 'STOP';

                          return ListTile(
                            key: ValueKey<String>('history-item-$index'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: isStop
                                  ? colorScheme.errorContainer
                                  : colorScheme.primaryContainer,
                              foregroundColor: isStop
                                  ? colorScheme.onErrorContainer
                                  : colorScheme.onPrimaryContainer,
                              child: Icon(
                                isStop
                                    ? Icons.stop_circle_outlined
                                    : Icons.navigation_outlined,
                              ),
                            ),
                            title: Text(
                              '${command.direction} • ${command.speed} %',
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text('$robotName (${command.robotId})'),
                            trailing: Text(
                              command.formatTime(),
                              style: textTheme.labelLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
