import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:robopilot_ui/main.dart';
import 'package:robopilot_ui/state/robo_pilot_state.dart';

void main() {
  Future<void> openScreenFromHome(
    WidgetTester tester,
    String label,
  ) async {
    final button = find.text(label).last;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  group('Écran Paramètres - Étape 4', () {
    testWidgets(
      'rejette un nom vide ou inférieur à 3 caractères et enregistre un nom valide',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openScreenFromHome(tester, 'Paramètres');

        final nameField = find.byKey(const ValueKey<String>('robot-name-field'));
        final saveButton = find.byKey(
          const ValueKey<String>('save-settings-button'),
        );

        // 1. Nom vide rejeté.
        await tester.enterText(nameField, '   ');
        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pump();

        expect(
          find.text('Le nom du robot ne peut pas être vide.'),
          findsOneWidget,
        );
        expect(state.selectedRobot.name, 'LIMO Mini');

        // 2. Nom < 3 caractères rejeté.
        await tester.enterText(nameField, 'AB');
        await tester.tap(saveButton);
        await tester.pump();

        expect(
          find.text('Le nom doit contenir au moins 3 caractères.'),
          findsOneWidget,
        );
        expect(state.selectedRobot.name, 'LIMO Mini');

        // 3. Nom valide enregistré et reflété sur Accueil.
        await tester.enterText(nameField, 'LIMO Alpha');
        await tester.tap(saveButton);
        await tester.pump();

        expect(state.selectedRobot.name, 'LIMO Alpha');
        expect(
          find.text('Robot sélectionné : LIMO Alpha (R01)'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('settings-feedback-banner')),
          findsOneWidget,
        );

        // Retour à l'accueil : le nouveau nom est affiché.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('LIMO Alpha'), findsOneWidget);
      },
    );

    testWidgets(
      'gère la vitesse de départ, le mode prudent et la réinitialisation des réglages',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openScreenFromHome(tester, 'Paramètres');

        final sliderFinder = find.byKey(const ValueKey<String>('speed-slider'));
        final switchFinder = find.byKey(
          const ValueKey<String>('safe-mode-switch'),
        );
        final saveButton = find.byKey(
          const ValueKey<String>('save-settings-button'),
        );
        final resetButton = find.byKey(
          const ValueKey<String>('reset-settings-button'),
        );

        // Avec safeMode actif, déplacer vers 80 % reste plafonné à 40 %.
        await tester.ensureVisible(sliderFinder);
        await tester.pumpAndSettle();
        var sliderRect = tester.getRect(sliderFinder);
        await tester.tapAt(
          Offset(
            sliderRect.left + sliderRect.width * 0.80,
            sliderRect.center.dy,
          ),
        );
        await tester.pump();
        expect(find.text('40 %'), findsOneWidget);

        // Désactive le mode prudent, règle la vitesse au-delà de 40 %, puis enregistre.
        await tester.ensureVisible(switchFinder);
        await tester.pumpAndSettle();
        await tester.tap(switchFinder);
        await tester.pump();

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

        final speedAfterDrag =
            tester.widget<Slider>(sliderFinder).value.round();
        expect(speedAfterDrag, greaterThan(40));

        // Modifie aussi le nom pour tester la réinitialisation complète.
        final nameField = find.byKey(const ValueKey<String>('robot-name-field'));
        await tester.ensureVisible(nameField);
        await tester.pumpAndSettle();
        await tester.enterText(nameField, 'LIMO Custom');

        await tester.ensureVisible(saveButton);
        await tester.pumpAndSettle();
        await tester.tap(saveButton);
        await tester.pump();

        expect(state.selectedRobot.name, 'LIMO Custom');
        expect(state.safeMode, isFalse);
        expect(state.speed, speedAfterDrag);

        // Si on réactive le mode prudent en brouillon, la vitesse redescend à 40 %.
        await tester.ensureVisible(switchFinder);
        await tester.pumpAndSettle();
        await tester.tap(switchFinder);
        await tester.pump();
        expect(tester.widget<Slider>(sliderFinder).value.round(), 40);

        // Réinitialisation des réglages vers initial_data.dart (R01 : LIMO Mini, 30 %, safeMode true).
        await tester.ensureVisible(resetButton);
        await tester.pumpAndSettle();
        await tester.tap(resetButton);
        await tester.pump();

        expect(state.selectedRobot.name, 'LIMO Mini');
        expect(state.speed, 30);
        expect(state.safeMode, isTrue);
        expect(find.text('30 %'), findsOneWidget);
        expect(
          find.text('Robot sélectionné : LIMO Mini (R01)'),
          findsOneWidget,
        );
      },
    );
  });

  group('Écran Historique - Étape 4', () {
    testWidgets(
      'affiche l état vide, les commandes enregistrées, puis gère Annuler et Confirmer sur Effacer',
      (WidgetTester tester) async {
        final state = RoboPilotState();
        await tester.pumpWidget(RoboPilotApp(state: state));
        await openScreenFromHome(tester, 'Historique');

        // 1. État vide initial.
        expect(
          find.text(
            'Aucune commande simulée enregistrée localement pour le moment.',
          ),
          findsOneWidget,
        );
        final clearButton = find.byKey(
          const ValueKey<String>('clear-history-button'),
        );
        expect(tester.widget<TextButton>(clearButton).onPressed, isNull);

        // 2. Ajout de deux commandes simulées : la plus récente apparaît en premier.
        state.setSpeed(25);
        state.recordCommand('Avancer', now: DateTime(2026, 12, 14, 10, 15, 5));
        state.setSpeed(35);
        state.recordCommand('Droite', now: DateTime(2026, 12, 14, 10, 16, 12));
        await tester.pump();

        expect(find.text('2/10'), findsOneWidget);
        final firstItem = find.byKey(const ValueKey<String>('history-item-0'));
        final secondItem = find.byKey(const ValueKey<String>('history-item-1'));

        expect(
          find.descendant(of: firstItem, matching: find.text('Droite • 35 %')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: firstItem, matching: find.text('10:16:12')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: secondItem, matching: find.text('Avancer • 25 %')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: secondItem, matching: find.text('10:15:05')),
          findsOneWidget,
        );

        // 3. Bouton Effacer -> Annuler conserve l'historique.
        await tester.tap(clearButton);
        await tester.pumpAndSettle();

        expect(find.text('Effacer l\'historique ?'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey<String>('cancel-clear-history-button')),
        );
        await tester.pumpAndSettle();

        expect(state.commands.length, 2);
        expect(firstItem, findsOneWidget);

        // 4. Bouton Effacer -> Confirmer vide l'historique et affiche l'état vide.
        await tester.tap(clearButton);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('confirm-clear-history-button')),
        );
        await tester.pumpAndSettle();

        expect(state.commands, isEmpty);
        expect(state.lastCommand, isNull);
        expect(
          find.text(
            'Aucune commande simulée enregistrée localement pour le moment.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
