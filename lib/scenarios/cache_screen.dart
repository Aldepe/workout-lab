import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/lab_api.dart';
import '../core/metrics.dart';
import '../ui/motion.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'controllers.dart';

class CacheScreen extends ConsumerStatefulWidget {
  const CacheScreen({super.key});

  @override
  ConsumerState<CacheScreen> createState() => _CacheScreenState();
}

class _CacheScreenState extends ConsumerState<CacheScreen> {
  int _reads = 6;
  int _settleMs = 500;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cacheProvider);
    final reads = state.probes.where((p) => p.label != CacheController.write).toList();
    final hits = reads.where((p) => p.cache == 'HIT').toList();
    final misses = reads.where((p) => p.cache == 'MISS').toList();
    final afterWrite = reads.where((p) => p.label == CacheController.after).firstOrNull;

    return ScenarioPage(
      title: 'Caché de estadísticas',
      description:
          'Lee las estadísticas semanales varias veces, registra un entreno y vuelve a '
          'leer. La primera lectura se calcula en PostgreSQL (MISS) y las siguientes salen '
          'de Redis (HIT). Al escribir, la API invalida la caché y un worker de Celery la '
          'recalcula enseguida, así que la primera lectura tras la escritura ya es HIT.',
      proves: 'cache-aside por usuario + precalentado con Celery (ADR-0006, ADR-0014)',
      state: state,
      controls: [
        ParamSlider(
          label: 'Lecturas antes y después',
          value: _reads,
          min: 2,
          max: 9,
          onChanged: state.running ? null : (v) => setState(() => _reads = v),
        ),
        ParamSlider(
          label: 'Pausa tras escribir',
          value: _settleMs,
          min: 0,
          max: 2000,
          step: 100,
          unit: ' ms',
          onChanged: state.running ? null : (v) => setState(() => _settleMs = v),
        ),
      ],
      onRun: () => ref
          .read(cacheProvider.notifier)
          .run(
            CacheParams(
              reads: _reads,
              settle: Duration(milliseconds: _settleMs),
            ),
          ),
      results: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!state.running && afterWrite != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Verdict(
                label: 'Primera lectura tras escribir',
                value: afterWrite.cache ?? '—',
                good: afterWrite.cache == 'HIT',
                caption: afterWrite.cache == 'HIT'
                    ? 'El worker recalculó la caché antes de que la pidieras.'
                    : 'El worker aún no había terminado: prueba con más pausa.',
              ),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (misses.isNotEmpty) _latency('MISS', misses, LabColors.miss),
              if (hits.isNotEmpty) _latency('HIT', hits, LabColors.hit),
              if (misses.isNotEmpty && hits.isNotEmpty)
                MetricTile(label: 'MISS / HIT (p50)', value: '×${_ratio(misses, hits)}'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'El usuario es nuevo y tiene muy pocos datos, así que calcular es barato y la '
            'diferencia es modesta. Con meses de historial el MISS crece con los datos; el HIT no.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          const Legend(
            items: [
              (LabColors.miss, 'MISS: calculado en PostgreSQL'),
              (LabColors.hit, 'HIT: servido desde Redis'),
              (LabColors.network, 'POST que escribe un entreno'),
            ],
          ),
          const SizedBox(height: 16),
          if (state.probes.isNotEmpty)
            SizedBox(height: 300, child: _LatencyChart(probes: state.probes)),
        ],
      ),
    );
  }

  Widget _latency(String label, List<Probe> probes, Color color) {
    final summary = LatencySummary.of(probes.map((p) => p.latencyMs));
    return MetricTile(
      label: '$label p50 (n=${summary.n})',
      value: '${summary.p50} ms',
      color: color,
    );
  }

  String _ratio(List<Probe> misses, List<Probe> hits) {
    final miss = LatencySummary.of(misses.map((p) => p.latencyMs)).p50;
    final hit = LatencySummary.of(hits.map((p) => p.latencyMs)).p50;
    return (miss / (hit == 0 ? 1 : hit)).toStringAsFixed(1);
  }
}

class _LatencyChart extends StatelessWidget {
  const _LatencyChart({required this.probes});

  final List<Probe> probes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxLatency = probes.map((p) => p.latencyMs).reduce((a, b) => a > b ? a : b);
    return BarChart(
      duration: Motion.base,
      curve: Motion.rise,
      BarChartData(
        maxY: maxLatency * 1.2 + 1,
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(color: Tokens.surfaceHigh, strokeWidth: 1),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Tokens.surfaceHighest,
            getTooltipItem: (group, _, rod, _) {
              final p = probes[group.x];
              return BarTooltipItem(
                '${p.label} · ${p.cache ?? 'POST ${p.status}'}\n${p.latencyMs} ms',
                const TextStyle(color: Colors.white),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            axisNameWidget: const Text('ms'),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              // Skip the off-grid label at the top (maxY has headroom), it overlaps.
              getTitlesWidget: (value, meta) =>
                  value == meta.max && value % meta.appliedInterval != 0
                  ? const SizedBox.shrink()
                  : SideTitleWidget(meta: meta, child: Text(meta.formattedValue)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final p = probes[value.toInt()];
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    p.label == CacheController.write ? 'POST' : (p.cache ?? '?'),
                    style: theme.textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (final (i, p) in probes.indexed)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: p.latencyMs.toDouble(),
                  width: 26,
                  borderRadius: BorderRadius.circular(13),
                  color: switch (p.cache) {
                    'HIT' => LabColors.hit,
                    'MISS' => LabColors.miss,
                    _ => LabColors.network,
                  },
                ),
              ],
            ),
        ],
      ),
    );
  }
}
