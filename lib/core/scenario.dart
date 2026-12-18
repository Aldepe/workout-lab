import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'lab_api.dart';

class ScenarioState {
  const ScenarioState({
    this.running = false,
    this.probes = const [],
    this.error,
    this.user,
    this.finalCount,
    this.waits = const [],
  });

  final bool running;
  final List<Probe> probes;
  final String? error;

  /// Email of the throwaway user this run used.
  final String? user;

  /// Workouts in the database after the run, for write scenarios.
  final int? finalCount;

  /// Backoff waits before each retry, in order.
  final List<Duration> waits;

  bool get hasRun => user != null || error != null;

  ScenarioState copyWith({
    bool? running,
    List<Probe>? probes,
    String? error,
    String? user,
    int? finalCount,
    List<Duration>? waits,
  }) => ScenarioState(
    running: running ?? this.running,
    probes: probes ?? this.probes,
    error: error ?? this.error,
    user: user ?? this.user,
    finalCount: finalCount ?? this.finalCount,
    waits: waits ?? this.waits,
  );
}

/// Shared run loop: fresh user, a clock, and the scenario's own steps. Results
/// are published probe by probe, so the screen fills in live.
abstract class ScenarioController<P> extends Notifier<ScenarioState> {
  @override
  ScenarioState build() => const ScenarioState();

  Future<void> run(P params) async {
    if (state.running) return;
    state = const ScenarioState(running: true);
    try {
      final api = await ref.read(labSignUpProvider)();
      state = state.copyWith(user: api.email);
      await execute(api, Stopwatch()..start(), params);
    } on LabException catch (e) {
      state = state.copyWith(error: e.message);
    } catch (e) {
      state = state.copyWith(error: 'No se pudo hablar con la API: $e');
    } finally {
      state = state.copyWith(running: false);
    }
  }

  Future<void> execute(LabApi api, Stopwatch clock, P params);

  void record(Probe probe) => state = state.copyWith(probes: [...state.probes, probe]);
}
