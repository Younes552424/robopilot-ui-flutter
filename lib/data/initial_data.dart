import '../models/robot.dart';
import '../models/robot_command.dart';

/// Libellé de la commande d'arrêt local.
const String stopDirection = 'STOP';

/// Liste des directions de déplacement autorisées dans la simulation locale.
const List<String> directionalCommands = <String>[
  'Avancer',
  'Reculer',
  'Gauche',
  'Droite',
];

/// Ensemble complet des directions/actions autorisées dans RoboPilot UI.
const List<String> allowedDirections = <String>[
  'Avancer',
  'Reculer',
  'Gauche',
  'Droite',
  stopDirection,
];

/// Robots fictifs fournis au démarrage de la simulation locale.
const List<Robot> initialRobots = <Robot>[
  Robot(
    id: 'R01',
    name: 'LIMO Mini',
    battery: 85,
    isConnected: true,
    speed: 30,
    safeMode: true,
  ),
  Robot(
    id: 'R02',
    name: 'Rover Test',
    battery: 55,
    isConnected: false,
    speed: 20,
    safeMode: false,
  ),
];

/// Liste initiale vide de commandes simulées.
const List<RobotCommand> initialCommands = <RobotCommand>[];
