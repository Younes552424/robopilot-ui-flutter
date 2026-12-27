import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';
import '../theme/app_theme.dart';
import '../widgets/robopilot_bottom_nav.dart';

class SettingsScreen extends StatefulWidget {
  final RoboPilotState state;

  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;

  Future<void> _editRosEndpoint() async {
    final ipController = TextEditingController(text: widget.state.rosHost);
    final portController =
        TextEditingController(text: widget.state.rosPort.toString());

    final result = await showDialog<({String host, int port})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adresse du robot ROS 2'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Adresse IP ou hôte',
                hintText: '192.168.1.42',
                border: OutlineInputBorder(),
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
            onPressed: () {
              final host = RoboPilotState.normalizeRosHost(ipController.text);
              final port = int.tryParse(portController.text.trim());
              if (host.isNotEmpty &&
                  port != null &&
                  port >= 1 &&
                  port <= 65535) {
                Navigator.pop(ctx, (host: host, port: port));
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (result != null && mounted) {
      widget.state.setRosConfig(result.host, result.port);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cible ROS 2 mise à jour : ws://${result.host}:${result.port}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : AppColors.surface;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.state,
        appThemeMode,
        appSoundEnabled,
      ]),
      builder: (context, _) {
        final speed = widget.state.speed;
        final currentMode = appThemeMode.value;
        final soundOn = appSoundEnabled.value;

        return Scaffold(
          appBar: AppBar(
            leading: const Icon(Icons.settings_rounded),
            title: const Text('Settings'),
            centerTitle: false,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              InkWell(
                onTap: () {
                  playUiFeedback();
                  Navigator.pushNamed(context, '/profile');
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.border,
                    ),
                    boxShadow: isDark ? null : AppColors.softShadow,
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.softBlue,
                        child: Icon(
                          Icons.person_rounded,
                          color: AppColors.navy,
                          size: 30,
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Engineer',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'engineer@robopilot.app',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'App Preferences',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                  boxShadow: isDark ? null : AppColors.softShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.palette_outlined),
                        SizedBox(width: 10),
                        Text(
                          'Thème de l’application',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ThemeChoiceChip(
                            label: 'Clair',
                            icon: Icons.light_mode_rounded,
                            selected: currentMode != ThemeMode.dark,
                            onTap: () {
                              appThemeMode.value = ThemeMode.light;
                              playUiFeedback();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ThemeChoiceChip(
                            label: 'Sombre',
                            icon: Icons.dark_mode_rounded,
                            selected: currentMode == ThemeMode.dark,
                            onTap: () {
                              appThemeMode.value = ThemeMode.dark;
                              playUiFeedback();
                            },
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.notifications_none_rounded),
                      title: const Text('Notifications'),
                      value: _notifications,
                      activeThumbColor: AppColors.accentBlue,
                      onChanged: (v) {
                        playUiFeedback();
                        setState(() => _notifications = v);
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.volume_up_outlined),
                      title: const Text('Sound Effects'),
                      subtitle: Text(
                        soundOn ? 'Actif (son + vibration)' : 'Désactivé',
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: soundOn,
                      activeThumbColor: AppColors.accentBlue,
                      onChanged: (v) {
                        appSoundEnabled.value = v;
                        if (v) playUiFeedback();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Paramètres robot',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                  boxShadow: isDark ? null : AppColors.softShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Vitesse par défaut',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$speed%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: speed.toDouble().clamp(0, 100),
                      min: 0,
                      max: 100,
                      activeColor: AppColors.accentBlue,
                      onChanged: (v) => widget.state.setSpeed(v.round()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Connexion ROS 2 (Mode Réel)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                  boxShadow: isDark ? null : AppColors.softShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(Icons.router_outlined),
                      title: const Text('Mode Réel (ROS 2)'),
                      subtitle: Text(
                        widget.state.isRealMode
                            ? (widget.state.rosConnected
                                ? 'Connecté'
                                : 'Déconnecté${widget.state.rosBridge.lastError != null ? ' : ${widget.state.rosBridge.lastError}' : ''}')
                            : 'Simulation locale active',
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: widget.state.isRealMode,
                      activeThumbColor: AppColors.accentBlue,
                      onChanged: (enabled) {
                        playUiFeedback();
                        widget.state.setRealMode(enabled);
                      },
                    ),
                    const Divider(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Endpoint WebSocket',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'ws://${widget.state.rosHost}:${widget.state.rosPort}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _editRosEndpoint,
                          icon: const Icon(Icons.edit_rounded, size: 18),
                          label: const Text('Modifier'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: const RoboPilotBottomNav(currentIndex: 2),
        );
      },
    );
  }
}

class _ThemeChoiceChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accentBlue
              : (isDark ? AppColors.darkSoft : AppColors.background),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.accentBlue
                : (isDark ? AppColors.darkBorder : AppColors.border),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? Colors.white
                  : (isDark ? Colors.white70 : AppColors.textPrimary),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : (isDark ? Colors.white70 : AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
