import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ui/widgets.dart';
import 'controllers.dart';

class BurstScreen extends ConsumerStatefulWidget {
  const BurstScreen({super.key});

  @override
  ConsumerState<BurstScreen> createState() => _BurstScreenState();
}

class _BurstScreenState extends ConsumerState<BurstScreen> {
  int _requests = 30;
  int _launched = 30;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(burstProvider);
    final passed = state.probes.where((p) => p.ok).length;
    final limited = state.probes.where((p) => p.status == 429).toList();

    return ScenarioPage(
      title: 'Ráfaga de lecturas',
      description:
          'Lanza N lecturas a la vez con un usuario recién creado. Con un límite L por '
          'minuto deben pasar exactamente L y el resto recibir 429 con Retry-After. '
          'En modo lab el límite de lectura es 20/min.',
      proves: 'throttle atómico en Redis (ADR-0013)',
      state: state,
      controls: [
        ParamSlider(
          label: 'Peticiones simultáneas',
          value: _requests,
          min: 5,
          max: 60,
          onChanged: state.running ? null : (v) => setState(() => _requests = v),
        ),
      ],
      onRun: () {
        setState(() => _launched = _requests);
        ref.read(burstProvider.notifier).run(_requests);
      },
      results: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!state.running && state.probes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Verdict(
                label: 'Pasaron / bloqueadas',
                value: '$passed / ${limited.length}',
                good: state.probes.every((p) => p.ok || p.status == 429),
                caption: limited.isEmpty
                    ? 'Ninguna bloqueada: N no supera el límite restante.'
                    : 'Retry-After: ${limited.first.retryAfter ?? '?'} s hasta que se abra la ventana',
              ),
            ),
          SummaryBar(probes: state.probes),
          const SizedBox(height: 20),
          const Legend(
            items: [
              (LabColors.ok, '200 servida'),
              (LabColors.limited, '429 limitada'),
              (LabColors.pending, 'en vuelo'),
            ],
          ),
          const SizedBox(height: 12),
          ProbeGrid(total: _launched, probes: state.probes),
          const SizedBox(height: 16),
          Text(
            'El navegador abre unas 6 conexiones por host y encola el resto (ADR-0018). '
            'La concurrencia real con hilos la cubren los tests del backend.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
