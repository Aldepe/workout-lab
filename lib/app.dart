import 'package:flutter/material.dart';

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
    (icon: Icons.bolt, label: 'Ráfaga'),
    (icon: Icons.content_copy, label: 'Doble envío'),
    (icon: Icons.speed, label: 'Caché'),
    (icon: Icons.replay, label: 'Reintentos'),
  ];

  @override
  Widget build(BuildContext context) {
    return AdaptiveShell(
      brand: Icons.science_outlined,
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
