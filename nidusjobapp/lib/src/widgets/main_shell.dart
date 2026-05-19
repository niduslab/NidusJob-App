import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/widgets/floating_nav_bar.dart';

/// Wraps the tabbed branches of [StatefulShellRoute.indexedStack] and renders
/// the persistent [FloatingNavBar] underneath. Because the shell stays mounted
/// across tab switches, the navbar animates between selections smoothly.
class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        child: FloatingNavBar(
          currentIndex: navigationShell.currentIndex,
          onTap: _onTap,
        ),
      ),
    );
  }
}
