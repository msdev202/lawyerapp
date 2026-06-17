import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/constants/route_names.dart';

class AdminShell extends StatelessWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  int _index(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith(RouteNames.adminVerification)) return 1;
    if (loc.startsWith(RouteNames.adminUsers))        return 2;
    if (loc.startsWith(RouteNames.adminAppointments)) return 3;
    if (loc.startsWith(RouteNames.adminReports))      return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _index(context);
    final isWide = MediaQuery.of(context).size.width > 600;

    if (isWide) {
      // Web layout with NavigationRail
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            backgroundColor: AppColors.navyPrimary,
            selectedIndex: idx,
            labelType: NavigationRailLabelType.all,
            selectedIconTheme: const IconThemeData(color: AppColors.gold),
            unselectedIconTheme: const IconThemeData(color: AppColors.navyChip),
            selectedLabelTextStyle: const TextStyle(color: AppColors.gold, fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
            unselectedLabelTextStyle: const TextStyle(color: AppColors.navyChip, fontSize: 12, fontFamily: 'Poppins'),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.balance_rounded, color: AppColors.navyPrimary, size: 22),
                ),
                const SizedBox(height: 6),
                Text('LexAdmin', style: AppTextStyles.caption.copyWith(color: AppColors.gold, fontWeight: FontWeight.w700)),
              ]),
            ),
            onDestinationSelected: (i) {
              switch (i) {
                case 0: context.go(RouteNames.adminDashboard);    break;
                case 1: context.go(RouteNames.adminVerification); break;
                case 2: context.go(RouteNames.adminUsers);        break;
                case 3: context.go(RouteNames.adminAppointments); break;
                case 4: context.go(RouteNames.adminReports);      break;
              }
            },
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard_rounded),      label: Text('Dashboard')),
              NavigationRailDestination(icon: Icon(Icons.verified_user_rounded),   label: Text('Verify')),
              NavigationRailDestination(icon: Icon(Icons.people_rounded),          label: Text('Users')),
              NavigationRailDestination(icon: Icon(Icons.calendar_month_rounded),  label: Text('Schedule')),
              NavigationRailDestination(icon: Icon(Icons.bar_chart_rounded),       label: Text('Reports')),
            ],
          ),
          const VerticalDivider(width: 1, color: AppColors.navyButton),
          Expanded(child: child),
        ]),
      );
    }

    // Mobile layout with BottomNavigationBar
    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: idx,
        onTap: (i) {
          switch (i) {
            case 0: context.go(RouteNames.adminDashboard);    break;
            case 1: context.go(RouteNames.adminVerification); break;
            case 2: context.go(RouteNames.adminUsers);        break;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded),    label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.verified_user_rounded), label: 'Verify'),
          BottomNavigationBarItem(icon: Icon(Icons.people_rounded),        label: 'Users'),
        ],
      ),
    );
  }
}
