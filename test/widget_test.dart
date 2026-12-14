import 'package:flutter_test/flutter_test.dart';

import 'package:robopilot_ui/main.dart';

void main() {
  testWidgets('RoboPilotApp démarre sur l écran Mes robots', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RoboPilotApp());

    expect(find.text('Mes robots'), findsOneWidget);
    expect(find.text('LIMO Mini'), findsOneWidget);
    expect(find.text('Rover Test'), findsOneWidget);
  });
}
