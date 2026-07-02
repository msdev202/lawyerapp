import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/constants/route_names.dart';

/// Global key so we can show the "press back again to exit" snackbar from
/// the app-level back handler, which sits outside the routed screens.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
GlobalKey<ScaffoldMessengerState>();

class LawyerApp extends ConsumerWidget {
  const LawyerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return _RootBackHandler(
      router: router,
      child: MaterialApp.router(
        title: 'LexConnect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
        scaffoldMessengerKey: rootScaffoldMessengerKey,
      ),
    );
  }
}

/// Single, app-wide back-button handler.
///
/// Uses WidgetsBindingObserver.didPopRoute() instead of BackButtonListener /
/// PopScope, because those need a Router ancestor in their BuildContext —
/// and this widget sits ABOVE MaterialApp.router, outside any Router. The
/// OS-level didPopRoute() hook has no such requirement, so it works
/// regardless of how many nested Navigators (ShellRoutes) exist below it.
///
/// Rules:
/// 1. If there's a screen pushed on top (lawyer profile, booking, chat,
///    appointments, otp, register, etc.) -> pop it normally. This makes the
///    back button retrace navigation exactly the way the user went forward.
/// 2. If we're at the base of the stack and sitting on a shell tab other
///    than Home (Services/Chats/Profile for client, Clients/Schedule/Profile
///    for lawyer) -> go to that role's Home tab first.
/// 3. If we're already on Home (or another root screen like role selection
///    / login) -> require a second back press within 2s to actually exit.
class _RootBackHandler extends StatefulWidget {
  final GoRouter router;
  final Widget child;
  const _RootBackHandler({required this.router, required this.child});

  @override
  State<_RootBackHandler> createState() => _RootBackHandlerState();
}

class _RootBackHandlerState extends State<_RootBackHandler>
    with WidgetsBindingObserver {
  DateTime? _lastBackPress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _canPopRouter =>
      widget.router.routerDelegate.navigatorKey.currentState?.canPop() ??
          false;

  String get _currentLocation {
    try {
      return widget.router.routerDelegate.currentConfiguration.uri.path;
    } catch (_) {
      return '';
    }
  }

  @override
  Future<bool> didPopRoute() async {
    // 1) Something pushed on top (detail screens, otp, register, etc.)
    //    -> normal pop, retraces forward navigation exactly.
    if (_canPopRouter) {
      widget.router.pop();
      return true;
    }

    final loc = _currentLocation;

    // 2) On a non-Home tab inside a shell -> go to that shell's Home first.
    if (loc.startsWith('/client') && loc != RouteNames.clientHome) {
      widget.router.go(RouteNames.clientHome);
      return true;
    }
    if (loc.startsWith('/lawyer') && loc != RouteNames.lawyerHome) {
      widget.router.go(RouteNames.lawyerHome);
      return true;
    }

    // 3) Already at a root screen (Home tab, role selection, login, etc.)
    //    -> double-press to exit.
    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      rootScaffoldMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit'),
            duration: Duration(seconds: 2),
          ),
        );
      return true;
    }

    SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
