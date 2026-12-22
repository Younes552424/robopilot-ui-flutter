import 'dart:async';
import 'dart:math' as math;

/// Générateur de faux scans LiDAR pour la simulation locale (Mode Simulation).
/// Ne touche à aucune logique de commande.
class SimulatedLidar {
  final _controller = StreamController<Map<String, dynamic>>.broadcast();
  Timer? _timer;
  bool _isRunning = false;

  Stream<Map<String, dynamic>> get scanStream => _controller.stream;

  void start() {
    if (_isRunning) return;
    _isRunning = true;

    double obstacleAngle = 0.0;

    _timer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (!_isRunning) return;

      obstacleAngle += 0.1;
      final n = 36;
      final List<double?> bins = List.filled(n, null);

      // Générer des obstacles simulés autour du robot (distance 0.3m à 3.0m)
      for (int i = 0; i < n; i++) {
        final angle = i * (2 * math.pi / n);
        // Un obstacle mobile qui oscille
        final dist = 1.5 + 1.2 * math.sin(angle * 2 + obstacleAngle);
        if (dist <= 3.0) {
          bins[i] = double.parse(dist.toStringAsFixed(2));
        } else {
          bins[i] = 3.0;
        }
      }

      // Ajouter un obstacle proche fixe ou semi-proche sur l'avant (bin 0) pour tester l'alerte
      final frontDist = 0.4 + 0.3 * math.cos(obstacleAngle);
      bins[0] = double.parse(frontDist.toStringAsFixed(2));

      final blocked = frontDist < 0.5;

      final scanData = {
        'n': n,
        'bins': bins,
        'front': bins[0],
        'blocked': blocked,
        'stopped': false,
      };

      _controller.add(scanData);
    });
  }

  void stop() {
    _isRunning = false;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }
}
