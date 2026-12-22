import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:robopilot_ui/main.dart';
import 'package:robopilot_ui/state/robo_pilot_state.dart';

void main() {
  Widget buildTestApp(RoboPilotState state) {
    return RoboPilotApp(state: state);
  }

  Future<void> openRemoteFor(
    WidgetTester tester,
    String robotId,
  ) async {
    final pilotButton = find.byKey(ValueKey<String>('pilot-button-$robotId'));
    await tester.ensureVisible(pilotButton);
    await tester.pumpAndSettle();
    await tester.tap(pilotButton);
    await tester.pumpAndSettle();
  }

  group('Écran Télécommande - Étape 3', () {
    testWidgets(
      'enregistre une commande valide (Avancer à 25 % sur R01) et met à jour Dernière commande et la liste',
      (WidgetTester tester) async {
        final state = RoboPilotState()..setSpeed(25);
        await tester.pumpWidget(buildTestApp(state));
        await openRemoteFor(tester, 'R01');

        expect(
          find.text('Aucune commande simulée enregistrée pour le moment.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey<String>('direction-Avancer')));
        await tester.pump();

        expect(state.lastCommand, isNotNull);
        expect(state.lastCommand!.robotId, 'R01');
        expect(state.lastCommand!.direction, 'Avancer');
        expect(state.lastCommand!.speed, 25);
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

        final recentCard = find.byKey(
          const ValueKey<String>('recent-commands-card'),
        );
        await tester.ensureVisible(recentCard);
        await tester.pump();

        expect(
          find.descendant(
            of: recentCard,
            matching: find.text('Avancer • 25 %'),
          ),
          findsOneWidget,
        );
        expect(find.text('1/10'), findsOneWidget);
      },
    );

    testWidgets(
      'bloque Gauche lorsque STOP est actif puis autorise la reprise via Reprendre',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(buildTestApp(state));
        await openRemoteFor(tester, 'R01');

        // Active l'arrêt local via le bouton STOP central.
        await tester.tap(find.byKey(const ValueKey<String>('stop-button')));
        await tester.pump();

        expect(state.isStopped, isTrue);
        final countAfterStop = state.commands.length;

        // Vérifie que le bouton Gauche est désactivé et n'ajoute pas de commande.
        final leftFinder = find.byKey(const ValueKey<String>('direction-Gauche'));
        final leftButton = tester.widget<FilledButton>(leftFinder);
        expect(leftButton.onPressed, isNull);

        await tester.tap(leftFinder, warnIfMissed: false);
        await tester.pump();
        expect(state.commands.length, countAfterStop);
        expect(state.lastCommand?.direction, 'STOP');

        // Appuie sur Reprendre puis déclenche Gauche.
        final resumeFinder = find.byKey(const ValueKey<String>('resume-button'));
        expect(resumeFinder, findsOneWidget);
        await tester.ensureVisible(resumeFinder);
        await tester.pumpAndSettle();
        await tester.tap(resumeFinder);
        await tester.pump();

        expect(state.isStopped, isFalse);
        await tester.ensureVisible(leftFinder);
        await tester.pumpAndSettle();
        final leftButtonAfterResume = tester.widget<FilledButton>(leftFinder);
        expect(leftButtonAfterResume.onPressed, isNotNull);

        await tester.tap(leftFinder);
        await tester.pump();
        expect(state.commands.length, countAfterStop + 1);
        expect(state.lastCommand?.direction, 'Gauche');
      },
    );

    testWidgets(
      'désactive les boutons directionnels lorsque R02 est Déconnecté',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(buildTestApp(state));
        await openRemoteFor(tester, 'R02');

        expect(
          find.text(
            'Robot déconnecté : les commandes directionnelles sont désactivées.',
          ),
          findsOneWidget,
        );

        for (final direction in ['Avancer', 'Reculer', 'Gauche', 'Droite']) {
          final btn = tester.widget<FilledButton>(
            find.byKey(ValueKey<String>('direction-$direction')),
          );
          expect(btn.onPressed, isNull);
        }

        final stopBtn = tester.widget<FilledButton>(
          find.byKey(const ValueKey<String>('stop-button')),
        );
        expect(stopBtn.onPressed, isNull);
        expect(state.commands, isEmpty);
      },
    );

    testWidgets(
      'plafonne la vitesse à 40 % quand le mode prudent est actif et qu on déplace le curseur vers 80 %',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(buildTestApp(state));
        await openRemoteFor(tester, 'R01');

        final sliderFinder = find.byKey(const ValueKey<String>('speed-slider'));
        await tester.ensureVisible(sliderFinder);
        await tester.pumpAndSettle();

        // Clique à 80 % de la largeur utile du Slider alors que safeMode est actif.
        var sliderRect = tester.getRect(sliderFinder);
        await tester.tapAt(
          Offset(
            sliderRect.left + sliderRect.width * 0.80,
            sliderRect.center.dy,
          ),
        );
        await tester.pump();

        expect(state.safeMode, isTrue);
        expect(state.speed, 40);
        expect(
          find.byKey(const ValueKey<String>('speed-value-text')),
          findsOneWidget,
        );
        expect(find.text('40 %'), findsOneWidget);

        // Désactive le mode prudent via le Switch puis re-déplace vers 80 %.
        final switchFinder = find.byKey(
          const ValueKey<String>('safe-mode-switch'),
        );
        await tester.ensureVisible(switchFinder);
        await tester.pumpAndSettle();
        await tester.tap(switchFinder);
        await tester.pump();

        expect(state.safeMode, isFalse);
        await tester.ensureVisible(sliderFinder);
        await tester.pumpAndSettle();
        sliderRect = tester.getRect(sliderFinder);
        await tester.tapAt(
          Offset(
            sliderRect.left + sliderRect.width * 0.80,
            sliderRect.center.dy,
          ),
        );
        await tester.pump();

        expect(state.speed, greaterThan(40));
      },
    );

    testWidgets(
      'affiche au maximum 10 événements après l ajout de 12 commandes',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(buildTestApp(state));
        await openRemoteFor(tester, 'R01');

        final directions = ['Avancer', 'Reculer', 'Gauche', 'Droite'];
        for (var i = 0; i < 12; i++) {
          state.setSpeed((i + 1) * 3);
          await tester.pump();
          final dir = directions[i % directions.length];
          final btnFinder = find.byKey(ValueKey<String>('direction-$dir'));
          await tester.ensureVisible(btnFinder);
          await tester.pumpAndSettle();
          await tester.tap(btnFinder);
          await tester.pump();
        }

        expect(state.commands.length, 10);

        final recentCard = find.byKey(
          const ValueKey<String>('recent-commands-card'),
        );
        await tester.ensureVisible(recentCard);
        await tester.pump();

        expect(find.text('10/10'), findsOneWidget);
        for (var i = 0; i < 10; i++) {
          expect(
            find.byKey(ValueKey<String>('command-item-$i')),
            findsOneWidget,
          );
        }
        expect(
          find.byKey(const ValueKey<String>('command-item-10')),
          findsNothing,
        );
        // La 12e commande (i=11, Droite, 36 %) doit être en tête.
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('command-item-0')),
            matching: find.text('Droite • 36 %'),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
