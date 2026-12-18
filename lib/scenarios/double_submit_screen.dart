import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../ui/widgets.dart';
import 'controllers.dart';

class DoubleSubmitScreen extends ConsumerStatefulWidget {
  const DoubleSubmitScreen({super.key});

  @override
  ConsumerState<DoubleSubmitScreen> createState() => _DoubleSubmitScreenState();
}

class _DoubleSubmitScreenState extends ConsumerState<DoubleSubmitScreen> {
  int _requests = 8;
  int _launched = 8;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doubleSubmitProvider);
    final count = state.finalCount;

    return ScenarioPage(
      title: 'Doble envío',
      description:
          'Envía N POST idénticos con la misma Idempotency-Key en el mismo instante, '
          'como un doble toque o un cliente que reintenta demasiado pronto. Uno crea el '
          'entreno; los demás reciben 409 si el primero sigue en curso o la respuesta '
          'guardada (↺) si ya terminó.',
      proves: 'idempotencia con lock en Redis + UNIQUE en PostgreSQL (ADR-0002, ADR-0012)',
      state: state,
      controls: [
        ParamSlider(
          label: 'POST simultáneos',
          value: _requests,
          min: 2,
          max: 10,
          onChanged: state.running ? null : (v) => setState(() => _requests = v),
        ),
      ],
      onRun: () {
        setState(() => _launched = _requests);
        ref.read(doubleSubmitProvider.notifier).run(_requests);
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
                caption: '$_launched envíos con la misma clave',
              ),
            ),
          SummaryBar(probes: state.probes),
          const SizedBox(height: 20),
          const Legend(
            items: [
              (LabColors.ok, '201 creado'),
              (LabColors.replay, '201 ↺ respuesta guardada'),
              (LabColors.inFlight, '409 el primero sigue en curso'),
              (LabColors.limited, '429 límite de escritura'),
            ],
          ),
          const SizedBox(height: 12),
          ProbeGrid(total: _launched, probes: state.probes),
        ],
      ),
    );
  }
}
