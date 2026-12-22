
import 'package:material_ui/material_ui.dart';

import '../models/robot.dart';

class RobotCard extends StatelessWidget {
  final Robot robot;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onPilot;

  const RobotCard({
    super.key,
    required this.robot,
    required this.isSelected,
    required this.onSelect,
    required this.onPilot,
  });

  Color get _batteryColor {
    if (robot.battery >= 60) {
      return const Color(0xFF20D6B5);
    }
    if (robot.battery >= 30) {
      return const Color(0xFFFFB547);
    }
    return const Color(0xFFFF5C70);
  }

  @override
  Widget build(BuildContext context) {
    final connected = robot.isConnected;
    final battery = robot.battery.clamp(0, 100);

    // Image adaptée à chaque robot
    final robotImage = robot.id == 'R01'
        ? 'assets/images/robot1.png'
        : 'assets/images/robot2.png';

    return Container(
      key: ValueKey<String>('robot-card-${robot.id}'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF123B78),
            Color(0xFF0B2450),
            Color(0xFF071A38),
          ],
        ),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF168CFF)
              : const Color(0xFF15518A),
          width: isSelected ? 1.8 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF087BFF).withValues(alpha: 0.22),
            blurRadius: 15,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                // IMAGE CIRCULAIRE DU ROBOT
                Container(
                  width: 88,
                  height: 88,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF071D43),
                    border: Border.all(
                      color: const Color(0xFF168CFF),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF087BFF)
                            .withValues(alpha: 0.35),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      robotImage,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.smart_toy_rounded,
                          color: Color(0xFF20CFFF),
                          size: 45,
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // INFORMATIONS DU ROBOT
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // NOM ET IDENTIFIANT
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              robot.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF087BFF)
                                  .withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              robot.id,
                              style: const TextStyle(
                                color: Color(0xFF20CFFF),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF20CFFF)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF20CFFF),
                                    size: 13,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'Sélectionné',
                                    style: TextStyle(
                                      color: Color(0xFF20CFFF),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 7),

                      // CONNEXION
                      Wrap(
                        spacing: 7,
                        runSpacing: 5,
                        children: [
                          _statusBadge(
                            connected
                                ? Icons.wifi
                                : Icons.wifi_off,
                            connected ? 'Connecté' : 'Déconnecté',
                            connected
                                ? const Color(0xFF20D6B5)
                                : const Color(0xFF91A9CC),
                          ),
                          _statusBadge(
                            Icons.battery_charging_full,
                            '$battery %',
                            _batteryColor,
                          ),
                          if (battery <= 20)
                            Container(
                              key: ValueKey<String>(
                                'low-battery-badge-${robot.id}',
                              ),
                              child: _statusBadge(
                                Icons.warning_amber_rounded,
                                'Batterie faible',
                                const Color(0xFFFF5C70),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // VITESSE ET MODE PRUDENT
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.speed_rounded,
                                color: Color(0xFF91CFFF),
                                size: 17,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Vitesse : ${robot.speed} %',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                color: Color(0xFF91CFFF),
                                size: 17,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                robot.safeMode ? 'Prudent actif' : 'Prudent inactif',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 9),

                      // BOUTON PILOTER
                      SizedBox(
                        height: 36,
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: ValueKey<String>(
                            'pilot-button-${robot.id}',
                          ),
                          onPressed: onPilot,
                          icon: const Icon(
                            Icons.gamepad_rounded,
                            size: 17,
                          ),
                          label: const Text(
                            'Piloter',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF087BFF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(
    IconData icon,
    String label,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
