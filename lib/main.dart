import 'package:material_ui/material_ui.dart';

import 'screens/about_screen.dart';
import 'screens/add_robot_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/planner_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/remote_screen.dart';
import 'screens/robot_details_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/voice_command_screen.dart';
import 'state/app_live_store.dart';
import 'state/robo_pilot_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAppPreferences();
  await AppLiveStore.instance.load();
  final state = RoboPilotState();
  await state.loadRosConfig();
  runApp(RoboPilotApp(state: state));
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
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'RoboPilot',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          initialRoute: '/',
          routes: {
            '/': (_) => const SplashScreen(),
            '/home': (_) => HomeScreen(state: _state),
            '/remote': (_) => RemoteScreen(state: _state),
            '/history': (_) => HistoryScreen(state: _state),
            '/robot-details': (_) => RobotDetailsScreen(state: _state),
            '/settings': (_) => SettingsScreen(state: _state),
            '/add-robot': (_) => AddRobotScreen(state: _state),
            '/voice': (_) => VoiceCommandScreen(state: _state),
            '/about': (_) => const AboutScreen(),
            '/notifications': (_) => NotificationsScreen(state: _state),
            '/planner': (_) => PlannerScreen(state: _state),
            '/profile': (_) => ProfileScreen(state: _state),
          },
        );
      },
    );
  }
}
