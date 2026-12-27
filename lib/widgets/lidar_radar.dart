import 'package:material_ui/material_ui.dart';
import 'dart:math' as math;
import '../services/lidar_geometry.dart';

/// Widget CustomPainter affichant le radar LiDAR.
class LidarRadar extends StatelessWidget {
  final Map<String, dynamic>? scanData;
  final bool isOffline;
  final String? offlineMessage;

  const LidarRadar({
    super.key,
    required this.scanData,
    this.isOffline = false,
    this.offlineMessage,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isOffline || scanData == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  offlineMessage ?? 'En attente du LiDAR…',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            CustomPaint(
              size: const Size(200, 200),
              painter: _LidarPainter(
                scanData: scanData!,
                primaryColor: colorScheme.primary,
                outlineColor: colorScheme.outlineVariant,
                surfaceColor: colorScheme.surfaceContainerHighest,
              ),
            ),
          Positioned(
            bottom: 8,
            left: 12,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '< 0.5m (Danger)',
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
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

class _LidarPainter extends CustomPainter {
  final Map<String, dynamic> scanData;
  final Color primaryColor;
  final Color outlineColor;
  final Color surfaceColor;

  _LidarPainter({
    required this.scanData,
    required this.primaryColor,
    required this.outlineColor,
    required this.surfaceColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2 - 12;

    // 1. Dessiner les cercles de distance (1m, 2m, 3m)
    final paintRing = Paint()
      ..color = outlineColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int r = 1; r <= 3; r++) {
      final radius = (r / 3.0) * maxRadius;
      canvas.drawCircle(center, radius, paintRing);
    }

    // Axes directeurs (devant/derrière, gauche/droite)
    final paintAxis = Paint()
      ..color = outlineColor.withValues(alpha: 0.4)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(center.dx, center.dy - maxRadius), Offset(center.dx, center.dy + maxRadius), paintAxis);
    canvas.drawLine(Offset(center.dx - maxRadius, center.dy), Offset(center.dx + maxRadius, center.dy), paintAxis);

    // 2. Dessiner les wedges des bins
    final bins = scanData['bins'] as List<dynamic>?;
    final n = scanData['n'] as int? ?? 36;
    if (bins == null || bins.isEmpty) return;

    final sweepAngle = (2 * math.pi) / n;

    for (int i = 0; i < bins.length; i++) {
      final val = bins[i];
      if (val == null) continue;

      final dist = (val as num).toDouble();
      // Distance max = 3m
      final clampedDist = dist.clamp(0.0, 3.0);
      final wedgeRadius = (clampedDist / 3.0) * maxRadius;

      // Couleur : rouge si < 0.5m, sinon couleur primaire translucide
      final color = dist < 0.5 ? Colors.red.withValues(alpha: 0.8) : primaryColor.withValues(alpha: 0.5);
      final paintWedge = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      // Calcul de l'angle central du bin (fonction pure depuis lidar_geometry)
      final centerAngle = binToCanvasAngle(i, n);
      final startAngle = centerAngle - (sweepAngle / 2);

      final rect = Rect.fromCircle(center: center, radius: wedgeRadius);
      canvas.drawArc(rect, startAngle, sweepAngle, true, paintWedge);
    }

    // 3. Robot au centre
    final paintRobot = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 6.0, paintRobot);

    // Indicateur "devant" (haut)
    final paintFront = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(center.dx, center.dy - 3), 2.0, paintFront);
  }

  @override
  bool shouldRepaint(covariant _LidarPainter oldDelegate) {
    return oldDelegate.scanData != scanData;
  }
}
