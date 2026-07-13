import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' show Get, GetNavigation;
import 'package:go_router/go_router.dart';

// Legacy screens re-slotted behind routes — each gets replaced in place
// as its feature migrates to Bloc (route-level swap, zero-risk cutover).
import 'package:pds_app/features/attendance/presentation/attendance_history_page.dart';
import 'package:pds_app/features/attendance/presentation/attendance_tracking_page.dart';
import 'package:pds_app/features/leave/presentation/leave_request_page.dart';
import 'package:pds_app/features/leave/presentation/my_leaves_page.dart';
import 'package:pds_app/features/notifications/presentation/notifications_page.dart';
import 'package:pds_app/Widgets/Ticket.dart';
import 'package:pds_app/features/dashboard/presentation/dashboard_page.dart';
import 'package:pds_app/features/profile/presentation/profile_page.dart';
import 'package:pds_app/features/Location_Get&Finde_Mock/map_view.dart';
import 'package:pds_app/features/QR/Scannerdart.dart';
import 'package:pds_app/features/attendance/presentation/tag_location_page.dart';

import 'package:pds_app/features/auth/bloc/auth_bloc.dart';
import 'package:pds_app/features/auth/presentation/forbidden_page.dart';
import 'package:pds_app/features/auth/presentation/login_page.dart';
import 'package:pds_app/features/auth/presentation/splash_page.dart';
import 'package:pds_app/features/leave/presentation/leave_approval_page.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';

import '../navigation/destination_registry.dart';
import 'route_paths.dart';

/// Re-runs the router redirect whenever auth or permission state changes —
/// this is what turns a mid-session forced logout into an automatic
/// redirect to /login from anywhere, with zero imperative navigation.
class _BlocRefreshListenable extends ChangeNotifier {
  _BlocRefreshListenable(AuthBloc auth, PermissionsCubit perms) {
    _subs = [
      auth.stream.listen((_) => notifyListeners()),
      perms.stream.listen((_) => notifyListeners()),
    ];
  }

  late final List<dynamic> _subs;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}

GoRouter buildRouter({
  required AuthBloc auth,
  required PermissionsCubit permissions,
}) {
  final router = GoRouter(
    // TRANSITION: GetMaterialApp is gone, but legacy screens still call
    // Get.dialog/Get.snackbar/Get.to. Handing GetX's key to go_router's
    // root navigator keeps them working until each screen migrates to
    // Bloc + context.go. Remove with the last Get.* call site.
    navigatorKey: Get.key,
    initialLocation: RoutePaths.splash,
    refreshListenable: _BlocRefreshListenable(auth, permissions),
    debugLogDiagnostics: kDebugMode,
    redirect: (context, state) =>
        _redirect(auth.state, permissions, state),
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        builder: (_, _) => const SplashPage(),
      ),
      GoRoute(
        path: RoutePaths.login,
        builder: (_, _) => const LoginPage(),
      ),
      GoRoute(
        path: RoutePaths.forbidden,
        builder: (_, _) => const ForbiddenPage(),
      ),
      GoRoute(
        path: RoutePaths.dashboard,
        builder: (_, _) => const DashboardPage(),
      ),
      GoRoute(
        path: RoutePaths.attendance,
        builder: (_, _) => const AttendanceTrackingPage(),
      ),
      GoRoute(
        path: RoutePaths.attendanceHistory,
        builder: (_, _) => const AttendanceHistoryPage(),
      ),
      GoRoute(
        path: RoutePaths.tagLocation,
        builder: (_, _) => const TagLocationPage(),
      ),
      GoRoute(
        path: RoutePaths.leaveRequest,
        builder: (_, _) => const LeaveRequestPage(),
      ),
      GoRoute(
        path: RoutePaths.leaveStatus,
        builder: (_, _) => MyLeavesPage(),
      ),
      GoRoute(
        path: RoutePaths.leaveApprovals,
        builder: (_, state) => LeaveApprovalPage(
          highlightLeaveId:
              int.tryParse(state.uri.queryParameters['highlight'] ?? ''),
        ),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        builder: (_, _) => const NotificationsPage(),
      ),
      GoRoute(
        path: RoutePaths.qrScanner,
        builder: (_, _) => QRCodeScanner(),
      ),
      GoRoute(
        path: RoutePaths.ticket,
        builder: (_, _) => CreateTicketPage(),
      ),
      GoRoute(
        path: RoutePaths.map,
        builder: (_, _) => const MapView(),
      ),
      GoRoute(
        path: RoutePaths.profile,
        builder: (_, _) => const ProfilePage(),
      ),
    ],
  );

  assert(() {
    // Every guarded route must be declared in the registry, otherwise it
    // would silently fall through as public.
    const public = {RoutePaths.splash, RoutePaths.login, RoutePaths.forbidden};
    for (final r in router.configuration.routes.whereType<GoRoute>()) {
      if (public.contains(r.path)) continue;
      if (DestinationRegistry.requirementFor(r.path) == null) {
        throw StateError(
            'Route ${r.path} has no DestinationRegistry entry — add one so '
            'the guard and the menu know its requirement.');
      }
    }
    return true;
  }());

  return router;
}

String? _redirect(
  AuthState authState,
  PermissionsCubit permissions,
  GoRouterState state,
) {
  final path = state.matchedLocation;
  const publicPaths = {RoutePaths.splash, RoutePaths.login};

  // Still restoring the session — hold on splash.
  if (authState is AuthUnknown) {
    return path == RoutePaths.splash ? null : RoutePaths.splash;
  }

  // Only a real session counts — while Authenticating the user must stay
  // on /login (with its spinner), otherwise the form flashes to the
  // dashboard and back, losing its state.
  final authenticated = authState is AuthAuthenticated;

  if (!authenticated) {
    if (path == RoutePaths.login) return null;
    // Preserve the intended destination for post-login deep-link restore.
    final from = (path == RoutePaths.splash || path == RoutePaths.forbidden)
        ? null
        : Uri.encodeComponent(state.uri.toString());
    return from == null ? RoutePaths.login : '${RoutePaths.login}?from=$from';
  }

  // Authenticated: leave the entry screens.
  if (publicPaths.contains(path)) {
    final from = state.uri.queryParameters['from'];
    if (from != null && from.isNotEmpty) {
      return Uri.decodeComponent(from);
    }
    return RoutePaths.dashboard;
  }

  // Authority check — only when a profile is actually loaded. While the
  // profile is still loading, let the page render; its PermissionGate
  // shows the fallback (avoids redirect flapping during startup).
  final requirement = DestinationRegistry.requirementFor(path);
  if (requirement != null && requirement.requiresAuthority) {
    final profile = permissions.state.profile;
    if (profile != null && !requirement.isSatisfiedBy(profile)) {
      return RoutePaths.forbidden;
    }
  }

  return null;
}
