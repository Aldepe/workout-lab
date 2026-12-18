import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:workout_lab/core/metrics.dart';

void main() {
  test('nearest-rank percentile returns an observed value', () {
    final sorted = [for (var i = 1; i <= 20; i++) i * 10];

    expect(percentile(sorted, 50), 100);
    expect(percentile(sorted, 95), 190);
    expect(percentile(sorted, 100), 200);
    expect(percentile([42], 95), 42);
  });

  test('summary of unsorted latencies', () {
    final summary = LatencySummary.of([30, 10, 20, 50, 40]);

    expect(summary.n, 5);
    expect(summary.p50, 30);
    expect(summary.p95, 50);
    expect(summary.max, 50);
  });

  test('backoff doubles per attempt and adds bounded jitter', () {
    const base = Duration(milliseconds: 100);
    final random = Random(7);
    for (var attempt = 1; attempt <= 5; attempt++) {
      final wait = backoff(attempt, base, random: random).inMilliseconds;
      final floor = 100 * (1 << (attempt - 1));
      expect(wait, inInclusiveRange(floor, floor + 49));
    }
  });
}
