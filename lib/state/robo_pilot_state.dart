import 'package:flutter/foundation.dart';

import '../data/initial_data.dart';
import '../models/robot.dart';
import '../models/robot_command.dart';
import '../services/voice_command_parser.dart';

/// Gestionnaire d'état local (100 % simulé) pour l'application RoboPilot UI.
///
/// Aucun message n'est transmis à un robot réel : toutes les actions mettent
/// uniquement à jour cet état local et le journal des commandes simulées.
class RoboPilotState extends ChangeNotifier {
  /// Borne minimale autorisée pour la vitesse (%).
  static const int minSpeed = 0;

  /// Borne maximale autorisée pour la vitesse (%).
  static const int maxSpeed = 100;

  /// Plafond appliqué à la vitesse lorsque le mode prudent est actif (%).
  static const int safeModeMaxSpeed = 40;

  /// Nombre maximal de commandes conservées dans l'historique récent.
  static const int maxCommandsHistory = 10;

  /// Seuil (%) en dessous ou égal auquel une alerte batterie faible est affichée.
  static const int lowBatteryThreshold = 20;

  final List<Robot> _robots;
  final List<RobotCommand> _commands;
  final VoiceCommandParser voiceParser;

  String _selectedRobotId;
  bool _isStopped;
  int _speed;
  bool _safeMode;
  RobotCommand? _lastCommand;
  String? _statusMessage;

  /// Initialise l'état local avec les robots et commandes de départ.
  RoboPilotState({
    List<Robot>? robots,
    List<RobotCommand>? commands,
    String? selectedRobotId,
    this._isStopped = false,
    this.voiceParser = const VoiceCommandParser(),
  })  : _robots = List<Robot>.from(robots ?? initialRobots),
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

    // Synchronise le robot sélectionné si sa vitesse initiale dépasse le plafond.
    if (_speed != activeRobot.speed) {
      _updateRobot(activeRobot.copyWith(speed: _speed));
    }

    // Tronque l'historique éventuel fourni au constructeur.
    if (_commands.length > maxCommandsHistory) {
      _commands.removeRange(maxCommandsHistory, _commands.length);
    }
    _lastCommand = _commands.isNotEmpty ? _commands.first : null;
  }

  /// Liste non modifiable des robots disponibles dans la simulation.
  List<Robot> get robots => List<Robot>.unmodifiable(_robots);

  /// Identifiant du robot actuellement sélectionné.
  String get selectedRobotId => _selectedRobotId;

  /// Instance du robot actuellement sélectionné.
  Robot get selectedRobot {
    final index = _robots.indexWhere((robot) => robot.id == _selectedRobotId);
    if (index == -1) {
      throw StateError('Robot sélectionné introuvable : $_selectedRobotId');
    }
    return _robots[index];
  }

  /// Indique si l'arrêt local (`STOP`) bloque les commandes directionnelles.
  bool get isStopped => _isStopped;

  /// Vitesse courante effective (`0..100`, plafonnée à `40` si `safeMode`).
  int get speed => _speed;

  /// Indique si le mode prudent est actif.
  bool get safeMode => _safeMode;

  /// Dernière commande valide enregistrée localement, ou `null` si aucune.
  RobotCommand? get lastCommand => _lastCommand;

  /// Historique des commandes simulées les plus récentes (max 10, plus récente en tête).
  List<RobotCommand> get commands => List<RobotCommand>.unmodifiable(_commands);

  /// Dernier message d'information sur la simulation locale.
  String? get statusMessage => _statusMessage;

  /// Indique si le robot sélectionné est en alerte batterie faible (`<= 20 %`).
  bool get isSelectedRobotLowBattery =>
      selectedRobot.battery <= lowBatteryThreshold;

  /// Indique si une commande directionnelle peut être enregistrée maintenant.
  bool get canRecordDirectionalCommand =>
      !_isStopped && selectedRobot.isConnected;

  /// Borne [requestedSpeed] sur `[0, 100]` et la plafonne à `40` si [safeMode] est actif.
  static int normalizeSpeed(int requestedSpeed, {required bool safeMode}) {
    final bounded = requestedSpeed.clamp(minSpeed, maxSpeed);
    if (safeMode && bounded > safeModeMaxSpeed) {
      return safeModeMaxSpeed;
    }
    return bounded;
  }

  /// Sélectionne un robot par son identifiant [robotId] et synchronise l'état courant.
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

    _statusMessage = 'Robot sélectionné dans la simulation : ${robot.name} (${robot.id}).';
    notifyListeners();
  }

  /// Met à jour la vitesse demandée en respectant les bornes `[0, 100]` et `safeMode`.
  void setSpeed(int requestedSpeed) {
    final effectiveSpeed = normalizeSpeed(requestedSpeed, safeMode: _safeMode);
    _speed = effectiveSpeed;
    _updateRobot(selectedRobot.copyWith(speed: effectiveSpeed));
    _statusMessage = _safeMode && requestedSpeed > safeModeMaxSpeed
        ? 'Vitesse plafonnée à $safeModeMaxSpeed % (mode prudent actif).'
        : 'Vitesse simulée réglée à $_speed %.';
    notifyListeners();
  }

  /// Active ou désactive le mode prudent et réapplique le plafond de vitesse si besoin.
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
        ? 'Mode prudent activé (plafond à $safeModeMaxSpeed %).'
        : 'Mode prudent désactivé (plage complète 0..100 %).';
    notifyListeners();
  }

  /// Inverse l'état du mode prudent.
  void toggleSafeMode() => setSafeMode(!_safeMode);

  /// Active ou relâche l'état d'arrêt local.
  void setStopped(bool stopped) {
    _isStopped = stopped;
    _statusMessage = stopped
        ? 'Arrêt local activé : commandes directionnelles bloquées.'
        : 'Arrêt local levé : commandes directionnelles autorisées si connecté.';
    notifyListeners();
  }

  /// Lève l'état d'arrêt local pour autoriser de nouvelles commandes directionnelles.
  void resume() => setStopped(false);

  /// Analyse une phrase vocale en local via [VoiceCommandParser] et exécute
  /// les actions correspondantes en passant exclusivement par les méthodes
  /// métier de [RoboPilotState].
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
      recordCommand(parsed.direction!, now: now);
    }

    return parsed;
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
        'Direction non autorisée. Valeurs attendues : $allowedDirections',
      );
    }

    final timestamp = now ?? DateTime.now();

    if (direction == stopDirection) {
      _isStopped = true;
      if (!selectedRobot.isConnected) {
        _statusMessage =
            'Arrêt local activé ; aucune commande enregistrée (${selectedRobot.id} déconnecté).';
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
      _statusMessage =
          'Arrêt local activé et journalisé : ${stopEvent.formatDetails()}';
      notifyListeners();
      return true;
    }

    // Blocage des commandes directionnelles si arrêté ou déconnecté.
    if (_isStopped) {
      _statusMessage =
          'Commande "$direction" bloquée localement : arrêt actif.';
      notifyListeners();
      return false;
    }

    if (!selectedRobot.isConnected) {
      _statusMessage =
          'Commande "$direction" bloquée localement : ${selectedRobot.id} déconnecté.';
      notifyListeners();
      return false;
    }

    final effectiveSpeed = normalizeSpeed(_speed, safeMode: _safeMode);
    final command = RobotCommand(
      robotId: _selectedRobotId,
      direction: direction,
      speed: effectiveSpeed,
      timestamp: timestamp,
    );

    _pushCommand(command);

    // Simulation progressive : chaque commande directionnelle valide consomme 1 % de batterie.
    final currentRobot = selectedRobot;
    final nextBattery = (currentRobot.battery - 1).clamp(0, 100);
    _updateRobot(currentRobot.copyWith(battery: nextBattery));

    _statusMessage =
        'Commande simulée enregistrée localement : ${command.formatDetails()}';
    notifyListeners();
    return true;
  }

  /// Renomme un robot simulé (ex. via `copyWith`), en exigeant au moins 3 caractères.
  void renameRobot(String robotId, String newName) {
    final trimmed = newName.trim();
    if (trimmed.length < 3) {
      throw ArgumentError.value(
        newName,
        'newName',
        'Le nom du robot doit contenir au moins 3 caractères.',
      );
    }
    final robot = _findRobot(robotId);
    _updateRobot(robot.copyWith(name: trimmed));
    _statusMessage = 'Robot $robotId renommé en "$trimmed" dans la simulation.';
    notifyListeners();
  }

  /// Applique en une fois les paramètres du robot sélectionné (nom, vitesse, mode prudent).
  void applySelectedRobotSettings({
    required String name,
    required int speed,
    required bool safeMode,
  }) {
    final trimmed = name.trim();
    if (trimmed.length < 3) {
      throw ArgumentError.value(
        name,
        'name',
        'Le nom du robot doit contenir au moins 3 caractères.',
      );
    }

    final effectiveSpeed = normalizeSpeed(speed, safeMode: safeMode);
    _safeMode = safeMode;
    _speed = effectiveSpeed;

    _updateRobot(
      selectedRobot.copyWith(
        name: trimmed,
        speed: effectiveSpeed,
        safeMode: safeMode,
      ),
    );
    _statusMessage =
        'Paramètres locaux enregistrés pour $trimmed (${selectedRobot.id}).';
    notifyListeners();
  }

  /// Rétablit les réglages initiaux issus de `initialRobots` pour le robot sélectionné.
  void resetSelectedRobotSettings() {
    final current = selectedRobot;
    final initialIndex = initialRobots.indexWhere((r) => r.id == current.id);
    if (initialIndex == -1) {
      return;
    }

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
    _statusMessage =
        'Réglages initiaux rétablis localement pour ${baseline.name} (${baseline.id}).';
    notifyListeners();
  }

  /// Retourne le nom actuel d'un robot par son identifiant, ou `null` s'il est inconnu.
  String? robotNameById(String robotId) {
    final index = _robots.indexWhere((robot) => robot.id == robotId);
    if (index == -1) return null;
    return _robots[index].name;
  }

  /// Modifie l'état de connexion simulé d'un robot.
  void setRobotConnection(String robotId, bool isConnected) {
    final robot = _findRobot(robotId);
    _updateRobot(robot.copyWith(isConnected: isConnected));
    _statusMessage = isConnected
        ? 'Robot $robotId marqué comme connecté dans la simulation.'
        : 'Robot $robotId marqué comme déconnecté dans la simulation.';
    notifyListeners();
  }

  /// Met à jour la batterie simulée d'un robot (bornée sur `[0, 100]`).
  void setRobotBattery(String robotId, int battery) {
    final robot = _findRobot(robotId);
    final boundedBattery = battery.clamp(0, 100);
    _updateRobot(robot.copyWith(battery: boundedBattery));
    notifyListeners();
  }

  /// Efface l'historique local des commandes simulées.
  void clearCommands() {
    _commands.clear();
    _lastCommand = null;
    _statusMessage = 'Historique local des commandes vidé.';
    notifyListeners();
  }

  void _pushCommand(RobotCommand command) {
    _lastCommand = command;
    _commands.insert(0, command);
    if (_commands.length > maxCommandsHistory) {
      _commands.removeRange(maxCommandsHistory, _commands.length);
    }
  }

  Robot _findRobot(String robotId) {
    final index = _robots.indexWhere((robot) => robot.id == robotId);
    if (index == -1) {
      throw ArgumentError.value(robotId, 'robotId', 'Robot simulé inconnu');
    }
    return _robots[index];
  }

  void _updateRobot(Robot updated) {
    final index = _robots.indexWhere((robot) => robot.id == updated.id);
    if (index == -1) {
      throw ArgumentError.value(updated.id, 'id', 'Robot simulé inconnu');
    }
    _robots[index] = updated;
  }
}
