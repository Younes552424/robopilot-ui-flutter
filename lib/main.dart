import 'package:material_ui/material_ui.dart';

import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/planner_screen.dart';
import 'screens/remote_screen.dart';
import 'screens/settings_screen.dart';
import 'state/robo_pilot_state.dart';

void main() {
  runApp(const RoboPilotApp());
}

/// Application racine de RoboPilot UI (simulation locale de télécommande).
class RoboPilotApp extends StatefulWidget {
  /// État optionnel injecté (utile pour les tests de widgets).
  final RoboPilotState? state;

  /// Crée l'application [RoboPilotApp].
  const RoboPilotApp({super.key, this.state});

  @override
  State<RoboPilotApp> createState() => _RoboPilotAppState();
}

class _RoboPilotAppState extends State<RoboPilotApp> {
  late final RoboPilotState _state;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.state == null;
    _state = widget.state ?? RoboPilotState();
  }

  @override
  void dispose() {
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoboPilot UI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => HomeScreen(state: _state),
        '/remote': (_) => RemoteScreen(state: _state),
        '/settings': (_) => SettingsScreen(state: _state),
        '/history': (_) => HistoryScreen(state: _state),
        '/planner': (_) => PlannerScreen(state: _state),
      },
    );
  }
}
