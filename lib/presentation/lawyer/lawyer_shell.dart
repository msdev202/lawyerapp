import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class LawyerShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  const LawyerShell({super.key, required this.navigationShell});

  @override
  State<LawyerShell> createState() => _LawyerShellState();
}

class _LawyerShellState extends State<LawyerShell> {
  DateTime? _lastBackPress;

  Future<void> _handleBack(BuildContext context) async {
    // Not on Home -> go to Home tab first.
    if (widget.navigationShell.currentIndex != 0) {
      widget.navigationShell.goBranch(0);
      return;
    }

    // Already on Home -> require a second press within 2s to exit.
    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit'),
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Scaffold(
        body: widget.navigationShell,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: widget.navigationShell.currentIndex,
          onTap: (i) => widget.navigationShell.goBranch(
            i,
            initialLocation: i == widget.navigationShell.currentIndex,
          ),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded),             label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.people_rounded),           label: 'Clients'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded),   label: 'Schedule'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded),           label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
