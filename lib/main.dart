
import 'package:material_ui/material_ui.dart';

import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/planner_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/remote_screen.dart';
import 'screens/settings_screen.dart';
import 'state/robo_pilot_state.dart';

void main() {
  runApp(const RoboPilotApp());
}

class RoboPilotApp extends StatefulWidget {
  final RoboPilotState? state;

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
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087BFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF08152F),
        ),
        scaffoldBackgroundColor: const Color(0xFF050D20),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF050D20),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF10244A),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
        iconTheme: const IconThemeData(
          color: Color(0xFF20CFFF),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF087BFF),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF20CFFF),
            side: const BorderSide(color: Color(0xFF087BFF)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),

      initialRoute: '/',
      routes: {
        '/': (_) => HomeScreen(state: _state),
        '/remote': (_) => RemoteScreen(state: _state),
        '/settings': (_) => SettingsScreen(state: _state),
        '/history': (_) => HistoryScreen(state: _state),
        '/planner': (_) => PlannerScreen(state: _state),
        '/profile': (_) => ProfileScreen(state: _state),
      },
    );
  }
}
