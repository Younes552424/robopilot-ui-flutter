import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class DirectionPad extends StatefulWidget {
  final bool isConnected;
  final bool isStopped;
  final bool isRealMode;
  final ValueChanged<String> onDirectionPressed;
  final ValueChanged<String>? onDirectionRepublish;
  final VoidCallback onStopPressed;
  final VoidCallback onResumePressed;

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

  Widget _buildDirectionButton({
    required String label,
    required IconData icon,
    required String direction,
  }) {
    return _HoldDirectionButton(
      enabled: _canMove,
      label: label,
      icon: icon,
      onPressed: () => widget.onDirectionPressed(direction),
      onHoldRepublish: widget.onDirectionRepublish != null && widget.isRealMode
          ? (dir) => widget.onDirectionRepublish!(dir)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.softShadow,
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.gamepad_rounded,
                  color: AppColors.navy,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.isRealMode
                      ? 'Commandes directionnelles (mode réel)'
                      : 'Commandes directionnelles (simulation)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!widget.isConnected)
            const _NoticeBanner(
              icon: Icons.wifi_off_rounded,
              color: AppColors.textSecondary,
              backgroundColor: AppColors.background,
              message: 'Robot déconnecté : les commandes directionnelles sont désactivées.',
            )
          else if (widget.isStopped)
            _NoticeBanner(
              icon: Icons.pause_circle_filled_rounded,
              color: AppColors.warning,
              backgroundColor: AppColors.warning.withValues(alpha: 0.12),
              message: 'Arrêt local actif : appuyez sur Reprendre pour réactiver les directions.',
            ),
          if (!widget.isConnected || widget.isStopped)
            const SizedBox(height: 14),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDirectionButton(
                  label: 'Avancer',
                  icon: Icons.arrow_upward_rounded,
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
                      icon: Icons.arrow_back_rounded,
                      direction: 'Gauche',
                    ),
                    FilledButton.icon(
                      key: const ValueKey<String>('stop-button'),
                      onPressed: widget.isConnected
                          ? widget.onStopPressed
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.border,
                        disabledForegroundColor: AppColors.textSecondary,
                        minimumSize: const Size(112, 52),
                        elevation: 2,
                        shadowColor: AppColors.accentBlue.withValues(
                          alpha: 0.35,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text(
                        'STOP',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    _buildDirectionButton(
                      label: 'Droite',
                      icon: Icons.arrow_forward_rounded,
                      direction: 'Droite',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDirectionButton(
                  label: 'Reculer',
                  icon: Icons.arrow_downward_rounded,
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
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accentBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Reprendre',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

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
    if (!widget.enabled || widget.onHoldRepublish == null) return;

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
          backgroundColor: AppColors.softBlue,
          foregroundColor: AppColors.navy,
          disabledBackgroundColor: AppColors.background,
          disabledForegroundColor: AppColors.textSecondary.withValues(
            alpha: 0.6,
          ),
          minimumSize: const Size(116, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: widget.enabled ? AppColors.haloBlue : AppColors.border,
            ),
          ),
        ),
        icon: Icon(widget.icon, size: 20),
        label: Text(
          widget.label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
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
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
