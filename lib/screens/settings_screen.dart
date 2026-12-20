import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';
import '../widgets/speed_control_card.dart';
import '../widgets/status_badge.dart';

/// Écran de paramètres locaux du robot sélectionné (nom, vitesse de départ, mode prudent).
class SettingsScreen extends StatefulWidget {
  /// État partagé de la simulation RoboPilot UI.
  final RoboPilotState state;

  /// Crée l'écran [SettingsScreen].
  const SettingsScreen({
    super.key,
    required this.state,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _rosHostController;
  late final TextEditingController _rosPortController;

  late String _syncedRobotId;
  late int _draftSpeed;
  late bool _draftSafeMode;
  String? _feedbackMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _rosHostController = TextEditingController(text: widget.state.rosHost);
    _rosPortController = TextEditingController(
      text: widget.state.rosPort.toString(),
    );
    _syncDraftFromState(clearFeedback: false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _rosHostController.dispose();
    _rosPortController.dispose();
    super.dispose();
  }

  void _syncDraftFromState({bool clearFeedback = true}) {
    final robot = widget.state.selectedRobot;
    _syncedRobotId = robot.id;
    _nameController.text = robot.name;
    _draftSafeMode = widget.state.safeMode;
    _draftSpeed = widget.state.speed;
    if (clearFeedback) {
      _feedbackMessage = null;
    }
  }

  void _onSelectRobot(String robotId) {
    widget.state.selectRobot(robotId);
    setState(() {
      _syncDraftFromState();
    });
    _formKey.currentState?.validate();
  }

  void _onSavePressed() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      setState(() {
        _feedbackMessage = null;
      });
      return;
    }

    widget.state.applySelectedRobotSettings(
      name: _nameController.text,
      speed: _draftSpeed,
      safeMode: _draftSafeMode,
    );

    setState(() {
      _syncDraftFromState(clearFeedback: false);
      _feedbackMessage =
          'Réglages locaux enregistrés pour ${widget.state.selectedRobot.name}.';
    });
  }

  void _onResetPressed() {
    widget.state.resetSelectedRobotSettings();
    setState(() {
      _syncDraftFromState(clearFeedback: false);
      _feedbackMessage =
          'Réglages initiaux rétablis pour ${widget.state.selectedRobot.name}.';
    });
    _formKey.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final robot = widget.state.selectedRobot;
        if (_syncedRobotId != robot.id) {
          _syncDraftFromState(clearFeedback: false);
        }

        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Paramètres'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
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
                                      'Robot sélectionné : ${robot.name} (${robot.id})',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Vitesse active : ${widget.state.speed} % • '
                                      'Mode prudent : ${widget.state.safeMode ? 'Actif' : 'Inactif'}',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final candidate in widget.state.robots)
                                ChoiceChip(
                                  key: ValueKey<String>(
                                    'settings-robot-chip-${candidate.id}',
                                  ),
                                  label: Text('${candidate.id} • ${candidate.name}'),
                                  selected: candidate.id == robot.id,
                                  onSelected: (_) =>
                                      _onSelectRobot(candidate.id),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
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
                            'Identité du robot (simulation)',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: const ValueKey<String>('robot-name-field'),
                            controller: _nameController,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              labelText: 'Nom du robot',
                              hintText: 'Ex. LIMO Mini',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return 'Le nom du robot ne peut pas être vide.';
                              }
                              if (trimmed.length < 3) {
                                return 'Le nom doit contenir au moins 3 caractères.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SpeedControlCard(
                    speed: _draftSpeed,
                    safeMode: _draftSafeMode,
                    onSpeedChanged: (requestedSpeed) {
                      setState(() {
                        _draftSpeed = RoboPilotState.normalizeSpeed(
                          requestedSpeed,
                          safeMode: _draftSafeMode,
                        );
                      });
                    },
                    onSafeModeChanged: (enabled) {
                      setState(() {
                        _draftSafeMode = enabled;
                        _draftSpeed = RoboPilotState.normalizeSpeed(
                          _draftSpeed,
                          safeMode: enabled,
                        );
                      });
                    },
                  ),
                  if (_feedbackMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      key: const ValueKey<String>('settings-feedback-banner'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(
                          alpha: 0.4,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _feedbackMessage!,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey<String>('reset-settings-button'),
                          onPressed: _onResetPressed,
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('Réinitialiser les réglages'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey<String>('save-settings-button'),
                          onPressed: _onSavePressed,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Enregistrer'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Card(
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
                              Expanded(
                                child: SwitchListTile(
                                  key: const ValueKey<String>(
                                    'real-mode-switch',
                                  ),
                                  title: const Text('Mode Réel (ROS 2)'),
                                  subtitle: const Text(
                                    'Envoie les commandes sur le pont WebSocket ROS 2 '
                                    'au lieu de la simulation locale.',
                                  ),
                                  value: widget.state.isRealMode,
                                  onChanged: (enabled) {
                                    widget.state.setRealMode(enabled);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextFormField(
                                  key: const ValueKey<String>(
                                    'ros-host-field',
                                  ),
                                  controller: _rosHostController,
                                  textInputAction: TextInputAction.next,
                                  keyboardType: TextInputType.text,
                                  decoration: const InputDecoration(
                                    labelText: 'IP du robot (hôte)',
                                    hintText: 'Ex. 192.168.1.42',
                                    border: OutlineInputBorder(),
                                    prefixIcon: Icon(Icons.router),
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return 'L\'adresse IP est requise.';
                                    }
                                    return null;
                                  },
                                  onChanged: (_) {},
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 1,
                                child: TextFormField(
                                  key: const ValueKey<String>(
                                    'ros-port-field',
                                  ),
                                  controller: _rosPortController,
                                  textInputAction: TextInputAction.done,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Port',
                                    hintText: '9090',
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (value) {
                                    final trimmed = value?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return 'Le port est requis.';
                                    }
                                    final port = int.tryParse(trimmed);
                                    if (port == null || port < 1 || port > 65535) {
                                      return 'Port invalide (1–65535).';
                                    }
                                    return null;
                                  },
                                  onChanged: (_) {},
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: OutlinedButton.icon(
                              key: const ValueKey<String>(
                                'apply-ros-config-button',
                              ),
                              onPressed: () {
                                final isValid = _formKey.currentState?.validate()
                                    ?? false;
                                if (!isValid) return;
                                widget.state.setRosConfig(
                                  _rosHostController.text.trim(),
                                  int.parse(_rosPortController.text.trim()),
                                );
                                setState(() {
                                  _feedbackMessage =
                                      'Configuration ROS 2 appliquée '
                                      '(${_rosHostController.text}:'
                                      '${_rosPortController.text}).';
                                });
                              },
                              icon: const Icon(Icons.cloud_queue),
                              label: const Text('Appliquer'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: StatusBadge(
                              label: widget.state.isRealMode
                                  ? 'Mode Réel activé — commandes via ROS 2'
                                  : 'Mode Simulation — commandes locales uniquement',
                              icon: widget.state.isRealMode
                                  ? Icons.cloud_queue
                                  : Icons.science_outlined,
                              color: widget.state.isRealMode
                                  ? Colors.orange.shade700
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (widget.state.rosConnected) ...[
                            const SizedBox(height: 8),
                            Center(
                              child: StatusBadge(
                                label: 'Pont ROS 2 connecté',
                                icon: Icons.wifi,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ] else if (widget.state.isRealMode) ...[
                            const SizedBox(height: 8),
                            Center(
                              child: StatusBadge(
                                label: 'Pont ROS 2 non connecté',
                                icon: Icons.wifi_off,
                                color: Colors.red.shade700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: StatusBadge(
                      label: 'Réglages appliqués uniquement en simulation locale',
                      icon: Icons.science_outlined,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
