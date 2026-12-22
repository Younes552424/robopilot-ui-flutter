import 'package:flutter_test/flutter_test.dart';
import 'dart:math' as math;
import 'package:robopilot_ui/services/lidar_geometry.dart'; // adjust path? We need relative import from test location. Usually test files can import via package:

void main() {
  group('binToCanvasAngle', () {
    const totalBins = 36;
    test('bin 0 is up (-pi/2)', () {
      final angle = binToCanvasAngle(0, totalBins);
      expect(angle, closeTo(-math.pi / 2, 1e-6));
    });
    test('bin 9 is left (-pi)', () {
      final angle = binToCanvasAngle(9, totalBins);
      expect(angle, closeTo(-math.pi, 1e-6));
    });
    test('bin 18 is bottom (-3pi/2)', () {
      final angle = binToCanvasAngle(18, totalBins);
      expect(angle, closeTo(-3 * math.pi / 2, 1e-6));
    });
    test('bin 27 is right (0 or -2pi)', () {
      final angle = binToCanvasAngle(27, totalBins);
      // -2pi is equivalent to 0 rad; we test approach 0.
      expect(angle, closeTo(-2 * math.pi, 1e-6));
    });
  });
}
