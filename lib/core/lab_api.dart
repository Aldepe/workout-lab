import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// One measured HTTP call. The lab shows what the API really answered: status,
/// latency and the headers each protection uses. Nothing is simulated.
class Probe {
  const Probe({
    required this.index,
    required this.startMs,
    required this.latencyMs,
    this.status,
    this.retryAfter,
    this.cache,
    this.replayed = false,
    this.error,
    this.label,
  });

  final int index;

  /// Milliseconds since the scenario started.
  final int startMs;
  final int latencyMs;

  /// Null when the request never got an HTTP answer (network error).
  final int? status;
  final String? retryAfter;

  /// Value of `X-Cache` (HIT / MISS) on stats endpoints.
  final String? cache;

  /// `Idempotent-Replayed: true`: the API returned the stored response.
  final bool replayed;
  final String? error;

  /// Scenario-specific tag, e.g. the cache phase or a lost retry.
  final String? label;

  bool get ok => status != null && status! >= 200 && status! < 300;
}

class LabException implements Exception {
  const LabException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Plain Dio for the lab: no auth interceptor and no automatic retries, because
/// retrying is exactly what the lab wants to show and control. Every status is
/// data, never an exception.
Dio createLabDio() => Dio(
  BaseOptions(
    baseUrl: Uri.base.resolve('/api/').toString(),
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 15),
    validateStatus: (_) => true,
  ),
);

/// A throwaway user per scenario run (ADR-0022): each run starts with a fresh
/// rate-limit window and an empty database, so results are reproducible.
class LabApi {
  LabApi(this._dio, this._token, this.email);

  final Dio _dio;
  final String _token;
  final String email;

  static Future<LabApi> signUp(Dio dio) async {
    final id = const Uuid().v4();
    final email = 'lab-${id.substring(0, 8)}@lab.example.com';
    final password = 'Lab-$id';
    final credentials = {'email': email, 'password': password};

    final register = await dio.post<Object?>('auth/register/', data: credentials);
    _ensure(register, 201, 'registro');
    final login = await dio.post<Object?>('auth/token/', data: credentials);
    _ensure(login, 200, 'login');

    final access = (login.data! as Map<String, dynamic>)['access'] as String;
    return LabApi(dio, access, email);
  }

  static void _ensure(Response<Object?> response, int expected, String step) {
    if (response.statusCode == expected) return;
    if (response.statusCode == 429) {
      final wait = response.headers.value('retry-after') ?? '60';
      throw LabException(
        'La API ha limitado el $step del usuario efímero (429). El límite de '
        'autenticación es por IP: espera $wait s y vuelve a lanzar el escenario.',
      );
    }
    throw LabException('Ha fallado el $step del usuario efímero: HTTP ${response.statusCode}.');
  }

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
    final start = clock.elapsedMilliseconds;
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method, headers: {'Authorization': 'Bearer $_token', ...?headers}),
      );
      return Probe(
        index: index,
        startMs: start,
        latencyMs: clock.elapsedMilliseconds - start,
        status: response.statusCode,
        retryAfter: response.headers.value('retry-after'),
        cache: response.headers.value('x-cache'),
        replayed: response.headers.value('idempotent-replayed') == 'true',
        label: label,
      );
    } on DioException catch (e) {
      return Probe(
        index: index,
        startMs: start,
        latencyMs: clock.elapsedMilliseconds - start,
        error: e.message ?? e.type.name,
        label: label,
      );
    }
  }

  /// Workouts stored for this user. The user is brand new, so the first page
  /// is enough: scenarios create at most a handful.
  Future<int> workoutCount() async {
    final response = await _dio.get<Object?>(
      'workouts/',
      options: Options(headers: {'Authorization': 'Bearer $_token'}),
    );
    if (response.statusCode != 200) {
      throw LabException('No se pudo contar los entrenos: HTTP ${response.statusCode}.');
    }
    return ((response.data! as Map<String, dynamic>)['results'] as List).length;
  }
}

/// Identical body for every attempt of one logical write: the API rejects a
/// reused Idempotency-Key with a different body (422).
Map<String, Object?> sampleWorkout() => {
  'workout_type': 'strength',
  'performed_at': DateTime.now().toUtc().toIso8601String(),
  'duration_minutes': 45,
  'notes': 'Creado por workout-lab',
  'exercises': [
    {'name': 'Sentadilla', 'sets': 5, 'reps': 5, 'weight_kg': '100.00'},
  ],
};

final labDioProvider = Provider<Dio>((ref) => createLabDio());

/// Overridable in tests with a fake API.
final labSignUpProvider = Provider<Future<LabApi> Function()>(
  (ref) =>
      () => LabApi.signUp(ref.read(labDioProvider)),
);
