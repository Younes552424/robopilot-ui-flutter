
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/initial_data.dart';
import '../models/robot.dart';
import '../models/robot_command.dart';
import '../services/ros_bridge_service.dart';
import '../services/voice_command_parser.dart';

class RoboPilotState extends ChangeNotifier {
  static const int minSpeed = 0;
  static const int maxSpeed = 100;
  static const int safeModeMaxSpeed = 40;
  static const int maxCommandsHistory = 10;
  static const int lowBatteryThreshold = 20;

  final List<Robot> _robots;
  final List<RobotCommand> _commands;
  final VoiceCommandParser voiceParser;
  final RosBridgeService _rosBridge;

  String _selectedRobotId;
  bool _isStopped;
  int _speed;
  bool _safeMode;
  RobotCommand? _lastCommand;
  String? _statusMessage;

  static const String _kRosHostKey = 'robopilot_ros_host';
  static const String _kRosPortKey = 'robopilot_ros_port';

  // État du mode Réel (ROS 2)
  bool _isRealMode = false;
  String _rosHost = '127.0.0.1';
  int _rosPort = 9090;
  bool _rosConnected = false;

  // Timer de republication vocale (~1 s puis arrêt).
  Timer? _voiceRepublishTimer;

  RoboPilotState({
    List<Robot>? robots,
    List<RobotCommand>? commands,
    String? selectedRobotId,
    this._isStopped = false,
    this.voiceParser = const VoiceCommandParser(),
    RosBridgeService? rosBridge,
  })  : _rosBridge = rosBridge ?? RosBridgeService(),
        _robots = List<Robot>.from(robots ?? initialRobots),
        _commands = List<RobotCommand>.from(commands ?? initialCommands),
        assert(
          (robots ?? initialRobots).isNotEmpty,
          'Au moins un robot simulé est requis.',
        ),
        _selectedRobotId =
            selectedRobotId ?? (robots ?? initialRobots).first.id,
        _speed = 0,
        _safeMode = false {
    final activeRobot = selectedRobot;
    _safeMode = activeRobot.safeMode;
    _speed = normalizeSpeed(activeRobot.speed, safeMode: _safeMode);

    if (_speed != activeRobot.speed) {
      _updateRobot(activeRobot.copyWith(speed: _speed));
    }

    if (_commands.length > maxCommandsHistory) {
      _commands.removeRange(maxCommandsHistory, _commands.length);
    }

    _lastCommand = _commands.isNotEmpty ? _commands.first : null;

    // Écouter l'état de connexion ROS
    _rosBridge.connectionStream.listen((connected) {
      _rosConnected = connected;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _voiceRepublishTimer?.cancel();
    _rosBridge.dispose();
    super.dispose();
  }

  List<Robot> get robots => List<Robot>.unmodifiable(_robots);

  String get selectedRobotId => _selectedRobotId;

  Robot get selectedRobot {
    final index =
        _robots.indexWhere((robot) => robot.id == _selectedRobotId);

    if (index == -1) {
      throw StateError('Robot sélectionné introuvable : $_selectedRobotId');
    }

    return _robots[index];
  }

  bool get isStopped => _isStopped;
  int get speed => _speed;
  bool get safeMode => _safeMode;
  RobotCommand? get lastCommand => _lastCommand;

  List<RobotCommand> get commands =>
      List<RobotCommand>.unmodifiable(_commands);

  String? get statusMessage => _statusMessage;

  // Getters mode Réel
  bool get isRealMode => _isRealMode;
  String get rosHost => _rosHost;
  int get rosPort => _rosPort;
  bool get rosConnected => _rosConnected;
  RosBridgeService get rosBridge => _rosBridge;

  bool get isSelectedRobotLowBattery =>
      selectedRobot.battery <= lowBatteryThreshold;

  bool get canRecordDirectionalCommand =>
      !_isStopped && selectedRobot.isConnected;

  static int normalizeSpeed(
    int requestedSpeed, {
    required bool safeMode,
  }) {
    final bounded = requestedSpeed.clamp(minSpeed, maxSpeed);

    if (safeMode && bounded > safeModeMaxSpeed) {
      return safeModeMaxSpeed;
    }

    return bounded;
  }

  // ==================================================
  // GESTION DU MODE REEL (ROS 2)
  // ==================================================

  void setRealMode(bool enabled) {
    if (_isRealMode == enabled) return;
    _isRealMode = enabled;

    if (enabled) {
      _rosBridge.connect(_rosHost, _rosPort);
    } else {
      _rosBridge.disconnect();
    }

    _statusMessage = enabled
        ? 'Mode Réel activé (Pont ROS 2).'
        : 'Mode Simulation activé.';
    notifyListeners();
  }

  static String normalizeRosHost(String rawHost) {
    var host = rawHost.trim();
    host = host.replaceFirst(RegExp(r'^wss?://', caseSensitive: false), '');
    final slashIndex = host.indexOf('/');
    if (slashIndex != -1) {
      host = host.substring(0, slashIndex);
    }
    final colonIndex = host.indexOf(':');
    if (colonIndex != -1) {
      host = host.substring(0, colonIndex);
    }
    return host.trim();
  }

  Future<void> loadRosConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedHost = prefs.getString(_kRosHostKey);
      final savedPort = prefs.getInt(_kRosPortKey);
      if (savedHost != null && savedHost.trim().isNotEmpty) {
        _rosHost = normalizeRosHost(savedHost);
      }
      if (savedPort != null && savedPort >= 1 && savedPort <= 65535) {
        _rosPort = savedPort;
      }
      notifyListeners();
    } catch (_) {
      // Ignore si SharedPreferences n'est pas disponible (ex. tests unitaires).
    }
  }

  Future<void> _saveRosConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kRosHostKey, _rosHost);
      await prefs.setInt(_kRosPortKey, _rosPort);
    } catch (_) {
      // Ignore si SharedPreferences n'est pas disponible (ex. tests unitaires).
    }
  }

  void setRosConfig(String host, int port) {
    final cleanHost = normalizeRosHost(host);
    if (cleanHost.isEmpty || port < 1 || port > 65535) {
      return;
    }
    _rosHost = cleanHost;
    _rosPort = port;
    _saveRosConfig();
    if (_isRealMode) {
      _rosBridge.connect(_rosHost, _rosPort);
    }
    _statusMessage = 'Adresse ROS 2 enregistrée : ws://$_rosHost:$_rosPort';
    notifyListeners();
  }

  /// Publie une commande de direction sur le réseau en mode Réel.
  /// [speed] override optionnel de la vitesse (par défaut la vitesse courante).
  /// Respecte les exemptions (STOP, Reprendre).
  void publishCommand(String direction, {int? speed}) {
    if (!_isRealMode) return;

    final isExempt = direction == stopDirection || direction == 'Reprendre';

    // Seuls STOP et Reprendre passent si arrêté ou déconnecté
    if (!isExempt && (!_rosConnected || _isStopped)) {
      return;
    }

    final effectiveSpeed = speed ?? normalizeSpeed(_speed, safeMode: _safeMode);

    _rosBridge.publish('/robopilot/command', {
      'direction': direction,
      'speed': effectiveSpeed,
      'safe_mode': _safeMode,
    });

    // Si on envoie STOP, on annule aussi le but en cours
    if (direction == stopDirection) {
      cancelGoal();
    }
  }

  void cancelGoal() {
    if (!_isRealMode) return;
    _rosBridge.publish('/robopilot/goal', {'cancel': true});
  }

  // ==================================================
  // GESTION DES ROBOTS
  // ==================================================

  /// Génère automatiquement un identifiant disponible : R01, R02...
  String _generateRobotId() {
    int number = 1;

    while (true) {
      final id = 'R${number.toString().padLeft(2, '0')}';

      if (!_robots.any((robot) => robot.id == id)) {
        return id;
      }

      number++;
    }
  }

  /// Ajoute un nouveau robot à la simulation.
  void addRobot(String name) {
    final trimmed = name.trim();

    if (trimmed.length < 3) {
      throw ArgumentError('Le nom doit contenir au moins 3 caractères.');
    }

    final robot = Robot(
      id: _generateRobotId(),
      name: trimmed,
      battery: 100,
      isConnected: false,
      speed: 0,
      safeMode: false,
    );

    _robots.add(robot);

    _statusMessage = 'Robot $trimmed ajouté à la simulation.';
    notifyListeners();
  }

  /// Supprime un robot. Il faut conserver au moins un robot.
  bool removeRobot(String robotId) {
    if (_robots.length <= 1) {
      _statusMessage = 'Impossible de supprimer le dernier robot.';
      notifyListeners();
      return false;
    }

    final index = _robots.indexWhere((robot) => robot.id == robotId);

    if (index == -1) {
      throw ArgumentError.value(robotId, 'robotId', 'Robot inconnu.');
    }

    _robots.removeAt(index);

    if (_selectedRobotId == robotId) {
      final newRobot = _robots.first;
      _selectedRobotId = newRobot.id;
      _speed = normalizeSpeed(
        newRobot.speed,
        safeMode: newRobot.safeMode,
      );
      _safeMode = newRobot.safeMode;
      _isStopped = false;
    }

    _statusMessage = 'Robot $robotId supprimé de la simulation.';
    notifyListeners();

    return true;
  }

  // ==================================================
  // SELECTION ET PILOTAGE
  // ==================================================

  void selectRobot(String robotId) {
    final index = _robots.indexWhere((robot) => robot.id == robotId);

    if (index == -1) {
      throw ArgumentError.value(robotId, 'robotId', 'Robot simulé inconnu');
    }

    final isSwitchingRobot = _selectedRobotId != robotId;

    _selectedRobotId = robotId;

    final robot = _robots[index];

    _safeMode = robot.safeMode;
    _speed = normalizeSpeed(robot.speed, safeMode: _safeMode);

    if (isSwitchingRobot) {
      _isStopped = false;
    }

    if (_speed != robot.speed) {
      _robots[index] = robot.copyWith(speed: _speed);
    }

    _statusMessage =
        'Robot sélectionné : ${robot.name} (${robot.id}).';

    notifyListeners();
  }

  void setSpeed(int requestedSpeed) {
    final effectiveSpeed =
        normalizeSpeed(requestedSpeed, safeMode: _safeMode);

    _speed = effectiveSpeed;

    _updateRobot(selectedRobot.copyWith(speed: effectiveSpeed));

    _statusMessage = _safeMode && requestedSpeed > safeModeMaxSpeed
        ? 'Vitesse plafonnée à $safeModeMaxSpeed %.'
        : 'Vitesse simulée réglée à $_speed %.';

    notifyListeners();
  }

  void setSafeMode(bool enabled) {
    _safeMode = enabled;
    _speed = normalizeSpeed(_speed, safeMode: enabled);

    _updateRobot(
      selectedRobot.copyWith(
        safeMode: enabled,
        speed: _speed,
      ),
    );

    _statusMessage = enabled
        ? 'Mode prudent activé.'
        : 'Mode prudent désactivé.';

    notifyListeners();
  }

  void toggleSafeMode() => setSafeMode(!_safeMode);

  void setStopped(bool stopped) {
    _isStopped = stopped;

    _statusMessage = stopped
        ? 'Arrêt local activé.'
        : 'Arrêt local levé.';

    notifyListeners();
  }

  void resume() {
    setStopped(false);
    if (_isRealMode) {
      publishCommand('Reprendre');
    }
  }

  /// Analyse une phrase vocale en local via [VoiceCommandParser] et exécute
  /// les actions correspondantes en passant exclusivement par les méthodes
  /// métier de [RoboPilotState].
  ///
  /// En mode Réel, une commande directionnelle vocale est republiée sur le
  /// réseau toutes les 150 ms pendant ~1 s, puis un arrêt (zéro vitesse) est
  /// envoyé. L'enregistrement local ([recordCommand]) n'a lieu qu'une seule fois.
  ParsedVoiceCommand executeVoiceCommand(
    String transcript, {
    DateTime? now,
  }) {
    final parsed = voiceParser.parse(transcript);
    if (!parsed.isRecognized) {
      final cleaned = transcript.trim();
      _statusMessage = cleaned.isEmpty
          ? 'Commande vocale vide : aucune action simulée effectuée.'
          : 'Commande vocale non reconnue dans la simulation locale : "$cleaned".';
      notifyListeners();
      return parsed;
    }

    if (parsed.safeMode != null) {
      setSafeMode(parsed.safeMode!);
    }
    if (parsed.speed != null) {
      setSpeed(parsed.speed!);
    }
    if (parsed.resume) {
      resume();
    }
    if (parsed.direction != null) {
      final direction = parsed.direction!;
      recordCommand(direction, now: now);
      if (_isRealMode) {
        _startVoiceRepublish(direction);
      }
    }

    return parsed;
  }

  /// Republie la commande directionnelle vocale sur le réseau toutes les 150 ms
  /// pendant ~1 s, puis s'arrête. Aucun message STOP n'est envoyé à la fin de la
  /// commande vocale : seul l'utilisateur (bouton STOP / Reprendre) ou le cycle de
  /// vie de l'application peut envoyer un STOP.
  void _startVoiceRepublish(String direction) {
    _voiceRepublishTimer?.cancel();

    void republish() {
      publishCommand(direction);
    }

    // Première publication immédiate.
    republish();

    // Republication toutes les 150 ms pendant ~1 s, puis arrêt de la
    // republication. On n'envoie pas de STOP : le node robot maintient le STOP
    // jusqu'à Reprendre, et l'annulation du but est réservée au STOP utilisateur
    // et au cycle de vie.
    const republishInterval = Duration(milliseconds: 150);
    const republishDuration = Duration(seconds: 1);
    int elapsed = 0;

    _voiceRepublishTimer = Timer.periodic(republishInterval, (_) {
      elapsed += republishInterval.inMilliseconds;
      if (elapsed >= republishDuration.inMilliseconds) {
        _voiceRepublishTimer?.cancel();
        _voiceRepublishTimer = null;
        // Fin de la commande vocale : on arrête simplement de republier.
      } else {
        republish();
      }
    });
  }

  /// Enregistre une commande locale si [direction] est autorisée et les règles sont remplies.
  ///
  /// Retourne `true` si une commande a été ajoutée à l'historique, `false` si
  /// l'action a été bloquée par l'état courant (`isStopped` ou robot déconnecté).
  /// Lève une [ArgumentError] si [direction] ne fait pas partie de [allowedDirections].
  bool recordCommand(String direction, {DateTime? now}) {
    if (!allowedDirections.contains(direction)) {
      throw ArgumentError.value(
        direction,
        'direction',
        'Direction non autorisée : $allowedDirections',
      );
    }

    final timestamp = now ?? DateTime.now();

    if (direction == stopDirection) {
      _isStopped = true;

      if (!selectedRobot.isConnected) {
        _statusMessage = 'Arrêt local activé. Robot déconnecté.';
        notifyListeners();
        return false;
      }

      final stopEvent = RobotCommand(
        robotId: _selectedRobotId,
        direction: stopDirection,
        speed: 0,
        timestamp: timestamp,
      );

      _pushCommand(stopEvent);
      _statusMessage = 'Arrêt local activé et enregistré.';

      notifyListeners();
      return true;
    }

    if (_isStopped) {
      _statusMessage = 'Commande bloquée : arrêt actif.';
      notifyListeners();
      return false;
    }

    if (!selectedRobot.isConnected) {
      _statusMessage = 'Commande bloquée : robot déconnecté.';
      notifyListeners();
      return false;
    }

    final effectiveSpeed = normalizeSpeed(
      _speed,
      safeMode: _safeMode,
    );

    final command = RobotCommand(
      robotId: _selectedRobotId,
      direction: direction,
      speed: effectiveSpeed,
      timestamp: timestamp,
    );

    _pushCommand(command);

    final currentRobot = selectedRobot;
    final nextBattery = (currentRobot.battery - 1).clamp(0, 100);

    _updateRobot(currentRobot.copyWith(battery: nextBattery));

    if (nextBattery <= lowBatteryThreshold) {
      _statusMessage =
          'Batterie faible ($nextBattery %) : recharge simulée recommandée.';
    } else {
      _statusMessage = 'Commande simulée enregistrée.';
    }

    notifyListeners();
    return true;
  }

  // ==================================================
  // PARAMETRES DES ROBOTS
  // ==================================================

  void renameRobot(String robotId, String newName) {
    final trimmed = newName.trim();

    if (trimmed.length < 3) {
      throw ArgumentError('Le nom doit contenir au moins 3 caractères.');
    }

    final robot = _findRobot(robotId);

    _updateRobot(robot.copyWith(name: trimmed));

    _statusMessage = 'Robot $robotId renommé en "$trimmed".';

    notifyListeners();
  }

  void applySelectedRobotSettings({
    required String name,
    required int speed,
    required bool safeMode,
  }) {
    final trimmed = name.trim();

    if (trimmed.length < 3) {
      throw ArgumentError('Le nom doit contenir au moins 3 caractères.');
    }

    final effectiveSpeed =
        normalizeSpeed(speed, safeMode: safeMode);

    _safeMode = safeMode;
    _speed = effectiveSpeed;

    _updateRobot(
      selectedRobot.copyWith(
        name: trimmed,
        speed: effectiveSpeed,
        safeMode: safeMode,
      ),
    );

    _statusMessage = 'Paramètres enregistrés pour $trimmed.';

    notifyListeners();
  }

  void resetSelectedRobotSettings() {
    final current = selectedRobot;

    final initialIndex =
        initialRobots.indexWhere((r) => r.id == current.id);

    if (initialIndex == -1) return;

    final baseline = initialRobots[initialIndex];

    final effectiveSpeed = normalizeSpeed(
      baseline.speed,
      safeMode: baseline.safeMode,
    );

    _safeMode = baseline.safeMode;
    _speed = effectiveSpeed;

    _updateRobot(
      current.copyWith(
        name: baseline.name,
        speed: effectiveSpeed,
        safeMode: baseline.safeMode,
      ),
    );

    _statusMessage = 'Réglages initiaux rétablis.';

    notifyListeners();
  }

  String? robotNameById(String robotId) {
    final index = _robots.indexWhere((robot) => robot.id == robotId);

    if (index == -1) return null;

    return _robots[index].name;
  }

  void setRobotConnection(String robotId, bool isConnected) {
    final robot = _findRobot(robotId);

    _updateRobot(robot.copyWith(isConnected: isConnected));

    _statusMessage = isConnected
        ? 'Robot $robotId connecté dans la simulation.'
        : 'Robot $robotId déconnecté dans la simulation.';

    notifyListeners();
  }

  void setRobotBattery(String robotId, int battery) {
    final robot = _findRobot(robotId);

    final boundedBattery = battery.clamp(0, 100);

    _updateRobot(robot.copyWith(battery: boundedBattery));

    notifyListeners();
  }

  // ==================================================
  // HISTORIQUE
  // ==================================================

  void clearCommands() {
    _commands.clear();
    _lastCommand = null;

    _statusMessage = 'Historique local vidé.';

    notifyListeners();
  }

  void _pushCommand(RobotCommand command) {
    _lastCommand = command;
    _commands.insert(0, command);

    if (_commands.length > maxCommandsHistory) {
      _commands.removeRange(maxCommandsHistory, _commands.length);
    }
  }

  // ==================================================
  // METHODES INTERNES
  // ==================================================

  Robot _findRobot(String robotId) {
    final index = _robots.indexWhere((robot) => robot.id == robotId);

    if (index == -1) {
      throw ArgumentError.value(robotId, 'robotId', 'Robot inconnu.');
    }

    return _robots[index];
  }

  void _updateRobot(Robot updated) {
    final index = _robots.indexWhere((robot) => robot.id == updated.id);

    if (index == -1) {
      throw ArgumentError.value(updated.id, 'id', 'Robot inconnu.');
    }

    _robots[index] = updated;
  }
}
