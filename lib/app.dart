import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'scenarios/burst_screen.dart';
import 'scenarios/cache_screen.dart';
import 'scenarios/double_submit_screen.dart';
import 'scenarios/retry_screen.dart';
import 'ui/adaptive_shell.dart';
import 'ui/theme.dart';

class LabApp extends StatelessWidget {
  const LabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'workout-lab',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const LabShell(),
    );
  }
}

class LabShell extends StatefulWidget {
  const LabShell({super.key});

  @override
  State<LabShell> createState() => _LabShellState();
}

class _LabShellState extends State<LabShell> {
  int _index = 0;

  static const _destinations = <ShellDestination>[
    (icon: LucideIcons.zap, label: 'Ráfaga'),
    (icon: LucideIcons.copy, label: 'Doble envío'),
    (icon: LucideIcons.gauge, label: 'Caché'),
    (icon: LucideIcons.rotateCcw, label: 'Reintentos'),
  ];

  @override
  Widget build(BuildContext context) {
    return AdaptiveShell(
      brand: LucideIcons.flaskConical,
      title: 'lab',
      destinations: _destinations,
      index: _index,
      onSelect: (i) => setState(() => _index = i),
      // Only the visible scenario is mounted; results live in their notifiers
      // and survive tab switches (same pattern as workout-web).
      body: switch (_index) {
        0 => const BurstScreen(),
        1 => const DoubleSubmitScreen(),
        2 => const CacheScreen(),
        _ => const RetryScreen(),
      },
    );
  }
}
