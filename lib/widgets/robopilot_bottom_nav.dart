import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class RoboPilotBottomNav extends StatelessWidget {
  /// 0 = Accueil, 1 = Historique, 2 = Paramètres, 3 = Profil
  final int currentIndex;
  final bool showCenterAction;

  const RoboPilotBottomNav({
    super.key,
    required this.currentIndex,
    this.showCenterAction = true,
  });

  void _navigate(BuildContext context, int index) {
    if (index == currentIndex) return;
    playUiFeedback();
    switch (index) {
      case 0:
        Navigator.pushReplacementNamed(context, '/home');
        break;
      case 1:
        Navigator.pushReplacementNamed(context, '/history');
        break;
      case 2:
        Navigator.pushReplacementNamed(context, '/settings');
        break;
      case 3:
        Navigator.pushNamed(context, '/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const glowCyan = Color(0xFF19B5FE);
    final barBg = isDark ? const Color(0xFF0A1428) : AppColors.surface;
    final borderColor = isDark
        ? glowCyan.withValues(alpha: 0.45)
        : AppColors.border;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 92,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // Barre arrondie en bas
            Container(
              height: 68,
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              decoration: BoxDecoration(
                color: barBg,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: borderColor, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? glowCyan : AppColors.navy).withValues(
                      alpha: isDark ? 0.18 : 0.10,
                    ),
                    blurRadius: 18,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: Icons.home_rounded,
                      label: 'Accueil',
                      active: currentIndex == 0,
                      isDark: isDark,
                      onTap: () => _navigate(context, 0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.history_rounded,
                      label: 'Historique',
                      active: currentIndex == 1,
                      isDark: isDark,
                      onTap: () => _navigate(context, 1),
                    ),
                  ),
                  // Espace réservé pour le bouton central flottant
                  if (showCenterAction) const SizedBox(width: 78),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.settings_rounded,
                      label: 'Paramètres',
                      active: currentIndex == 2,
                      isDark: isDark,
                      onTap: () => _navigate(context, 2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Profil',
                      active: currentIndex == 3,
                      isDark: isDark,
                      onTap: () => _navigate(context, 3),
                    ),
                  ),
                ],
              ),
            ),

            // Bouton central flottant du robot (Console)
            if (showCenterAction)
              Positioned(
                top: 0,
                child: InkWell(
                  onTap: () {
                    playUiFeedback();
                    Navigator.pushNamed(context, '/remote');
                  },
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 74,
                    height: 74,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF4ADEDE), Color(0xFF1976D2)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: glowCyan.withValues(alpha: 0.60),
                          blurRadius: 18,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF0A1428),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/robot humanoide.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.smart_toy_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeCyan = Color(0xFF19B5FE);
    final activeColor = isDark ? activeCyan : AppColors.accentBlue;
    final inactiveColor = isDark ? Colors.white70 : AppColors.textSecondary;
    final color = active ? activeColor : inactiveColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: active
                    ? activeColor.withValues(alpha: isDark ? 0.16 : 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
