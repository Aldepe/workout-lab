import 'package:flutter/material.dart';

import 'scenarios/burst_screen.dart';
import 'scenarios/cache_screen.dart';
import 'scenarios/double_submit_screen.dart';
import 'scenarios/retry_screen.dart';

class LabApp extends StatelessWidget {
  const LabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'workout-lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF38BDF8),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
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

  static const _destinations = [
    (icon: Icons.bolt, label: 'Ráfaga'),
    (icon: Icons.content_copy, label: 'Doble envío'),
    (icon: Icons.speed, label: 'Caché'),
    (icon: Icons.replay, label: 'Reintentos'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(Icons.science_outlined, size: 32),
                  SizedBox(height: 4),
                  Text('lab', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            destinations: [
              for (final d in _destinations)
                NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label)),
            ],
          ),
          const VerticalDivider(width: 1),
          // Only the visible scenario is mounted; results live in their notifiers
          // and survive tab switches (same pattern as workout-web).
          Expanded(
            child: switch (_index) {
              0 => const BurstScreen(),
              1 => const DoubleSubmitScreen(),
              2 => const CacheScreen(),
              _ => const RetryScreen(),
            },
          ),
        ],
      ),
    );
  }
}
