import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_lab/core/lab_api.dart';
import 'package:workout_lab/scenarios/controllers.dart';

/// In-memory stand-in for the API: a read limit and idempotent creates keyed
/// by Idempotency-Key, like the real server.
class FakeApi extends Fake implements LabApi {
  FakeApi({this.readLimit = 1000});

  final int readLimit;
  final createdKeys = <String>{};
  var reads = 0;

  @override
  String get email => 'lab-test@lab.example.com';

  @override
  Future<Probe> probe(
    int index,
    Stopwatch clock,
    String method,
    String path, {
    Object? data,
    Map<String, Object?>? query,
    Map<String, Object?>? headers,
    String? label,
  }) async {
    if (method == 'GET') {
      reads++;
      final allowed = reads <= readLimit;
      return Probe(
        index: index,
        startMs: 0,
        latencyMs: 1,
        status: allowed ? 200 : 429,
        retryAfter: allowed ? null : '60',
        label: label,
      );
    }
    final key = headers!['Idempotency-Key']! as String;
    final replayed = !createdKeys.add(key);
    return Probe(
      index: index,
      startMs: 0,
      latencyMs: 1,
      status: 201,
      replayed: replayed,
      label: label,
    );
  }

  @override
  Future<int> workoutCount() async => createdKeys.length;
}

ProviderContainer containerWith(Future<LabApi> Function() signUp) {
  final container = ProviderContainer(overrides: [labSignUpProvider.overrideWithValue(signUp)]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('burst records every probe and lets exactly the limit through', () async {
    final container = containerWith(() async => FakeApi(readLimit: 3));

    await container.read(burstProvider.notifier).run(10);

    final state = container.read(burstProvider);
    expect(state.running, isFalse);
    expect(state.probes, hasLength(10));
    expect(state.probes.where((p) => p.status == 200), hasLength(3));
    expect(state.probes.where((p) => p.status == 429), hasLength(7));
  });

  test('double submit with one key stores one workout', () async {
    final container = containerWith(() async => FakeApi());

    await container.read(doubleSubmitProvider.notifier).run(6);

    final state = container.read(doubleSubmitProvider);
    expect(state.finalCount, 1);
    expect(state.probes.where((p) => p.replayed), hasLength(5));
  });

  test(
    'retries reusing the key create one workout; a naive client creates one per attempt',
    () async {
      const params = (lost: 3, base: Duration(milliseconds: 1));

      final good = containerWith(() async => FakeApi());
      await good
          .read(retryProvider.notifier)
          .run(RetryParams(lostResponses: params.lost, baseDelay: params.base, reuseKey: true));
      final goodState = good.read(retryProvider);
      expect(goodState.probes, hasLength(4));
      expect(goodState.waits, hasLength(3));
      expect(goodState.probes.last.label, RetryController.received);
      expect(goodState.finalCount, 1);

      final naive = containerWith(() async => FakeApi());
      await naive
          .read(retryProvider.notifier)
          .run(RetryParams(lostResponses: params.lost, baseDelay: params.base, reuseKey: false));
      expect(naive.read(retryProvider).finalCount, 4);
    },
  );

  test('a failed sign-up is reported and the run stops', () async {
    final container = containerWith(() async => throw const LabException('429 en el registro'));

    await container.read(burstProvider.notifier).run(5);

    final state = container.read(burstProvider);
    expect(state.running, isFalse);
    expect(state.error, '429 en el registro');
    expect(state.probes, isEmpty);
  });
}
