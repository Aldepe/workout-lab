import 'package:flutter/material.dart';

import 'motion.dart';
import 'theme.dart';

/// Copied verbatim into workout-web and workout-lab, like theme.dart (ADR-0023).
typedef ShellDestination = ({IconData icon, String label});

/// Navigation that follows the screen width (ADR-0023): a side rail on wide
/// screens and a bottom bar on narrow ones, with the same destinations. Switching
/// tabs cross-fades with a short rise (ADR-0024).
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.brand,
    required this.title,
    required this.destinations,
    required this.index,
    required this.onSelect,
    required this.body,
    this.actions = const [],
    this.breakpoint = 720,
  });

  final IconData brand;
  final String title;
  final List<ShellDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;
  final Widget body;
  final List<Widget> actions;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= breakpoint ? _wide(context) : _compact(context),
    );
  }

  Widget _wide(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: onSelect,
            labelType: NavigationRailLabelType.all,
            minWidth: 88,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  Icon(brand, size: 30, color: Tokens.text),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: Tokens.headingFont,
                      fontWeight: FontWeight.w900,
                      color: Tokens.text,
                    ),
                  ),
                ],
              ),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(mainAxisSize: MainAxisSize.min, children: actions),
                ),
              ),
            ),
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label)),
            ],
          ),
          Expanded(child: _animatedBody),
        ],
      ),
    );
  }

  Widget get _animatedBody => RiseSwitcher(
    child: KeyedSubtree(key: ValueKey(index), child: body),
  );

  Widget _compact(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Row(
                children: [
                  Icon(brand, size: 22, color: Tokens.text),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: Tokens.headingFont,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: Tokens.text,
                    ),
                  ),
                  const Spacer(),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: _animatedBody),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onSelect,
        destinations: [
          for (final d in destinations) NavigationDestination(icon: Icon(d.icon), label: d.label),
        ],
      ),
    );
  }
}
