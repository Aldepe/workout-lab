import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/lab_api.dart';
import '../core/metrics.dart';
import '../core/scenario.dart';
import 'motion.dart';
import 'theme.dart';

/// Status colors on top of the shared palette (ADR-0023): blue keeps meaning
/// "served from storage" (cache HIT, idempotent replay), like the accent.
abstract final class LabColors {
  static const ok = Tokens.success;
  static const replay = Tokens.accentLight;
  static const inFlight = Tokens.warning;
  static const limited = Tokens.danger;
  static const other = Color(0xFFA855F7);
  static const network = Tokens.textMuted;
  static const pending = Tokens.surfaceHigh;
  static const hit = Tokens.accentLight;
  static const miss = Tokens.warning;
}

Color statusColor(Probe p) {
  if (p.status == null) return LabColors.network;
  if (p.replayed) return LabColors.replay;
  if (p.ok) return LabColors.ok;
  if (p.status == 429) return LabColors.limited;
  if (p.status == 409) return LabColors.inFlight;
  return LabColors.other;
}

String statusText(Probe p) => switch (p) {
  Probe(status: null) => 'red',
  Probe(replayed: true) => '${p.status} ↺',
  _ => '${p.status}',
};

/// Common frame: what the scenario proves, its parameters, and its results.
class ScenarioPage extends StatelessWidget {
  const ScenarioPage({
    super.key,
    required this.title,
    required this.description,
    required this.proves,
    required this.controls,
    required this.state,
    required this.onRun,
    required this.results,
  });

  final String title;
  final String description;
  final String proves;
  final List<Widget> controls;
  final ScenarioState state;
  final VoidCallback onRun;
  final Widget results;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Text(description, style: theme.textTheme.bodyLarge),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Chip(
            avatar: const Icon(LucideIcons.badgeCheck, size: 18),
            label: Text('Demuestra: $proves'),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 32,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...controls,
                Pressable(
                  child: FilledButton.icon(
                    onPressed: state.running ? null : onRun,
                    icon: state.running
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.play),
                    label: Text(state.running ? 'Ejecutando…' : 'Ejecutar'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (state.user != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Usuario efímero de esta ejecución: ${state.user}',
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Material(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  state.error!,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
              ),
            ),
          ),
        const SizedBox(height: 24),
        // Keyed by run (each run has its own user) so every run rises in again.
        if (state.hasRun) Rise(key: ValueKey(state.user), child: results),
      ],
    );
  }
}

class ParamSlider extends StatelessWidget {
  const ParamSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
    this.unit = '',
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final String unit;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: $value$unit'),
          Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: (max - min) ~/ step,
            label: '$value$unit',
            onChanged: onChanged == null ? null : (v) => onChanged!(v.round()),
          ),
        ],
      ),
    );
  }
}

/// Latency percentiles plus a count per status code.
class SummaryBar extends StatelessWidget {
  const SummaryBar({super.key, required this.probes, this.title});

  final List<Probe> probes;
  final String? title;

  @override
  Widget build(BuildContext context) {
    if (probes.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final latency = LatencySummary.of(probes.map((p) => p.latencyMs));
    final byStatus = <String, (int, Color)>{};
    for (final p in probes) {
      final key = statusText(p);
      final current = byStatus[key];
      byStatus[key] = ((current?.$1 ?? 0) + 1, statusColor(p));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) Text(title!, style: theme.textTheme.titleMedium),
        if (title != null) const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            MetricTile(label: 'peticiones', value: '${latency.n}'),
            MetricTile(label: 'p50', value: '${latency.p50} ms'),
            MetricTile(label: 'p95', value: '${latency.p95} ms'),
            MetricTile(label: 'máx', value: '${latency.max} ms'),
            for (final MapEntry(key: status, value: (count, color)) in byStatus.entries)
              MetricTile(label: 'HTTP $status', value: '$count', color: color),
          ],
        ),
        if (latency.n < 20)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Con ${latency.n} muestras el p95 es orientativo.',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 120,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Tokens.surfaceHigh, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (color != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Text(label, style: theme.textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.titleLarge?.copyWith(fontFeatures: Tokens.tabular)),
        ],
      ),
    );
  }
}

/// The one number a scenario is about, e.g. workouts in the database.
class Verdict extends StatelessWidget {
  const Verdict({
    super.key,
    required this.label,
    required this.value,
    required this.good,
    this.caption,
  });

  final String label;
  final String value;
  final bool good;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = good ? LabColors.ok : LabColors.limited;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
        color: color.withValues(alpha: 0.08),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(good ? LucideIcons.circleCheck : LucideIcons.circleAlert, color: color, size: 40),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelLarge),
              CountUpText(value, style: theme.textTheme.displaySmall?.copyWith(color: color)),
              if (caption != null) Text(caption!, style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

/// One square per request, in launch order. Empty squares are still in flight.
class ProbeGrid extends StatelessWidget {
  const ProbeGrid({super.key, required this.total, required this.probes});

  final int total;
  final List<Probe> probes;

  @override
  Widget build(BuildContext context) {
    final byIndex = {for (final p in probes) p.index: p};
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (var i = 0; i < total; i++) _ProbeSquare(index: i, probe: byIndex[i])],
    );
  }
}

class _ProbeSquare extends StatelessWidget {
  const _ProbeSquare({required this.index, required this.probe});

  final int index;
  final Probe? probe;

  @override
  Widget build(BuildContext context) {
    final p = probe;
    final tooltip = p == null
        ? 'Petición ${index + 1}: en vuelo'
        : [
            'Petición ${index + 1}: ${p.status ?? p.error}',
            '${p.latencyMs} ms',
            if (p.retryAfter != null) 'Retry-After: ${p.retryAfter} s',
            if (p.replayed) 'Idempotent-Replayed: true',
          ].join('\n');
    return Tooltip(
      message: tooltip,
      // Re-keyed when the response arrives, so each result pops in (ADR-0024).
      child: PopIn(
        key: ValueKey(p != null),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 64,
          height: 52,
          decoration: BoxDecoration(
            color: p == null ? LabColors.pending : statusColor(p),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: p == null
              ? const SizedBox.shrink()
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      statusText(p),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                    Text(
                      '${p.latencyMs} ms',
                      style: const TextStyle(fontSize: 11, color: Colors.black87),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class Legend extends StatelessWidget {
  const Legend({super.key, required this.items});

  final List<(Color, String)> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final (color, label) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 6),
              Text(label),
            ],
          ),
      ],
    );
  }
}
