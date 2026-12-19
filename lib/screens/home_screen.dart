
import 'package:material_ui/material_ui.dart';

import '../state/robo_pilot_state.dart';
import '../widgets/robot_card.dart';

class HomeScreen extends StatelessWidget {
  final RoboPilotState state;

  const HomeScreen({
    super.key,
    required this.state,
  });

  void _openRemote(BuildContext context, String robotId) {
    state.selectRobot(robotId);
    Navigator.of(context).pushNamed('/remote');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final robots = state.robots;

        return Scaffold(
          backgroundColor: const Color(0xFF050D20),

          appBar: AppBar(
            toolbarHeight: 55,
            backgroundColor: const Color(0xFF050D20),
            elevation: 0,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(
                  Icons.menu_rounded,
                  color: Colors.white,
                  size: 27,
                ),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              ),
            ),
            title: RichText(
              text: const TextSpan(
                children: [
                  TextSpan(
                    text: 'Mes ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(
                    text: 'robots',
                    style: TextStyle(
                      color: Color(0xFF20BFFF),
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/history');
                },
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                ),
              ),
              IconButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/settings');
                },
                icon: const Icon(
                  Icons.settings_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 5),
            ],
          ),

          drawer: Drawer(
            backgroundColor: const Color(0xFF0B1B36),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(22),
                    child: Row(
                      children: [
                        Icon(
                          Icons.smart_toy_rounded,
                          color: Color(0xFF20CFFF),
                          size: 35,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'RoboPilot',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Color(0xFF243B60)),
                  ListTile(
                    leading: const Icon(
                      Icons.home_rounded,
                      color: Color(0xFF20CFFF),
                    ),
                    title: const Text(
                      'Accueil',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () => Navigator.pop(context),
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.history_rounded,
                      color: Color(0xFF20CFFF),
                    ),
                    title: const Text(
                      'Historique',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/history');
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.settings_outlined,
                      color: Color(0xFF20CFFF),
                    ),
                    title: const Text(
                      'Paramètres',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/settings');
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.person_outline,
                      color: Color(0xFF20CFFF),
                    ),
                    title: const Text(
                      'Profil',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/profile');
                    },
                  ),
                ],
              ),
            ),
          ),

          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(13, 5, 13, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _HeroBanner(),
                const SizedBox(height: 9),
                const _SimulationBanner(),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Mes robots',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF087BFF)
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF168BFF),
                        ),
                      ),
                      child: Text(
                        '${robots.length} robots',
                        style: const TextStyle(
                          color: Color(0xFF20CFFF),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),

                for (final robot in robots) ...[
                  RobotCard(
                    robot: robot,
                    isSelected: robot.id == state.selectedRobotId,
                    onSelect: () {
                      state.selectRobot(robot.id);
                    },
                    onPilot: () {
                      _openRemote(context, robot.id);
                    },
                  ),
                  const SizedBox(height: 9),
                ],
              ],
            ),
          ),

          bottomNavigationBar: _BottomNavigation(
            onHome: () {},
            onHistory: () {
              Navigator.pushNamed(context, '/history');
            },
            onPilot: () {
              _openRemote(context, state.selectedRobotId);
            },
            onSettings: () {
              Navigator.pushNamed(context, '/settings');
            },
            onProfile: () {
              Navigator.pushNamed(context, '/profile');
            },
          ),
        );
      },
    );
  }
}

// ==================================================
// BANNIERE PRINCIPALE
// ==================================================

class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 165,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF071E52),
            Color(0xFF063C91),
            Color(0xFF061735),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF087BFF).withValues(alpha: 0.7),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF087BFF).withValues(alpha: 0.2),
            blurRadius: 18,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -15,
            top: -15,
            child: Container(
              width: 190,
              height: 190,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Color(0xFF168BFF),
                    Color(0x5530AFFF),
                    Colors.transparent,
                  ],
                  stops: [0.1, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            right: -65,
            top: -90,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF20CFFF).withValues(alpha: 0.22),
                  width: 2,
                ),
              ),
            ),
          ),
          Positioned(
            right: -40,
            top: -65,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF168BFF).withValues(alpha: 0.18),
                  width: 1.5,
                ),
              ),
            ),
          ),

          // Robot humanoïde sans carte supplémentaire
          Positioned(
            right: -8,
            bottom: -5,
            width: 190,
            height: 165,
            child: Image.asset(
              'assets/images/robot humanoide.png',
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.smart_toy_rounded,
                  color: Color(0xFF20CFFF),
                  size: 95,
                );
              },
            ),
          ),

          Positioned(
            left: 15,
            top: 12,
            bottom: 10,
            right: 160,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Connectez, contrôlez et automatisez vos robots avec',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'RoboPilot',
                  style: TextStyle(
                    color: Color(0xFF20CFFF),
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 3,
                  height: 23,
                  decoration: BoxDecoration(
                    color: const Color(0xFF20CFFF),
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF20CFFF)
                            .withValues(alpha: 0.6),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Une IA plus intelligente,\npour un contrôle plus simple.',
                  style: TextStyle(
                    color: Color(0xFFB8CBE8),
                    fontSize: 10,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================
// BANDEAU SIMULATION
// ==================================================

class _SimulationBanner extends StatelessWidget {
  const _SimulationBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF123D83),
            Color(0xFF0C2457),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF168BFF).withValues(alpha: 0.7),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.info_rounded,
            color: Color(0xFF20CFFF),
            size: 30,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Mode simulation locale • Sélectionnez un robot pour synchroniser son état ou ouvrez sa télécommande.',
              style: TextStyle(
                color: Color(0xFFE0EDFF),
                fontSize: 11,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================
// BARRE DE NAVIGATION FUTURISTE
// ==================================================

class _BottomNavigation extends StatelessWidget {
  final VoidCallback onHome;
  final VoidCallback onHistory;
  final VoidCallback onPilot;
  final VoidCallback onSettings;
  final VoidCallback onProfile;

  const _BottomNavigation({
    required this.onHome,
    required this.onHistory,
    required this.onPilot,
    required this.onSettings,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 35,
            right: 35,
            bottom: 0,
            child: Container(
              height: 75,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(35),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF087BFF).withValues(alpha: 0.12),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            left: 12,
            right: 12,
            bottom: 8,
            child: Container(
              height: 75,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF142F61),
                    Color(0xFF0A1C3D),
                    Color(0xFF050F27),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFF168BFF).withValues(alpha: 0.75),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF087BFF).withValues(alpha: 0.22),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                  const BoxShadow(
                    color: Colors.black45,
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: _NavItem(
                        icon: Icons.home_rounded,
                        label: 'Accueil',
                        selected: true,
                        onTap: onHome,
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.history_rounded,
                        label: 'Historique',
                        selected: false,
                        onTap: onHistory,
                      ),
                    ),
                    const SizedBox(width: 76),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.settings_rounded,
                        label: 'Paramètres',
                        selected: false,
                        onTap: onSettings,
                      ),
                    ),
                    Expanded(
                      child: _NavItem(
                        icon: Icons.person_outline_rounded,
                        label: 'Profil',
                        selected: false,
                        onTap: onProfile,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ROBOT CENTRAL LUMINEUX
          Positioned(
            top: 0,
            child: GestureDetector(
              onTap: onPilot,
              child: Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF48E8FF),
                      Color(0xFF087BFF),
                      Color(0xFF063AC0),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFF8AEFFF),
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00BFFF).withValues(alpha: 0.55),
                      blurRadius: 25,
                      spreadRadius: 3,
                    ),
                    BoxShadow(
                      color: const Color(0xFF087BFF).withValues(alpha: 0.35),
                      blurRadius: 35,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF071A43),
                      border: Border.all(
                        color: const Color(0xFF60DFFF),
                        width: 1,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/robot humanoide.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.smart_toy_rounded,
                            color: Colors.white,
                            size: 38,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================================================
// ELEMENT DE NAVIGATION
// ==================================================

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? const Color(0xFF20DFFF)
        : const Color(0xFF94A9CE);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 75,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 34,
              decoration: selected
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF087BFF)
                              .withValues(alpha: 0.30),
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF087BFF)
                              .withValues(alpha: 0.22),
                          blurRadius: 12,
                        ),
                      ],
                    )
                  : null,
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight:
                    selected ? FontWeight.bold : FontWeight.w500,
                shadows: selected
                    ? [
                        const Shadow(
                          color: Color(0xFF00BFFF),
                          blurRadius: 9,
                        ),
                      ]
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
