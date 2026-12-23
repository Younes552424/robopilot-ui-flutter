import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';

/// Écran Console épuré : contient uniquement la manette de commande
/// (AV / AR / G / D + bouton central STOP / GO) reliée au pont ROS 2.
class RemoteScreen extends StatefulWidget {
  final RoboPilotState state;

  const RemoteScreen({super.key, required this.state});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  Timer? _holdRepublishTimer;

  @override
  void dispose() {
    _stopHoldRepublish();
    super.dispose();
  }

  void _startHoldRepublish(BuildContext context, String command) {
    _stopHoldRepublish();
    _send(context, command);
    if (!widget.state.isRealMode ||
        !widget.state.rosConnected ||
        widget.state.isStopped) {
      return;
    }
    _holdRepublishTimer = Timer.periodic(
      const Duration(milliseconds: 150),
      (_) {
        if (!mounted ||
            !widget.state.isRealMode ||
            !widget.state.rosConnected ||
            widget.state.isStopped) {
          _stopHoldRepublish();
          return;
        }
        widget.state.publishCommand(command);
      },
    );
  }

  void _stopHoldRepublish() {
    _holdRepublishTimer?.cancel();
    _holdRepublishTimer = null;
  }

  void _send(BuildContext context, String command) {
    final isExempt = command == 'STOP' || command == 'Reprendre';

    if (!widget.state.isRealMode &&
        !AppLiveStore.instance.isConnected &&
        !isExempt) {
      playUiFeedback(alert: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Robot déconnecté : reconnectez-le pour envoyer des commandes.',
          ),
        ),
      );
      return;
    }

    if (widget.state.isRealMode && !widget.state.rosConnected && !isExempt) {
      playUiFeedback(alert: true);
      final err = widget.state.rosBridge.lastError;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ROS 2 déconnecté (ws://${widget.state.rosHost}:${widget.state.rosPort})'
            '${err != null ? ' : $err' : ''}',
          ),
        ),
      );
      return;
    }

    if (widget.state.isStopped && !isExempt) {
      playUiFeedback(alert: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Arrêt actif : appuyez sur GO pour reprendre les commandes.',
          ),
        ),
      );
      return;
    }

    playUiFeedback(alert: command == 'STOP');
    if (command == 'Reprendre') {
      widget.state.resume();
      AppLiveStore.instance.logCommand(command, source: 'Console');
      return;
    }

    final recorded = widget.state.recordCommand(command);
    if (widget.state.isRealMode && (recorded || command == 'STOP')) {
      widget.state.publishCommand(command);
    }
    AppLiveStore.instance.logCommand(command, source: 'Console');
  }

  void _toggleConnection() {
    final isRealMode = widget.state.isRealMode;
    final currentlyConnected = isRealMode
        ? widget.state.rosConnected
        : AppLiveStore.instance.isConnected;
    playUiFeedback(alert: currentlyConnected);

    if (isRealMode) {
      if (currentlyConnected) {
        widget.state.rosBridge.disconnect();
      } else {
        widget.state.rosBridge.connect(
          widget.state.rosHost,
          widget.state.rosPort,
        );
      }
    } else {
      AppLiveStore.instance.setConnected(
        !currentlyConnected,
        robotName:
            '${widget.state.selectedRobot.name} ${widget.state.selectedRobot.id}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.surface;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.state, AppLiveStore.instance]),
      builder: (context, _) {
        final connected = AppLiveStore.instance.isConnected;
        final isRealMode = widget.state.isRealMode;
        final rosConnected = widget.state.rosConnected;
        final isStopped = widget.state.isStopped;
        final canMove = isRealMode
            ? (rosConnected && !isStopped)
            : (connected && !isStopped);
        final headerConnected = isRealMode ? rosConnected : connected;
        final ledColor = isStopped
            ? AppColors.danger
            : (headerConnected ? AppColors.online : AppColors.warning);
        final headerLabel = isStopped
            ? 'ARRÊT ACTIF (STOP)'
            : (isRealMode
                ? (rosConnected
                    ? 'ROS 2 · ${widget.state.rosHost}:${widget.state.rosPort}'
                    : 'ROS DÉCONNECTÉ · ${widget.state.rosHost}:${widget.state.rosPort}')
                : (connected
                    ? '${widget.state.selectedRobot.name} · SIMULATION'
                    : 'DÉCONNECTÉ'));

        return Scaffold(
          appBar: AppBar(
            title: const Text('Console'),
            actions: [
              IconButton(
                tooltip: headerConnected ? 'Déconnecter' : 'Reconnecter',
                onPressed: _toggleConnection,
                icon: Icon(
                  headerConnected
                      ? Icons.wifi_rounded
                      : Icons.wifi_off_rounded,
                  color: headerConnected ? AppColors.online : AppColors.warning,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 380),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.border,
                      width: 1.5,
                    ),
                    boxShadow: isDark ? null : AppColors.softShadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkBg
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: ledColor.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: ledColor.withValues(alpha: 0.22),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 4,
                              decoration: BoxDecoration(
                                color: ledColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              headerLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                                color: ledColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: 268,
                        height: 268,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 256,
                              height: 256,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? AppColors.darkBg
                                    : AppColors.background,
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : AppColors.border,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 16,
                              child: _ConsoleRoundButton(
                                key: const ValueKey<String>(
                                  'direction-Avancer',
                                ),
                                icon: Icons.keyboard_arrow_up_rounded,
                                label: 'AV',
                                enabled: canMove,
                                isDark: isDark,
                                onPressStart: () =>
                                    _startHoldRepublish(context, 'Avancer'),
                                onPressEnd: _stopHoldRepublish,
                              ),
                            ),
                            Positioned(
                              bottom: 16,
                              child: _ConsoleRoundButton(
                                key: const ValueKey<String>(
                                  'direction-Reculer',
                                ),
                                icon: Icons.keyboard_arrow_down_rounded,
                                label: 'AR',
                                enabled: canMove,
                                isDark: isDark,
                                onPressStart: () =>
                                    _startHoldRepublish(context, 'Reculer'),
                                onPressEnd: _stopHoldRepublish,
                              ),
                            ),
                            Positioned(
                              left: 16,
                              child: _ConsoleRoundButton(
                                key: const ValueKey<String>('direction-Gauche'),
                                icon: Icons.keyboard_arrow_left_rounded,
                                label: 'G',
                                enabled: canMove,
                                isDark: isDark,
                                onPressStart: () =>
                                    _startHoldRepublish(context, 'Gauche'),
                                onPressEnd: _stopHoldRepublish,
                              ),
                            ),
                            Positioned(
                              right: 16,
                              child: _ConsoleRoundButton(
                                key: const ValueKey<String>('direction-Droite'),
                                icon: Icons.keyboard_arrow_right_rounded,
                                label: 'D',
                                enabled: canMove,
                                isDark: isDark,
                                onPressStart: () =>
                                    _startHoldRepublish(context, 'Droite'),
                                onPressEnd: _stopHoldRepublish,
                              ),
                            ),
                            Material(
                              color: isStopped
                                  ? AppColors.online
                                  : AppColors.danger,
                              shape: const CircleBorder(),
                              elevation: 8,
                              shadowColor: (isStopped
                                      ? AppColors.online
                                      : AppColors.danger)
                                  .withValues(alpha: 0.45),
                              child: InkWell(
                                key: ValueKey<String>(
                                  isStopped ? 'resume-button' : 'stop-button',
                                ),
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  _stopHoldRepublish();
                                  _send(
                                    context,
                                    isStopped ? 'Reprendre' : 'STOP',
                                  );
                                },
                                child: SizedBox(
                                  width: 86,
                                  height: 86,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        isStopped
                                            ? Icons.play_arrow_rounded
                                            : Icons.stop_rounded,
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                      Text(
                                        isStopped ? 'GO' : 'STOP',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ConsoleRoundButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool isDark;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;

  const _ConsoleRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.isDark,
    required this.onPressStart,
    required this.onPressEnd,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? AppColors.darkSoft : AppColors.surface;
    final fgColor = isDark ? Colors.white : AppColors.navy;

    return Listener(
      onPointerDown: enabled ? (_) => onPressStart() : null,
      onPointerUp: enabled ? (_) => onPressEnd() : null,
      onPointerCancel: enabled ? (_) => onPressEnd() : null,
      child: Material(
        color: bgColor,
        shape: const CircleBorder(),
        elevation: enabled ? 5 : 0,
        shadowColor: AppColors.navy.withValues(alpha: 0.25),
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: enabled
                  ? (isDark ? AppColors.darkBorder : AppColors.haloBlue)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 28,
                color: enabled ? fgColor : AppColors.textSecondary,
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: enabled
                      ? AppColors.accentBlue
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
