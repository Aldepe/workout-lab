import 'dart:math';

/// Nearest-rank percentile: always one of the observed values, never an
/// interpolation between two of them. [sorted] must be ascending.
int percentile(List<int> sorted, double p) {
  if (sorted.isEmpty) throw ArgumentError('No samples');
  final rank = (p / 100 * sorted.length).ceil().clamp(1, sorted.length);
  return sorted[rank - 1];
}

class LatencySummary {
  const LatencySummary({required this.n, required this.p50, required this.p95, required this.max});

  factory LatencySummary.of(Iterable<int> latencies) {
    final sorted = latencies.toList()..sort();
    return LatencySummary(
      n: sorted.length,
      p50: percentile(sorted, 50),
      p95: percentile(sorted, 95),
      max: sorted.last,
    );
  }

  final int n;
  final int p50;
  final int p95;
  final int max;
}

/// Exponential backoff with jitter: base·2^(attempt-1) plus up to half a base
/// at random, so clients that failed together do not retry together.
Duration backoff(int attempt, Duration base, {Random? random}) {
  assert(attempt >= 1);
  final exponential = base.inMilliseconds * (1 << (attempt - 1));
  final jitter = (random ?? Random()).nextInt(max(1, base.inMilliseconds ~/ 2));
  return Duration(milliseconds: exponential + jitter);
}
