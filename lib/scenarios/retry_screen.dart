import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lab_api.dart';
import '../ui/widgets.dart';
import 'controllers.dart';

class RetryScreen extends ConsumerStatefulWidget {
  const RetryScreen({super.key});

  @override
  ConsumerState<RetryScreen> createState() => _RetryScreenState();
}

class _RetryScreenState extends ConsumerState<RetryScreen> {
  int _lost = 3;
  int _baseMs = 300;
  bool _reuseKey = true;
  int _launchedAttempts = 4;
  bool _launchedReuse = true;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(retryProvider);
    final count = state.finalCount;
    final expected = _launchedReuse ? 1 : _launchedAttempts;

    return ScenarioPage(
      title: 'Reintentos en una red inestable',
      description:
          'Un único "guardar entreno" en una red que se corta. El servidor procesa cada '
          'intento, pero las primeras respuestas se pierden por el camino, así que el '
          'cliente reintenta con backoff exponencial y jitter. Con la misma '
          'Idempotency-Key el resultado es 1 entreno. Desactiva "reutilizar la clave" '
          'para ver qué haría un cliente ingenuo.',
      proves: 'reintentos seguros gracias a la idempotencia (ADR-0012, ADR-0022)',
      state: state,
      controls: [
        ParamSlider(
          label: 'Respuestas perdidas',
          value: _lost,
          min: 0,
          max: 5,
          onChanged: state.running ? null : (v) => setState(() => _lost = v),
        ),
        ParamSlider(
          label: 'Espera base del backoff',
          value: _baseMs,
          min: 100,
          max: 1000,
          step: 100,
          unit: ' ms',
          onChanged: state.running ? null : (v) => setState(() => _baseMs = v),
        ),
        SizedBox(
          width: 280,
          child: SwitchListTile(
            title: const Text('Reutilizar la clave'),
            subtitle: Text(
              _reuseKey ? 'cliente correcto' : 'cliente ingenuo: clave nueva por intento',
            ),
            value: _reuseKey,
            onChanged: state.running ? null : (v) => setState(() => _reuseKey = v),
          ),
        ),
      ],
      onRun: () {
        setState(() {
          _launchedAttempts = _lost + 1;
          _launchedReuse = _reuseKey;
        });
        ref
            .read(retryProvider.notifier)
            .run(
              RetryParams(
                lostResponses: _lost,
                baseDelay: Duration(milliseconds: _baseMs),
                reuseKey: _reuseKey,
              ),
            );
      },
      results: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (count != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Verdict(
                label: 'Entrenos en la base de datos',
                value: '$count',
                good: count == 1,
                caption: _launchedReuse
                    ? '$_launchedAttempts intentos con la misma clave'
                    : '$_launchedAttempts intentos con claves distintas: cada uno crea su entreno (se esperan $expected)',
              ),
            ),
          for (final (i, probe) in state.probes.indexed) ...[
            if (i > 0 && i - 1 < state.waits.length) _Wait(duration: state.waits[i - 1]),
            _Attempt(probe: probe),
          ],
          if (state.running && state.waits.length >= state.probes.length && state.probes.isNotEmpty)
            _Wait(duration: state.waits.last, pending: true),
        ],
      ),
    );
  }
}

class _Attempt extends StatelessWidget {
  const _Attempt({required this.probe});

  final Probe probe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lost = probe.label == RetryController.lost;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor(probe),
          foregroundColor: Colors.black,
          child: Text('${probe.index + 1}'),
        ),
        title: Text(
          'Intento ${probe.index + 1} · el servidor respondió ${statusText(probe)}'
          '${probe.replayed ? ' (respuesta guardada)' : ''}',
        ),
        subtitle: Text('${probe.latencyMs} ms en t=${probe.startMs} ms'),
        trailing: Chip(
          avatar: Icon(lost ? LucideIcons.wifiOff : LucideIcons.check, size: 18),
          label: Text(lost ? 'respuesta perdida' : 'respuesta recibida'),
          backgroundColor: lost ? theme.colorScheme.errorContainer : null,
        ),
      ),
    );
  }
}

class _Wait extends StatelessWidget {
  const _Wait({required this.duration, this.pending = false});

  final Duration duration;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 28),
      child: Row(
        children: [
          Container(width: 2, height: 40, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 16),
          Icon(LucideIcons.hourglass, size: 16, color: Theme.of(context).colorScheme.outline),
          const SizedBox(width: 6),
          Text('${pending ? 'esperando' : 'espera'} ${duration.inMilliseconds} ms (backoff)'),
        ],
      ),
    );
  }
}
