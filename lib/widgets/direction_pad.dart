import 'package:material_ui/material_ui.dart';

/// Pavé directionnel ergonomique et bouton d'arrêt local (`STOP` / `Reprendre`).
class DirectionPad extends StatelessWidget {
  /// Indique si le robot sélectionné est connecté dans la simulation.
  final bool isConnected;

  /// Indique si l'état d'arrêt local est actif.
  final bool isStopped;

  /// Callback déclenché lors d'un appui sur une direction autorisée.
  final ValueChanged<String> onDirectionPressed;

  /// Callback déclenché lors d'un appui sur le bouton central `STOP`.
  final VoidCallback onStopPressed;

  /// Callback déclenché lors d'un appui sur le bouton `Reprendre`.
  final VoidCallback onResumePressed;

  /// Crée le widget [DirectionPad].
  const DirectionPad({
    super.key,
    required this.isConnected,
    required this.isStopped,
    required this.onDirectionPressed,
    required this.onStopPressed,
    required this.onResumePressed,
  });

  bool get _canMove => isConnected && !isStopped;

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Commandes directionnelles (simulation)',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (!isConnected)
              _NoticeBanner(
                icon: Icons.wifi_off,
                color: Colors.grey.shade800,
                backgroundColor: colorScheme.surfaceContainerHighest,
                message:
                    'Robot déconnecté : les commandes directionnelles sont désactivées.',
              )
            else if (isStopped)
              _NoticeBanner(
                icon: Icons.pause_circle_filled,
                color: colorScheme.error,
                backgroundColor: colorScheme.errorContainer.withValues(
                  alpha: 0.45,
                ),
                message:
                    'Arrêt local actif : appuyez sur Reprendre pour réactiver les directions.',
              ),
            if (!isConnected || isStopped) const SizedBox(height: 14),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DirectionButton(
                    label: 'Avancer',
                    icon: Icons.arrow_upward,
                    enabled: _canMove,
                    onPressed: () => onDirectionPressed('Avancer'),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _DirectionButton(
                        label: 'Gauche',
                        icon: Icons.arrow_back,
                        enabled: _canMove,
                        onPressed: () => onDirectionPressed('Gauche'),
                      ),
                      FilledButton.icon(
                        key: const ValueKey<String>('stop-button'),
                        onPressed: isConnected ? onStopPressed : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.error,
                          foregroundColor: colorScheme.onError,
                          minimumSize: const Size(112, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text(
                          'STOP',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      _DirectionButton(
                        label: 'Droite',
                        icon: Icons.arrow_forward,
                        enabled: _canMove,
                        onPressed: () => onDirectionPressed('Droite'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _DirectionButton(
                    label: 'Reculer',
                    icon: Icons.arrow_downward,
                    enabled: _canMove,
                    onPressed: () => onDirectionPressed('Reculer'),
                  ),
                ],
              ),
            ),
            if (isStopped) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey<String>('resume-button'),
                onPressed: isConnected ? onResumePressed : null,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Reprendre'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DirectionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  const _DirectionButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      key: ValueKey<String>('direction-$label'),
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        minimumSize: const Size(116, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final String message;

  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
