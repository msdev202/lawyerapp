import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/route_names.dart';

class LawyerShell extends StatelessWidget {
  final Widget child;
  const LawyerShell({super.key, required this.child});

  int _index(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith(RouteNames.lawyerClients))      return 1;
    if (loc.startsWith(RouteNames.lawyerAppointments)) return 2;
    if (loc.startsWith(RouteNames.lawyerProfile))      return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index(context),
        onTap: (i) {
          switch (i) {
            case 0: context.go(RouteNames.lawyerHome);         break;
            case 1: context.go(RouteNames.lawyerClients);      break;
            case 2: context.go(RouteNames.lawyerAppointments); break;
            case 3: context.go(RouteNames.lawyerProfile);      break;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded),             label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.people_rounded),           label: 'Clients'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded),   label: 'Schedule'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded),           label: 'Profile'),
        ],
      ),
    );
  }
}
