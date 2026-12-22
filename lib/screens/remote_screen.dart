import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/initial_data.dart';
import '../services/simulated_lidar.dart';
import '../state/robo_pilot_state.dart';
import '../widgets/command_history_panel.dart';
import '../widgets/direction_pad.dart';
import '../widgets/lidar_radar.dart';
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
  final SimulatedLidar _simulatedLidar = SimulatedLidar();
  StreamSubscription<Map<String, dynamic>>? _scanSubscription;
  Timer? _offlineCheckTimer;
  Map<String, dynamic>? _scanData;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.addListener(_onStateChanged);
    _updateSimulatedLidar();
    _subscribeToScan();
    _startOfflineCheckTimer();
  }

  void _onStateChanged() {
    _updateSimulatedLidar();
    _subscribeToScan();
    setState(() {});
  }

  void _updateSimulatedLidar() {
    if (widget.state.isRealMode) {
      _simulatedLidar.stop();
    } else {
      _simulatedLidar.start();
    }
  }

  void _subscribeToScan() {
    _scanSubscription?.cancel();
    final stream = widget.state.isRealMode
        ? widget.state.rosBridge.scanStream
        : _simulatedLidar.scanStream;
    _scanSubscription = stream.listen((data) {
      if (mounted) {
        setState(() {
          _scanData = data;
        });
      }
    });
  }

  void _startOfflineCheckTimer() {
    _offlineCheckTimer?.cancel();
    _offlineCheckTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final state = widget.state;
      if (state.isRealMode &&
          state.rosBridge.isScanOffline &&
          _scanData != null) {
        setState(() {
          _scanData = null;
        });
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.state.removeListener(_onStateChanged);
    _scanSubscription?.cancel();
    _offlineCheckTimer?.cancel();
    _simulatedLidar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final robot = widget.state.selectedRobot;
    final Map<String, dynamic>? scanData = _scanData;

    return Scaffold(
      appBar: AppBar(
        title: Text('Télécommande'),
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
              speed: widget.state.speed,
              safeMode: widget.state.safeMode,
              isStopped: widget.state.isStopped,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/settings'),
                  child: const Text('Paramètres'),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/history'),
                  child: const Text('Historique'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DirectionPad(
              isConnected: robot.isConnected,
              isStopped: widget.state.isStopped,
              isRealMode: widget.state.isRealMode,
              onDirectionPressed: widget.state.recordCommand,
              onDirectionRepublish: widget.state.publishCommand,
              onStopPressed: () {
                widget.state.recordCommand(stopDirection);
                widget.state.publishCommand(stopDirection);
              },
              onResumePressed: widget.state.resume,
            ),
            const SizedBox(height: 14),
            SpeedControlCard(
              speed: widget.state.speed,
              safeMode: widget.state.safeMode,
              onSpeedChanged: widget.state.setSpeed,
              onSafeModeChanged: widget.state.setSafeMode,
            ),
            const SizedBox(height: 14),
            _LidarRadarSection(
              scanData: scanData,
              state: widget.state,
            ),
            const SizedBox(height: 14),
            VoiceCommandPanel(
              onExecuteVoiceCommand: widget.state.executeVoiceCommand,
            ),
            const SizedBox(height: 14),
            CommandHistoryPanel(
              lastCommand: widget.state.lastCommand,
              commands: widget.state.commands,
            ),
            if (widget.state.statusMessage != null) ...[
              const SizedBox(height: 14),
              Container(
                key: const ValueKey<String>('status-feedback-banner'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.state.statusMessage!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Widget affichant le radar LiDAR selon le mode (Simulation / Réel).
class _LidarRadarSection extends StatelessWidget {
  final Map<String, dynamic>? scanData;
  final RoboPilotState state;

  const _LidarRadarSection({
    required this.scanData,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final bool simulationMode = !state.isRealMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Radar LiDAR',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              simulationMode ? 'Données simulées' : 'Mode Réel (ROS 2)',
              style: textTheme.bodySmall?.copyWith(
                color: simulationMode
                    ? Colors.amber.shade400
                    : Colors.teal.shade400,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LidarRadar(
          scanData: scanData,
          isOffline: state.isRealMode ? state.rosBridge.isScanOffline : false,
          offlineMessage: 'En attente du LiDAR…',
        ),
        const SizedBox(height: 8),
        if (scanData != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              finalTextBlock(
                front: scanData!['front'],
                blocked: scanData!['blocked'],
                textTheme: textTheme,
                colorScheme: colorScheme,
              ),
              if (scanData!['blocked'] == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Obstacle détecté (protection obstacles inactive)',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

Widget finalTextBlock({
  required dynamic front,
  required dynamic blocked,
  required TextTheme textTheme,
  required ColorScheme colorScheme,
}) {
  return Text(
    'Distance frontale : ${_formatDistance(front)} m',
    style: textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: blocked == true ? Colors.red.shade400 : colorScheme.onSurface,
    ),
  );
}

String _formatDistance(dynamic value) {
  if (value == null) return '—';
  final n = value as num?;
  if (n == null) return '—';
  return n.toStringAsFixed(2);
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