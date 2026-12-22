import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/wave_background.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Halo doux en arrière-plan
          Positioned(
            top: 90,
            left: -40,
            right: -40,
            child: Container(
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.softBlue.withValues(alpha: 0.65),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomWave(height: 150),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),
                // Logo RoboPilot
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: const Icon(
                    Icons.smart_toy_rounded,
                    size: 52,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 18),
                RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800),
                    children: [
                      TextSpan(
                        text: 'Robo',
                        style: TextStyle(color: AppColors.navy),
                      ),
                      TextSpan(
                        text: 'Pilot',
                        style: TextStyle(color: AppColors.accentBlue),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Control. Explore. Innovate.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(flex: 2),
                Image.asset(
                  'assets/images/limo_mini.png',
                  height: 220,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 28),
                Container(
                  width: 120,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
