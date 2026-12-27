import 'package:material_ui/material_ui.dart';

import '../state/app_live_store.dart';
import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';
import '../widgets/wave_background.dart';

class AddRobotScreen extends StatefulWidget {
  final RoboPilotState? state;

  const AddRobotScreen({super.key, this.state});

  @override
  State<AddRobotScreen> createState() => _AddRobotScreenState();
}

class _AddRobotScreenState extends State<AddRobotScreen> {
  bool _isScanning = false;

  Future<void> _scanForRobots() async {
    setState(() => _isScanning = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _isScanning = false);

    final host = widget.state?.rosHost ?? '127.0.0.1';
    final port = widget.state?.rosPort ?? 9090;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cible ROS 2 actuelle : ws://$host:$port'),
      ),
    );
  }

  Future<void> _showManualIpDialog() async {
    final initialHost = widget.state?.rosHost ?? '127.0.0.1';
    final initialPort = (widget.state?.rosPort ?? 9090).toString();
    final ipController = TextEditingController(text: initialHost);
    final portController = TextEditingController(text: initialPort);

    final result = await showDialog<({String host, int port})>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Connexion manuelle ROS',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Adresse IP du robot',
                hintText: initialHost,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: portController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Port WebSocket (rosbridge)',
                hintText: '9090',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final ip = RoboPilotState.normalizeRosHost(ipController.text);
              final port = int.tryParse(portController.text.trim());
              if (ip.isNotEmpty && port != null && port >= 1 && port <= 65535) {
                Navigator.pop(ctx, (host: ip, port: port));
              }
            },
            child: const Text('Connecter'),
          ),
        ],
      ),
    );

    if (result != null && mounted) {
      final endpoint = 'ws://${result.host}:${result.port}';
      final state = widget.state;
      if (state != null) {
        state.setRosConfig(result.host, result.port);
        state.setRealMode(true);
        AppLiveStore.instance.setConnected(
          true,
          robotName: '${state.selectedRobot.name} (${result.host})',
        );
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Connexion ROS 2 vers $endpoint')));
      Navigator.pop(context, endpoint);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Add Robot')),
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomWave(height: 110),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 36),
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 210,
                      height: 210,
                      decoration: const BoxDecoration(
                        color: AppColors.haloBlue,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/images/limo_mini.png',
                        height: 150,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.navy,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: AppColors.softShadow,
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Discover Your Robot',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Connect a new robot to start controlling it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _isScanning ? null : _scanForRobots,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    icon: _isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sensors_rounded),
                    label: Text(
                      _isScanning ? 'Scanning...' : 'Scan for Robots',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'or',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: OutlinedButton(
                    onPressed: _showManualIpDialog,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.navy,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Text(
                      'Enter IP Manually',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
