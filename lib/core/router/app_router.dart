import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../core/constants/route_names.dart';
import '../../core/utils/enums.dart';
import '../../presentation/auth/role_selection_screen.dart';
import '../../presentation/auth/login_screen.dart';
import '../../presentation/auth/client_register_screen.dart';
import '../../presentation/auth/lawyer_register_screen.dart';
import '../../presentation/auth/otp_screen.dart';
import '../../presentation/auth/forgot_password_screen.dart';
import '../../presentation/client/client_shell.dart';
import '../../presentation/client/home/client_home_screen.dart';
import '../../presentation/client/services/services_screen.dart';
import '../../presentation/client/services/lawyer_list_screen.dart';
import '../../presentation/client/lawyer_profile/lawyer_profile_screen.dart';
import '../../presentation/client/booking/booking_screen.dart';
import '../../presentation/client/chats/chats_list_screen.dart';
import '../../presentation/client/chats/chat_screen.dart';
import '../../presentation/client/profile/client_profile_screen.dart';
import '../../presentation/client/profile/appointments_screen.dart';
import '../../presentation/lawyer/lawyer_shell.dart';
import '../../presentation/lawyer/home/lawyer_home_screen.dart';
import '../../presentation/lawyer/clients/clients_list_screen.dart';
import '../../presentation/lawyer/profile_complete/profile_complete_screen.dart';
import '../../presentation/lawyer/pending/lawyer_pending_screen.dart';
import '../../presentation/lawyer/appointments/lawyer_appointments_screen.dart';

/// Notifies GoRouter to re-run its `redirect` callback whenever auth state
/// changes — WITHOUT recreating the GoRouter instance itself.
///
/// IMPORTANT: Recreating the GoRouter (which happens if the provider below
/// does `ref.watch(authProvider)` directly) resets its internal navigation
/// stack back to `initialLocation`. That was the root cause of the bug
/// where tapping "Get OTP" (which sets isLoading = true) kicked the user
/// back to the Role Selection screen — the whole router was being thrown
/// away and rebuilt from scratch on every auth state change.
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      notifyListeners();
    });
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRefreshNotifier(ref);

  return GoRouter(
    initialLocation: RouteNames.roleSelection,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      // Read the *current* auth state fresh each time redirect runs,
      // instead of capturing a stale snapshot from when the router was built.
      final authState = ref.read(authProvider);

      // While restoring session (cold launch), show nothing — wait
      if (authState.isLoading && !authState.isLoggedIn) return null;

      final loggedIn = authState.isLoggedIn;
      final role     = authState.role;
      final loc      = state.matchedLocation;

      // Not logged in → only allow auth screens
      if (!loggedIn) {
        const authScreens = [
          RouteNames.roleSelection,
          RouteNames.login,
          RouteNames.clientRegister,
          RouteNames.lawyerRegister,
          RouteNames.otpVerify,
          RouteNames.forgotPassword,
        ];
        if (authScreens.contains(loc)) return null;
        return RouteNames.roleSelection;
      }

      // Logged in → redirect away from auth screens
      if (loc == RouteNames.roleSelection || loc == RouteNames.login) {
        if (role == UserRole.client) return RouteNames.clientHome;
        if (role == UserRole.lawyer) {
          final user = authState.user;
          if (user != null && user.isLawyerApproved) return RouteNames.lawyerHome;
          return RouteNames.lawyerPending;
        }
      }
      return null;
    },
    routes: [
      // ── Auth ──────────────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.roleSelection,
        builder: (_, __) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (_, __) => const LoginScreen(),
      ),

      // Client register — single screen: phone → OTP → details, all inline.
      GoRoute(
        path: RouteNames.clientRegister,
        builder: (_, __) => const ClientRegisterScreen(),
      ),

      // Lawyer register — single screen: phone → OTP → details, all inline.
      GoRoute(
        path: RouteNames.lawyerRegister,
        builder: (_, __) => const LawyerRegisterScreen(),
      ),

      // OTP screen — used only by the returning-user Login flow now.
      // Registration verifies OTP inline on its own screen (see above).
      GoRoute(
        path: RouteNames.otpVerify,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};

          final phone = extra['phone']?.toString() ??
              state.uri.queryParameters['phone'] ??
              '';

          final roleStr = extra['role']?.toString() ??
              state.uri.queryParameters['role'] ??
              'client';

          final isLogin = extra['isLogin'] as bool? ?? false;

          final role = UserRole.values.firstWhere(
                (r) => r.name == roleStr,
            orElse: () => UserRole.client,
          );

          return OtpScreen(
            phone: phone,
            role: role,
            isLogin: isLogin,
          );
        },
      ),

      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),

      // ── Client shell with bottom nav ──────────────────────────────────────
      // StatefulShellRoute (not plain ShellRoute) — this is the pattern
      // go_router actually supports for reliable back-button / PopScope
      // behavior with a bottom nav bar. Plain ShellRoute's nested Navigator
      // doesn't cooperate correctly with custom back handling.
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => ClientShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.clientHome, builder: (_, __) => const ClientHomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.clientServices, builder: (_, __) => const ServicesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.clientChats, builder: (_, __) => const ChatsListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.clientProfile, builder: (_, __) => const ClientProfileScreen()),
          ]),
        ],
      ),

      // Client full-screen routes (no bottom nav)
      GoRoute(
        path: RouteNames.lawyerList,
        builder: (_, s) => LawyerListScreen(caseType: s.uri.queryParameters['type'] ?? ''),
      ),
      GoRoute(
        path: '/client/lawyer/:id',
        builder: (_, s) => LawyerProfileScreen(lawyerId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/client/booking/:lid',
        builder: (_, s) => BookingScreen(lawyerId: s.pathParameters['lid']!),
      ),
      GoRoute(
        path: '/client/chat/:roomId',
        builder: (_, s) => ChatScreen(roomId: s.pathParameters['roomId']!),
      ),
      GoRoute(
        path: RouteNames.appointments,
        builder: (_, __) => const AppointmentsScreen(),
      ),

      // ── Lawyer shell ──────────────────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => LawyerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.lawyerHome, builder: (_, __) => const LawyerHomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.lawyerClients, builder: (_, __) => const ClientsListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.lawyerAppointments, builder: (_, __) => const LawyerAppointmentsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: RouteNames.lawyerProfile, builder: (_, __) => const ClientProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: RouteNames.profileComplete,
        builder: (_, __) => const ProfileCompleteScreen(),
      ),

      // Pending / rejected screens (no shell — lawyer can't use app yet)
      // LawyerPendingScreen itself polls the backend and navigates to
      // lawyerHome once verificationStatus becomes APPROVED.
      GoRoute(
        path: RouteNames.lawyerPending,
        builder: (_, __) => const LawyerPendingScreen(),
      ),
    ],
  );
});