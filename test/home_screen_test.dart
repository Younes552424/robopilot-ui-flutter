import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robopilot_ui/main.dart';
import 'package:robopilot_ui/state/robo_pilot_state.dart';

void main() {
  group('Écran Accueil / Mes robots et navigation vers Télécommande', () {
    testWidgets('affiche R01 et R02 avec leurs informations principales', (
      WidgetTester tester,
    ) async {
      final state = RoboPilotState();
      await tester.pumpWidget(RoboPilotApp(state: state));

      expect(find.text('Mes robots'), findsOneWidget);

      // Robot R01 : LIMO Mini
      expect(find.text('LIMO Mini'), findsOneWidget);
      expect(find.text('R01'), findsOneWidget);
      expect(find.text('85 %'), findsOneWidget);
      expect(find.text('Connecté'), findsOneWidget);

      // Robot R02 : Rover Test
      expect(find.text('Rover Test'), findsOneWidget);
      expect(find.text('R02'), findsOneWidget);
      expect(find.text('55 %'), findsOneWidget);
      expect(find.text('Déconnecté'), findsOneWidget);

      // Deux boutons « Piloter »
      expect(find.text('Piloter'), findsNWidgets(2));
    });

    testWidgets(
      'met en évidence le robot sélectionné et synchronise la sélection au clic sur une carte',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        // Simule un arrêt actif sur R01 avant de basculer sur R02.
        state.recordCommand('STOP');
        expect(state.isStopped, isTrue);

        await tester.pumpWidget(RoboPilotApp(state: state));

        final r01Card = find.byKey(const ValueKey<String>('robot-card-R01'));
        final r02Card = find.byKey(const ValueKey<String>('robot-card-R02'));

        // Au départ, seul R01 porte le badge « Sélectionné ».
        expect(find.text('Sélectionné'), findsOneWidget);
        expect(
          find.descendant(of: r01Card, matching: find.text('Sélectionné')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: r02Card, matching: find.text('Sélectionné')),
          findsNothing,
        );

        // Appui sur la carte de R02 : sélection et synchronisation d'état.
        await tester.ensureVisible(r02Card);
        await tester.pumpAndSettle();
        await tester.tap(r02Card);
        await tester.pump();

        expect(state.selectedRobotId, 'R02');
        expect(state.speed, 20);
        expect(state.safeMode, isFalse);
        expect(state.isStopped, isFalse);

        expect(
          find.descendant(of: r01Card, matching: find.text('Sélectionné')),
          findsNothing,
        );
        expect(
          find.descendant(of: r02Card, matching: find.text('Sélectionné')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'reflète dynamiquement les mises à jour d état sur les cartes',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));

        state.renameRobot('R01', 'LIMO Studio');
        state.setRobotBattery('R01', 64);
        state.setSpeed(40);
        await tester.pump();

        expect(find.text('LIMO Studio'), findsOneWidget);
        expect(find.text('64 %'), findsOneWidget);
        expect(find.text('Vitesse : 40 %'), findsOneWidget);
      },
    );

    testWidgets(
      'navigue vers Télécommande via le bouton Piloter avec les infos du robot choisi',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));

        final r02PilotButton = find.byKey(
          const ValueKey<String>('pilot-button-R02'),
        );
        await tester.ensureVisible(r02PilotButton);
        await tester.pumpAndSettle();
        await tester.tap(r02PilotButton);
        await tester.pumpAndSettle();

        expect(state.selectedRobotId, 'R02');
        expect(find.text('Télécommande'), findsOneWidget);
        expect(find.text('Rover Test'), findsOneWidget);
        expect(find.text('Identifiant : R02'), findsOneWidget);
        expect(find.text('Batterie : 55 %'), findsOneWidget);
        expect(find.text('Déconnecté'), findsOneWidget);
        expect(find.text('Vitesse : 20 %'), findsOneWidget);
        expect(find.text('Mode prudent : Inactif'), findsOneWidget);

        // Raccourcis vers Paramètres et Historique présents sur RemoteScreen.
        expect(find.text('Paramètres'), findsOneWidget);
        expect(find.text('Historique'), findsOneWidget);

        // Vérifie la navigation vers Paramètres.
        await tester.ensureVisible(find.text('Paramètres'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Paramètres'));
        await tester.pumpAndSettle();
        expect(
          find.text('Robot sélectionné : Rover Test (R02)'),
          findsOneWidget,
        );
      },
    );
  });
}
