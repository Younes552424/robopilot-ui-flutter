import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:robopilot_ui/services/simulated_lidar.dart';

void main() {
  test('SimulatedLidar emits scan data', () async {
    final lidar = SimulatedLidar();
    final completer = Completer<Map<String, dynamic>>();

    lidar.scanStream.listen((data) {
      if (!completer.isCompleted) {
        completer.complete(data);
      }
    });

    lidar.start();
    final data = await completer.future;

    expect(data.containsKey('bins'), isTrue);
    expect(data.containsKey('front'), isTrue);
    expect(data['bins'] is List, isTrue);
    expect((data['bins'] as List).length, 36);

    lidar.dispose();
  });

  test('SimulatedLidar stops emitting after stop()', () async {
    final lidar = SimulatedLidar();
    int count = 0;
    lidar.scanStream.listen((_) => count++);

    lidar.start();
    await Future.delayed(const Duration(milliseconds: 500));
    lidar.stop();
    final countAfterStop = count;
    await Future.delayed(const Duration(milliseconds: 500));

    expect(count, greaterThan(0));
    expect(countAfterStop, equals(count)); // count should not have changed
    lidar.dispose();
  });
}
