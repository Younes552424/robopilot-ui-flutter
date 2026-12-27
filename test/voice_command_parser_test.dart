import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:robopilot_ui/main.dart';
import 'package:robopilot_ui/services/voice_command_parser.dart';
import 'package:robopilot_ui/state/robo_pilot_state.dart';

void main() {
  const parser = VoiceCommandParser();

  group('VoiceCommandParser — normalisation et synonymes multilingues', () {
    test('normalise les accents, la ponctuation et les espaces multiples', () {
      expect(
        VoiceCommandParser.normalize('  Zid,   l9odam!!  '),
        'zid l9odam',
      );
      expect(
        VoiceCommandParser.normalize('  Arrête...  à   25% ! '),
        'arrete a 25%',
      );
      expect(
        VoiceCommandParser.normalize('  زِيدْ،   القُدّام؟ '),
        'زيد القدام',
      );
    });

    test('reconnaît Avancer en français, anglais et darija (latin & arabe)', () {
      for (final phrase in [
        'avance',
        'Avancer',
        'forward',
        'zid',
        'zid l9odam',
        'l9odam',
        'lgodam',
        'sir l9odam',
        'قدام',
        'زيد القدام',
      ]) {
        final parsed = parser.parse(phrase);
        expect(
          parsed.direction,
          'Avancer',
          reason: 'Échec sur "$phrase"',
        );
        expect(parsed.isRecognized, isTrue);
      }
    });

    test('reconnaît Reculer en français, anglais et darija (latin & arabe)', () {
      for (final phrase in [
        'recule',
        'reculer',
        'back',
        'rja3',
        'rje3',
        'llor',
        'lour',
        'رجع',
        'الور',
      ]) {
        final parsed = parser.parse(phrase);
        expect(
          parsed.direction,
          'Reculer',
          reason: 'Échec sur "$phrase"',
        );
        expect(parsed.isRecognized, isTrue);
      }
    });

    test('reconnaît Gauche et Droite en français, anglais et darija', () {
      for (final phrase in [
        'gauche',
        'left',
        'lisr',
        'liser',
        'dour lisr',
        'يسار',
        'ليسر',
      ]) {
        expect(
          parser.parse(phrase).direction,
          'Gauche',
          reason: 'Échec sur "$phrase"',
        );
      }

      for (final phrase in [
        'droite',
        'right',
        'limn',
        'limen',
        'dour limn',
        'يمين',
        'ليمن',
      ]) {
        expect(
          parser.parse(phrase).direction,
          'Droite',
          reason: 'Échec sur "$phrase"',
        );
      }
    });

    test('reconnaît STOP et Reprendre en français, anglais et darija', () {
      for (final phrase in [
        'stop',
        'arret',
        'arrête',
        'wqef',
        'wqf',
        'hbs',
        'habes',
        'وقف',
        'حبس',
      ]) {
        expect(
          parser.parse(phrase).direction,
          'STOP',
          reason: 'Échec sur "$phrase"',
        );
      }

      for (final phrase in [
        'reprendre',
        'reprends',
        'continue',
        'démarre',
        'kmmel',
        'كمل',
      ]) {
        final parsed = parser.parse(phrase);
        expect(parsed.resume, isTrue, reason: 'Échec sur "$phrase"');
        expect(parsed.direction, isNull);
      }
    });

    test('applique le fuzzy matching (Levenshtein) sur les fautes légères', () {
      final lgodam = parser.parse('lgodam');
      expect(lgodam.direction, 'Avancer');

      final avencer = parser.parse('avencer');
      expect(avencer.direction, 'Avancer');
      expect(avencer.confidence, lessThan(1.0));
      expect(avencer.confidence, greaterThanOrEqualTo(0.65));

      expect(parser.parse('reculle').direction, 'Reculer');
      expect(parser.parse('gauch').direction, 'Gauche');
      expect(parser.parse('droit').direction, 'Droite');
      expect(parser.parse('habess').direction, 'STOP');
      expect(parser.parse('kemel').resume, isTrue);
    });

    test('extrait la vitesse et détecte le mode prudent on/off', () {
      expect(parser.parse('vitesse 30').speed, 30);
      expect(parser.parse('sor3a 30').speed, 30);
      expect(parser.parse('à 25%').speed, 25);
      expect(parser.parse('speed 60').speed, 60);

      final combined = parser.parse('avancer 25%');
      expect(combined.direction, 'Avancer');
      expect(combined.speed, 25);

      // Les chiffres arabizi intégrés aux mots (l9odam, rja3) ne sont pas des vitesses.
      final darijaNoSpeed = parser.parse('zid l9odam');
      expect(darijaNoSpeed.direction, 'Avancer');
      expect(darijaNoSpeed.speed, isNull);
      expect(parser.parse('rja3').speed, isNull);

      expect(parser.parse('mode prudent').safeMode, isTrue);
      expect(parser.parse('safe mode').safeMode, isTrue);
      expect(parser.parse('prudent on').safeMode, isTrue);
      expect(parser.parse('prudent off').safeMode, isFalse);
      expect(parser.parse('mode prudent off').safeMode, isFalse);
      expect(parser.parse('safe mode off').safeMode, isFalse);
    });

    test('rejette proprement une phrase inconnue', () {
      for (final unknown in ['', '   ', 'bonjour le robot', 'météo demain 12']) {
        final parsed = parser.parse(unknown);
        expect(parsed.isRecognized, isFalse, reason: 'Phrase "$unknown"');
        expect(parsed.direction, isNull);
        expect(parsed.resume, isFalse);
        expect(parsed.speed, isNull);
        expect(parsed.safeMode, isNull);
        expect(parsed.confidence, 0.0);
      }
    });
  });

  group('RoboPilotState.executeVoiceCommand — règles métier', () {
    test('extrait la vitesse et plafonne à 40 % sous safeMode', () {
      final state = RoboPilotState(); // R01: safeMode=true, battery=85
      expect(state.safeMode, isTrue);

      final parsed = state.executeVoiceCommand('avancer 80%');
      expect(parsed.direction, 'Avancer');
      expect(parsed.speed, 80);

      expect(state.speed, 40);
      expect(state.lastCommand?.direction, 'Avancer');
      expect(state.lastCommand?.speed, 40);
      expect(state.commands.length, 1);
      expect(state.selectedRobot.battery, 84);

      // Désactivation du mode prudent puis nouvelle vitesse.
      state.executeVoiceCommand('safe mode off speed 75 zid l9odam');
      expect(state.safeMode, isFalse);
      expect(state.speed, 75);
      expect(state.lastCommand?.direction, 'Avancer');
      expect(state.lastCommand?.speed, 75);
      expect(state.commands.length, 2);
      expect(state.selectedRobot.battery, 83);
    });

    test('bloque les commandes directionnelles sous STOP puis autorise après kmmel', () {
      final state = RoboPilotState(); // R01 battery=85
      state.executeVoiceCommand('wqef');

      expect(state.isStopped, isTrue);
      expect(state.commands.length, 1);
      expect(state.lastCommand?.direction, 'STOP');
      expect(state.selectedRobot.battery, 85); // STOP ne consomme pas de batterie

      final batteryBeforeBlocked = state.selectedRobot.battery;
      state.executeVoiceCommand('zid l9odam');
      expect(state.commands.length, 1);
      expect(state.lastCommand?.direction, 'STOP');
      expect(state.selectedRobot.battery, batteryBeforeBlocked);
      expect(state.statusMessage, contains('bloquée'));

      state.executeVoiceCommand('kmmel');
      expect(state.isStopped, isFalse);
      state.executeVoiceCommand('dour lisr');
      expect(state.commands.length, 2);
      expect(state.lastCommand?.direction, 'Gauche');
      expect(state.selectedRobot.battery, 84);
    });

    test('bloque les commandes sur robot Déconnecté (R02)', () {
      final state = RoboPilotState()..selectRobot('R02');
      expect(state.selectedRobot.isConnected, isFalse);

      state.executeVoiceCommand('avancer 25%');
      expect(state.commands, isEmpty);
      expect(state.lastCommand, isNull);
      expect(state.selectedRobot.battery, 55);
      expect(state.statusMessage, contains('déconnecté'));
    });

    test('rejette une phrase inconnue sans ajout à l historique ni perte de batterie', () {
      final state = RoboPilotState();
      final parsed = state.executeVoiceCommand('raconte une blague');

      expect(parsed.isRecognized, isFalse);
      expect(state.commands, isEmpty);
      expect(state.lastCommand, isNull);
      expect(state.selectedRobot.battery, 85);
      expect(state.statusMessage, contains('non reconnue'));
      expect(state.statusMessage, isNot(contains('envoyée')));
    });

    test('conserve au maximum 10 commandes dans l historique', () {
      final state = RoboPilotState();
      const phrases = ['zid l9odam', 'rja3', 'lisr', 'limn'];
      for (var i = 0; i < 12; i++) {
        state.executeVoiceCommand(phrases[i % phrases.length]);
      }
      expect(state.commands.length, 10);
    });
  });

  group('Interface vocale dans RemoteScreen', () {
    Future<void> openRemoteForR01(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey<String>('pilot-button-R01')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'simule des commandes via les puces rapides et le champ texte',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteForR01(tester);

        final chipFinder = find.byKey(
          const ValueKey<String>('voice-chip-avancer 25%'),
        );
        await tester.ensureVisible(chipFinder);
        await tester.pumpAndSettle();
        await tester.tap(chipFinder);
        await tester.pump();

        expect(state.lastCommand?.direction, 'Avancer');
        expect(state.lastCommand?.speed, 25);
        expect(state.commands.length, 1);
        expect(
          find.text('Dernière phrase : "avancer 25%"'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Direction : Avancer'),
          findsOneWidget,
        );

        // Saisie manuelle + bouton Simuler pour arrêter puis reprendre.
        final inputFinder = find.byKey(
          const ValueKey<String>('voice-transcript-input'),
        );
        await tester.ensureVisible(inputFinder);
        await tester.pumpAndSettle();
        await tester.enterText(inputFinder, 'wqef');
        await tester.pumpAndSettle();

        final simulateBtnFinder = find.byKey(
          const ValueKey<String>('voice-simulate-button'),
        );
        await tester.ensureVisible(simulateBtnFinder);
        await tester.pumpAndSettle();
        await tester.tap(simulateBtnFinder);
        await tester.pump();

        expect(state.isStopped, isTrue);
        expect(state.lastCommand?.direction, 'STOP');

        final kmmelChip = find.byKey(const ValueKey<String>('voice-chip-kmmel'));
        await tester.ensureVisible(kmmelChip);
        await tester.pumpAndSettle();
        await tester.tap(kmmelChip);
        await tester.pump();

        expect(state.isStopped, isFalse);
      },
    );

    testWidgets(
      'bascule proprement en mode simulation si le plugin micro est absent',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteForR01(tester);

        final micFinder = find.byKey(const ValueKey<String>('voice-mic-button'));
        await tester.ensureVisible(micFinder);
        await tester.pumpAndSettle();
        await tester.tap(micFinder);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pumpAndSettle();

        final statusText = tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('voice-listening-status')),
            )
            .data;
        expect(
          find.byIcon(Icons.mic_off),
          findsWidgets,
          reason: 'Statut actuel : $statusText',
        );
        expect(find.text('Mode simulation'), findsOneWidget);
      },
    );
  });
}
