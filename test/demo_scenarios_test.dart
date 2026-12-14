import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:robopilot_ui/main.dart';
import 'package:robopilot_ui/models/robot.dart';
import 'package:robopilot_ui/state/robo_pilot_state.dart';

void main() {
  Future<void> openRemoteFor(WidgetTester tester, String robotId) async {
    final pilotButton = find.byKey(ValueKey<String>('pilot-button-$robotId'));
    await tester.ensureVisible(pilotButton);
    await tester.pumpAndSettle();
    await tester.tap(pilotButton);
    await tester.pumpAndSettle();
  }

  group('5 scénarios obligatoires de démonstration', () {
    testWidgets(
      'Scénario 1 : R01 à 25 % -> Avancer enregistre la dernière commande et 1 événement',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteFor(tester, 'R01');

        state.setSpeed(25);
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey<String>('direction-Avancer')));
        await tester.pump();

        expect(state.lastCommand?.robotId, 'R01');
        expect(state.lastCommand?.direction, 'Avancer');
        expect(state.lastCommand?.speed, 25);
        expect(state.commands.length, 1);

        final lastCard = find.byKey(const ValueKey<String>('last-command-card'));
        await tester.ensureVisible(lastCard);
        await tester.pump();
        expect(
          find.descendant(of: lastCard, matching: find.text('Avancer')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: lastCard, matching: find.text('25 %')),
          findsOneWidget,
        );
        expect(find.text('1/10'), findsOneWidget);
      },
    );

    testWidgets(
      'Scénario 2 : Activer STOP puis appuyer sur Gauche -> aucune nouvelle ligne ajoutée',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteFor(tester, 'R01');

        await tester.tap(find.byKey(const ValueKey<String>('stop-button')));
        await tester.pump();

        expect(state.isStopped, isTrue);
        final countBeforeLeft = state.commands.length;

        final leftBtn = find.byKey(const ValueKey<String>('direction-Gauche'));
        expect(tester.widget<FilledButton>(leftBtn).onPressed, isNull);

        await tester.tap(leftBtn, warnIfMissed: false);
        await tester.pump();

        expect(state.commands.length, countBeforeLeft);
        expect(state.recordCommand('Gauche'), isFalse);
        expect(state.commands.length, countBeforeLeft);
      },
    );

    testWidgets(
      'Scénario 3 : R02 Déconnecté -> boutons directionnels indisponibles',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteFor(tester, 'R02');

        expect(state.selectedRobot.isConnected, isFalse);
        for (final dir in ['Avancer', 'Reculer', 'Gauche', 'Droite']) {
          final button = tester.widget<FilledButton>(
            find.byKey(ValueKey<String>('direction-$dir')),
          );
          expect(button.onPressed, isNull);
        }
        expect(
          find.text(
            'Robot déconnecté : les commandes directionnelles sont désactivées.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Scénario 4 : Mode prudent actif + vitesse vers 80 % -> plafonnée à 40 %',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteFor(tester, 'R01');

        final sliderFinder = find.byKey(const ValueKey<String>('speed-slider'));
        await tester.ensureVisible(sliderFinder);
        await tester.pumpAndSettle();

        final rect = tester.getRect(sliderFinder);
        await tester.tapAt(Offset(rect.left + rect.width * 0.80, rect.center.dy));
        await tester.pump();

        expect(state.safeMode, isTrue);
        expect(state.speed, 40);

        // Vérifie que la commande enregistrée utilise bien la vitesse plafonnée à 40 %.
        final forwardBtn = find.byKey(
          const ValueKey<String>('direction-Avancer'),
        );
        await tester.ensureVisible(forwardBtn);
        await tester.pumpAndSettle();
        await tester.tap(forwardBtn);
        await tester.pump();

        expect(state.lastCommand?.speed, 40);
      },
    );

    testWidgets(
      'Scénario 5 : 12 commandes ajoutées -> seuls les 10 événements les plus récents restent visibles',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openRemoteFor(tester, 'R01');

        final directions = ['Avancer', 'Reculer', 'Gauche', 'Droite'];
        for (var i = 0; i < 12; i++) {
          state.setSpeed((i + 1) * 3);
          await tester.pump();
          final btn = find.byKey(
            ValueKey<String>('direction-${directions[i % directions.length]}'),
          );
          await tester.ensureVisible(btn);
          await tester.pumpAndSettle();
          await tester.tap(btn);
          await tester.pump();
        }

        expect(state.commands.length, 10);
        final recentCard = find.byKey(
          const ValueKey<String>('recent-commands-card'),
        );
        await tester.ensureVisible(recentCard);
        await tester.pump();

        expect(find.text('10/10'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('command-item-9')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('command-item-10')),
          findsNothing,
        );
      },
    );
  });

  group('Simulation progressive de la batterie', () {
    test(
      'décrémente la batterie de 1 % par commande directionnelle valide sans descendre sous 0',
      () {
        final state = RoboPilotState(
          robots: const [
            Robot(
              id: 'R01',
              name: 'LIMO Mini',
              battery: 2,
              isConnected: true,
              speed: 30,
              safeMode: true,
            ),
            Robot(
              id: 'R02',
              name: 'Rover Test',
              battery: 15,
              isConnected: false,
              speed: 20,
              safeMode: false,
            ),
          ],
        );

        expect(state.recordCommand('Avancer'), isTrue);
        expect(state.selectedRobot.battery, 1);

        expect(state.recordCommand('Droite'), isTrue);
        expect(state.selectedRobot.battery, 0);

        // Bornée à 0 minimum.
        expect(state.recordCommand('Reculer'), isTrue);
        expect(state.selectedRobot.battery, 0);

        // Pas de décrémentation si STOP actif.
        state.setRobotBattery('R01', 50);
        state.recordCommand('STOP');
        expect(state.selectedRobot.battery, 50);
        expect(state.recordCommand('Avancer'), isFalse);
        expect(state.selectedRobot.battery, 50);

        // Pas de décrémentation si robot déconnecté.
        state.selectRobot('R02');
        expect(state.recordCommand('Avancer'), isFalse);
        expect(state.selectedRobot.battery, 15);
      },
    );

    testWidgets(
      'affiche une alerte visuelle batterie faible à <= 20 % sur Accueil et Télécommande',
      (WidgetTester tester) async {
        final state = RoboPilotState(
          robots: const [
            Robot(
              id: 'R01',
              name: 'LIMO Mini',
              battery: 21,
              isConnected: true,
              speed: 30,
              safeMode: true,
            ),
          ],
        );

        await tester.pumpWidget(RoboPilotApp(state: state));

        // À 21 %, aucune alerte batterie faible sur Accueil.
        expect(
          find.byKey(const ValueKey<String>('low-battery-badge-R01')),
          findsNothing,
        );

        await openRemoteFor(tester, 'R01');
        expect(
          find.byKey(const ValueKey<String>('remote-low-battery-alert')),
          findsNothing,
        );

        // Une commande valide passe la batterie de 21 % à 20 % -> alerte visible.
        await tester.tap(find.byKey(const ValueKey<String>('direction-Avancer')));
        await tester.pump();

        expect(state.selectedRobot.battery, 20);
        expect(state.isSelectedRobotLowBattery, isTrue);
        expect(
          find.byKey(const ValueKey<String>('remote-low-battery-alert')),
          findsOneWidget,
        );
        expect(
          find.text('Alerte batterie faible (20 %) : recharge simulée recommandée.'),
          findsOneWidget,
        );

        // Retour sur Accueil : l'alerte est également visible sur la carte R01.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('low-battery-badge-R01')),
          findsOneWidget,
        );
        expect(find.text('Batterie faible'), findsOneWidget);
      },
    );
  });
}
