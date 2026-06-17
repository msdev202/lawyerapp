import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/route_names.dart';

class ClientShell extends StatelessWidget {
  final Widget child;
  const ClientShell({super.key, required this.child});

  int _index(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith(RouteNames.clientServices)) return 1;
    if (loc.startsWith(RouteNames.clientChats))    return 2;
    if (loc.startsWith(RouteNames.clientProfile))  return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index(context),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.navyPrimary,
        unselectedItemColor: AppColors.slate500,
        onTap: (i) {
          switch (i) {
            case 0: context.go(RouteNames.clientHome);     break;
            case 1: context.go(RouteNames.clientServices); break;
            case 2: context.go(RouteNames.clientChats);    break;
            case 3: context.go(RouteNames.clientProfile);  break;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded),         label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded),    label: 'Services'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_rounded),  label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded),       label: 'Profile'),
        ],
      ),
    );
  }
}
