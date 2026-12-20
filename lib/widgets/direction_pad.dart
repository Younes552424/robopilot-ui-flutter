import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Pavé directionnel ergonomique et bouton d'arrêt local (`STOP` / `Reprendre`).
///
/// En mode Réel, maintenir une touche directionnelle repousse la commande
/// sur le réseau toutes les 150 ms (hold-to-resend). L'enregistrement local
/// via [onDirectionPressed] n'a lieu qu'une seule fois par pression.
class DirectionPad extends StatefulWidget {
  /// Indique si le robot sélectionné est connecté dans la simulation.
  final bool isConnected;

  /// Indique si l'état d'arrêt local est actif.
  final bool isStopped;

  /// Indique si le mode Réel (ROS 2) est actif.
  final bool isRealMode;

  /// Callback déclenché une seule fois lors d'un appui sur une direction autorisée.
  final ValueChanged<String> onDirectionPressed;

  /// Callback appelé toutes les 150 ms tant qu'une direction est maintenue
  /// (uniquement en mode Réel, republication réseau uniquement).
  final ValueChanged<String>? onDirectionRepublish;

  /// Callback déclenché lors d'un appui sur le bouton central `STOP`.
  final VoidCallback onStopPressed;

  /// Callback déclenché lors d'un appui sur le bouton `Reprendre`.
  final VoidCallback onResumePressed;

  /// Crée le widget [DirectionPad].
  const DirectionPad({
    super.key,
    required this.isConnected,
    required this.isStopped,
    required this.isRealMode,
    required this.onDirectionPressed,
    this.onDirectionRepublish,
    required this.onStopPressed,
    required this.onResumePressed,
  });

  @override
  State<DirectionPad> createState() => _DirectionPadState();
}

class _DirectionPadState extends State<DirectionPad> {
  bool get _canMove => widget.isConnected && !widget.isStopped;

  Timer? _holdTimer;

  void _startHold(String direction) {
    // Enregistrement local une seule fois par pression.
    widget.onDirectionPressed(direction);

    // Republication réseau toutes les 150 ms en mode Réel.
    if (!widget.isRealMode || widget.onDirectionRepublish == null) return;

    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(
      const Duration(milliseconds: 150),
      (_) => widget.onDirectionRepublish!(direction),
    );
  }

  void _stopHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  @override
  void dispose() {
    _stopHold();
    super.dispose();
  }

  Widget _buildDirectionButton({
    required String label,
    required IconData icon,
    required String direction,
  }) {
    return _HoldDirectionButton(
      enabled: _canMove,
      label: label,
      icon: icon,
      onPressed: () => _startHold(direction),
      onHoldRepublish: widget.onDirectionRepublish != null && widget.isRealMode
          ? (dir) => widget.onDirectionRepublish!(dir)
          : null,
    );
  }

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
            if (!widget.isConnected)
              _NoticeBanner(
                icon: Icons.wifi_off,
                color: Colors.grey.shade800,
                backgroundColor: colorScheme.surfaceContainerHighest,
                message:
                    'Robot déconnecté : les commandes directionnelles sont désactivées.',
              )
            else if (widget.isStopped)
              _NoticeBanner(
                icon: Icons.pause_circle_filled,
                color: colorScheme.error,
                backgroundColor: colorScheme.errorContainer.withValues(
                  alpha: 0.45,
                ),
                message:
                    'Arrêt local actif : appuyez sur Reprendre pour réactiver les directions.',
              ),
            if (!widget.isConnected || widget.isStopped) const SizedBox(height: 14),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildDirectionButton(
                    label: 'Avancer',
                    icon: Icons.arrow_upward,
                    direction: 'Avancer',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildDirectionButton(
                        label: 'Gauche',
                        icon: Icons.arrow_back,
                        direction: 'Gauche',
                      ),
                      FilledButton.icon(
                        key: const ValueKey<String>('stop-button'),
                        onPressed: widget.isConnected ? widget.onStopPressed : null,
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
                      _buildDirectionButton(
                        label: 'Droite',
                        icon: Icons.arrow_forward,
                        direction: 'Droite',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildDirectionButton(
                    label: 'Reculer',
                    icon: Icons.arrow_downward,
                    direction: 'Reculer',
                  ),
                ],
              ),
            ),
            if (widget.isStopped) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey<String>('resume-button'),
                onPressed: widget.isConnected ? widget.onResumePressed : null,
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

/// Bouton directionnel avec support press-and-hold.
///
/// - `onPressed` est appelé une seule fois à l'appui (enregistrement local).
/// - `onHoldRepublish` est appelé toutes les 150 ms tant que le doigt reste
///   appuyé (republication réseau uniquement, mode Réel).
class _HoldDirectionButton extends StatefulWidget {
  final bool enabled;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final ValueChanged<String>? onHoldRepublish;

  const _HoldDirectionButton({
    required this.enabled,
    required this.label,
    required this.icon,
    this.onPressed,
    this.onHoldRepublish,
  });

  @override
  State<_HoldDirectionButton> createState() => _HoldDirectionButtonState();
}

class _HoldDirectionButtonState extends State<_HoldDirectionButton> {
  Timer? _holdTimer;

  void _startHold() {
    if (!widget.enabled) return;
    widget.onPressed?.call();
    if (widget.onHoldRepublish == null) return;

    final label = widget.label;
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(
      const Duration(milliseconds: 150),
      (_) => widget.onHoldRepublish!(label),
    );
  }

  void _stopHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  @override
  void dispose() {
    _stopHold();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _startHold(),
      onTapUp: (_) => _stopHold(),
      onTapCancel: _stopHold,
      child: FilledButton.tonalIcon(
        key: ValueKey<String>('direction-${widget.label}'),
        onPressed: widget.enabled ? widget.onPressed : null,
        style: FilledButton.styleFrom(
          minimumSize: const Size(116, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(widget.icon),
        label: Text(widget.label),
      ),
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
