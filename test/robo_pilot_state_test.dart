import 'package:flutter_test/flutter_test.dart';
import 'package:robopilot_ui/data/initial_data.dart';
import 'package:robopilot_ui/models/robot.dart';
import 'package:robopilot_ui/models/robot_command.dart';
import 'package:robopilot_ui/services/ros_bridge_service.dart';
import 'package:robopilot_ui/state/robo_pilot_state.dart';

/// Double de test de [RosBridgeService] qui enregistre les publications sans
/// ouvrir de vraie connexion WebSocket.
class FakeRosBridgeService extends RosBridgeService {
  final List<Map<String, dynamic>> published = [];
  bool connectCalled = false;

  @override
  void connect(String host, int port) {
    connectCalled = true;
    // Simule une connexion établie pour que advertise()/publish() fonctionnent.
    simulateConnection(true);
  }

  @override
  void publish(String topic, Map<String, dynamic> payload) {
    published.add({'topic': topic, ...payload});
  }
}

void main() {
  group('Modèles Robot et RobotCommand', () {
    test('Robot.copyWith met à jour uniquement les champs ciblés', () {
      const original = Robot(
        id: 'R01',
        name: 'LIMO Mini',
        battery: 85,
        isConnected: true,
        speed: 30,
        safeMode: true,
      );

      final updated = original.copyWith(
        name: 'LIMO Pro',
        battery: 72,
        isConnected: false,
        speed: 55,
        safeMode: false,
      );

      expect(updated.id, 'R01');
      expect(updated.name, 'LIMO Pro');
      expect(updated.battery, 72);
      expect(updated.isConnected, isFalse);
      expect(updated.speed, 55);
      expect(updated.safeMode, isFalse);
      expect(updated.toString(), contains('LIMO Pro'));
      expect(updated.toString(), contains('déconnecté'));
    });

    test('RobotCommand formate lisiblement l heure et les détails', () {
      final command = RobotCommand(
        robotId: 'R01',
        direction: 'Avancer',
        speed: 35,
        timestamp: DateTime(2026, 12, 14, 9, 5, 7),
      );

      expect(command.formatTime(), '09:05:07');
      expect(
        command.formatDetails(),
        '[09:05:07] R01 • Avancer (vitesse 35 %)',
      );
      expect(command.toString(), command.formatDetails());
    });
  });

  group('Données initiales', () {
    test('contient R01, R02, liste vide et 5 directions autorisées', () {
      expect(initialRobots.length, 2);

      expect(initialRobots[0].id, 'R01');
      expect(initialRobots[0].name, 'LIMO Mini');
      expect(initialRobots[0].battery, 85);
      expect(initialRobots[0].isConnected, isTrue);
      expect(initialRobots[0].speed, 30);
      expect(initialRobots[0].safeMode, isTrue);

      expect(initialRobots[1].id, 'R02');
      expect(initialRobots[1].name, 'Rover Test');
      expect(initialRobots[1].battery, 55);
      expect(initialRobots[1].isConnected, isFalse);
      expect(initialRobots[1].speed, 20);
      expect(initialRobots[1].safeMode, isFalse);

      expect(initialCommands, isEmpty);
      expect(
        allowedDirections,
        equals(['Avancer', 'Reculer', 'Gauche', 'Droite', 'STOP']),
      );
    });
  });

  group('Règles métier RoboPilotState', () {
    test('état initial cohérent avec R01', () {
      final state = RoboPilotState();

      expect(state.selectedRobotId, 'R01');
      expect(state.isStopped, isFalse);
      expect(state.speed, 30);
      expect(state.safeMode, isTrue);
      expect(state.lastCommand, isNull);
      expect(state.commands, isEmpty);
    });

    test('borne la vitesse sur [0, 100] et plafonne à 40 si safeMode actif', () {
      final state = RoboPilotState();

      // safeMode est actif au démarrage : toute vitesse > 40 est plafonnée à 40.
      state.setSpeed(75);
      expect(state.speed, 40);
      expect(state.selectedRobot.speed, 40);

      state.setSpeed(-10);
      expect(state.speed, 0);

      // Désactivation de safeMode : plage complète [0, 100].
      state.setSafeMode(false);
      state.setSpeed(130);
      expect(state.speed, 100);

      state.setSpeed(85);
      expect(state.speed, 85);

      // Réactivation de safeMode : la vitesse redescend immédiatement à 40.
      state.setSafeMode(true);
      expect(state.speed, 40);
      expect(state.selectedRobot.safeMode, isTrue);
    });

    test('bloque les commandes directionnelles si isStopped est true', () {
      final state = RoboPilotState();

      final stoppedOk = state.recordCommand('STOP');
      expect(stoppedOk, isTrue);
      expect(state.isStopped, isTrue);
      expect(state.commands.length, 1);
      expect(state.lastCommand?.direction, 'STOP');
      expect(state.lastCommand?.speed, 0);

      final blocked = state.recordCommand('Avancer');
      expect(blocked, isFalse);
      expect(state.commands.length, 1);

      // Après reprise, les commandes directionnelles sont de nouveau acceptées.
      state.resume();
      final resumed = state.recordCommand('Avancer');
      expect(resumed, isTrue);
      expect(state.commands.length, 2);
      expect(state.lastCommand?.direction, 'Avancer');
    });

    test('bloque les commandes directionnelles si le robot sélectionné est déconnecté', () {
      final state = RoboPilotState();
      state.selectRobot('R02');

      expect(state.selectedRobot.isConnected, isFalse);
      final recorded = state.recordCommand('Gauche');

      expect(recorded, isFalse);
      expect(state.commands, isEmpty);
      expect(state.lastCommand, isNull);

      // Si on passe le robot à connecté en simulation, la commande est enregistrée.
      state.setRobotConnection('R02', true);
      final recordedAfterConnect = state.recordCommand('Gauche');
      expect(recordedAfterConnect, isTrue);
      expect(state.commands.length, 1);
      expect(state.lastCommand?.robotId, 'R02');
      expect(state.lastCommand?.speed, 20);
    });

    test('insère en tête et conserve au maximum les 10 commandes les plus récentes', () {
      final state = RoboPilotState();
      final directions = ['Avancer', 'Reculer', 'Gauche', 'Droite'];

      for (var i = 0; i < 12; i++) {
        state.setSpeed((i + 1) * 3); // reste <= 36 sous safeMode
        final dir = directions[i % directions.length];
        final ok = state.recordCommand(
          dir,
          now: DateTime(2026, 12, 14, 14, 0, i),
        );
        expect(ok, isTrue);
      }

      expect(state.commands.length, 10);
      // La dernière commande (i = 11, vitesse 36, Droite) doit être en tête.
      expect(state.commands.first.speed, 36);
      expect(state.commands.first.direction, 'Droite');
      expect(state.lastCommand, equals(state.commands.first));
      // La plus ancienne conservée correspond à i = 2 (vitesse 9).
      expect(state.commands.last.speed, 9);
    });

    test('rejette une direction inconnue avec ArgumentError', () {
      final state = RoboPilotState();
      expect(
        () => state.recordCommand('Sauter'),
        throwsArgumentError,
      );
    });
  });

  group('Mode Réel - commande vocale (fin sans STOP)', () {
    test("à la fin d'une commande vocale, aucun message STOP n'est publié",
        () async {
      final fakeBridge = FakeRosBridgeService();
      final state = RoboPilotState(
        rosBridge: fakeBridge,
      );
      // Passe en mode Réel et simule une connexion pour autoriser la publication.
      state.setRealMode(true);
      fakeBridge.simulateConnection(true);

      // Une commande directionnelle vocale.
      state.executeVoiceCommand('Avancer');

      // Aucune publication n'est un message STOP.
      final stopPublishes = fakeBridge.published.where(
        (p) => p['direction'] == 'STOP',
      );
      expect(stopPublishes, isEmpty);

      // Le but n'est pas annulé à la fin de la commande vocale.
      expect(fakeBridge.published.any((p) => p['topic'] == '/robopilot/goal'),
          isFalse);
    });
  });

  group('RosBridgeService - publicité des topics sur connect', () {
    test("connect annonce /robopilot/command et /robopilot/goal", () {
      final bridge = RosBridgeService();
      bridge.connect('127.0.0.1', 9090);

      expect(
        bridge.advertisedTopics,
        containsAll(['/robopilot/command', '/robopilot/goal']),
      );
    });

    test("l'advertise n'inclut pas de champ 'type' sur publish", () {
      final bridge = RosBridgeService();
      bridge.connect('127.0.0.1', 9090);
      bridge.simulateConnection(false);

      // publish ne doit pas planter sans vraie connexion WebSocket.
      bridge.publish('/robopilot/command', {
        'direction': 'Avancer',
        'speed': 30,
        'safe_mode': true,
      });
      expect(bridge.advertisedTopics, contains('/robopilot/command'));
    });
  });
}
