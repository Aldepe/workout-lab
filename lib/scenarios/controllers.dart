import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/lab_api.dart';
import '../core/metrics.dart';
import '../core/scenario.dart';

// --- Burst: atomic throttle (ADR-0013) ---------------------------------------

/// N reads fired at once. With a limit L, exactly L must pass and the rest get
/// 429: an atomic counter neither lets extra requests through nor blocks early.
class BurstController extends ScenarioController<int> {
  @override
  Future<void> execute(LabApi api, Stopwatch clock, int requests) async {
    await Future.wait([
      for (var i = 0; i < requests; i++) api.probe(i, clock, 'GET', 'workouts/').then(record),
    ]);
  }
}

final burstProvider = NotifierProvider<BurstController, ScenarioState>(BurstController.new);

// --- Double submit: idempotency (ADR-0002, ADR-0012) -------------------------

/// N identical POSTs with the same Idempotency-Key at the same instant. Exactly
/// one creates the workout; the rest get 409 (still in flight) or the replay.
class DoubleSubmitController extends ScenarioController<int> {
  @override
  Future<void> execute(LabApi api, Stopwatch clock, int requests) async {
    final key = const Uuid().v4();
    final body = sampleWorkout();
    await Future.wait([
      for (var i = 0; i < requests; i++)
        api
            .probe(i, clock, 'POST', 'workouts/', data: body, headers: {'Idempotency-Key': key})
            .then(record),
    ]);
    state = state.copyWith(finalCount: await api.workoutCount());
  }
}

final doubleSubmitProvider = NotifierProvider<DoubleSubmitController, ScenarioState>(
  DoubleSubmitController.new,
);

// --- Cache: cache-aside + Celery warm-up (ADR-0006, ADR-0014) ----------------

class CacheParams {
  const CacheParams({required this.reads, required this.settle});

  /// Reads before and after the write.
  final int reads;

  /// Pause after the write, so the Celery warm-up can land.
  final Duration settle;
}

/// Sequential reads of the weekly stats, a write, and the same reads again.
/// First read: MISS. Then HIT. After the write the worker has already
/// recomputed the stats, so the first read is a HIT too.
class CacheController extends ScenarioController<CacheParams> {
  static const before = 'antes';
  static const write = 'escritura';
  static const after = 'después';

  @override
  Future<void> execute(LabApi api, Stopwatch clock, CacheParams params) async {
    var index = 0;
    for (var i = 0; i < params.reads; i++) {
      record(await api.probe(index++, clock, 'GET', 'stats/weekly/', label: before));
    }
    record(
      await api.probe(
        index++,
        clock,
        'POST',
        'workouts/',
        data: sampleWorkout(),
        headers: {'Idempotency-Key': const Uuid().v4()},
        label: write,
      ),
    );
    await Future<void>.delayed(params.settle);
    for (var i = 0; i < params.reads; i++) {
      record(await api.probe(index++, clock, 'GET', 'stats/weekly/', label: after));
    }
  }
}

final cacheProvider = NotifierProvider<CacheController, ScenarioState>(CacheController.new);

// --- Retries: safe retries thanks to idempotency -----------------------------

class RetryParams {
  const RetryParams({required this.lostResponses, required this.baseDelay, required this.reuseKey});

  /// Attempts whose response the "phone" never receives.
  final int lostResponses;
  final Duration baseDelay;

  /// Off = a naive client that creates a new key per attempt.
  final bool reuseKey;
}

/// One logical write over a flaky network. The server processes every attempt,
/// but the first responses are lost on the way back (ADR-0022), so the client
/// retries with exponential backoff. With the same key the result is one
/// workout; with a new key per attempt, one per attempt.
class RetryController extends ScenarioController<RetryParams> {
  static const lost = 'perdida';
  static const received = 'recibida';

  RetryController({Random? random}) : _random = random ?? Random();

  final Random _random;

  @override
  Future<void> execute(LabApi api, Stopwatch clock, RetryParams params) async {
    final body = sampleWorkout();
    var key = const Uuid().v4();
    for (var attempt = 0; attempt <= params.lostResponses; attempt++) {
      if (attempt > 0) {
        final wait = backoff(attempt, params.baseDelay, random: _random);
        state = state.copyWith(waits: [...state.waits, wait]);
        await Future<void>.delayed(wait);
        if (!params.reuseKey) key = const Uuid().v4();
      }
      final isLast = attempt == params.lostResponses;
      record(
        await api.probe(
          attempt,
          clock,
          'POST',
          'workouts/',
          data: body,
          headers: {'Idempotency-Key': key},
          label: isLast ? received : lost,
        ),
      );
    }
    state = state.copyWith(finalCount: await api.workoutCount());
  }
}

final retryProvider = NotifierProvider<RetryController, ScenarioState>(RetryController.new);
