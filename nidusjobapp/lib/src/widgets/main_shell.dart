import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/widgets/floating_nav_bar.dart';

/// Wraps the tabbed branches of [StatefulShellRoute.indexedStack] and renders
/// the persistent [FloatingNavBar] underneath. Because the shell stays mounted
/// across tab switches, the navbar animates between selections smoothly.
class MainShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  bool _isExitDialogOpen = false;

  Future<void> _handleBack(BuildContext context) async {
    if (_isExitDialogOpen) return;
    _isExitDialogOpen = true;
    final shouldExit = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Exit app?'),
            content: const Text('Do you want to quit the app?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Quit'),
              ),
            ],
          ),
        ) ??
        false;
    _isExitDialogOpen = false;
    if (shouldExit) {
      SystemNavigator.pop();
    }
  }

  void _onTap(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: Colors.transparent,
        body: widget.navigationShell,
        bottomNavigationBar: SafeArea(
          child: FloatingNavBar(
            currentIndex: widget.navigationShell.currentIndex,
            onTap: _onTap,
          ),
        ),
      ),
    );
  }
}
