import 'package:flutter/material.dart';

import 'package:pds_app/features/permissions/models/permission_profile.dart';

import '../router/route_paths.dart';
import '../router/route_requirement.dart';
import 'app_destination.dart';

/// The single declarative list of everywhere the app can navigate.
///
/// Adding a screen = add a GoRoute AND an entry here (a debug assert in the
/// router enforces it). Admin destinations carry the backend authority that
/// gates their server endpoints, so the menu and the server can't disagree.
abstract final class DestinationRegistry {
  static const List<AppDestination> all = [
    AppDestination(
      id: 'dashboard',
      title: 'Dashboard',
      icon: Icons.dashboard_outlined,
      route: RoutePaths.dashboard,
      section: NavSection.main,
      requirement: RouteRequirement.authenticated(),
    ),
    AppDestination(
      id: 'attendance',
      title: 'Attendance',
      icon: Icons.fingerprint,
      route: RoutePaths.attendance,
      section: NavSection.attendance,
      requirement: RouteRequirement.authenticated(),
      showInQuickActions: true,
    ),
    AppDestination(
      id: 'attendance_history',
      title: 'Past Records',
      icon: Icons.history,
      route: RoutePaths.attendanceHistory,
      section: NavSection.attendance,
      requirement: RouteRequirement.authenticated(),
      showInQuickActions: true,
    ),
    AppDestination(
      id: 'tag_location',
      title: 'Tag Location',
      icon: Icons.add_location_alt_outlined,
      route: RoutePaths.tagLocation,
      section: NavSection.attendance,
      requirement: RouteRequirement.authenticated(),
    ),
    AppDestination(
      id: 'map',
      title: 'Map View',
      icon: Icons.map_outlined,
      route: RoutePaths.map,
      section: NavSection.attendance,
      requirement: RouteRequirement.authenticated(),
      showInDrawer: false,
      showInQuickActions: true,
    ),
    AppDestination(
      id: 'leave_request',
      title: 'Request Leave',
      icon: Icons.event_available_outlined,
      route: RoutePaths.leaveRequest,
      section: NavSection.leave,
      requirement: RouteRequirement.authenticated(),
    ),
    AppDestination(
      id: 'leave_status',
      title: 'My Leaves',
      icon: Icons.event_note_outlined,
      route: RoutePaths.leaveStatus,
      section: NavSection.leave,
      requirement: RouteRequirement.authenticated(),
    ),
    // Admin/manager — gated by the same authority the backend enforces
    // (LEAVE_APPROVE = LEAVE + update on POST /v1/w/leave/approveleave).
    AppDestination(
      id: 'leave_approvals',
      title: 'Leave Approvals',
      icon: Icons.approval_outlined,
      route: RoutePaths.leaveApprovals,
      section: NavSection.admin,
      requirement:
          RouteRequirement.authority(PermObject.leave, PermAction.update),
    ),
    AppDestination(
      id: 'notifications',
      title: 'Notifications',
      icon: Icons.notifications_none,
      route: RoutePaths.notifications,
      section: NavSection.main,
      requirement: RouteRequirement.authenticated(),
    ),
    AppDestination(
      id: 'qr',
      title: 'QR Scanner',
      icon: Icons.qr_code_scanner,
      route: RoutePaths.qrScanner,
      section: NavSection.tools,
      requirement: RouteRequirement.authenticated(),
    ),
    AppDestination(
      id: 'ticket',
      title: 'Create Ticket',
      icon: Icons.confirmation_number_outlined,
      route: RoutePaths.ticket,
      section: NavSection.tools,
      requirement: RouteRequirement.authenticated(),
    ),
    AppDestination(
      id: 'profile',
      title: 'Profile',
      icon: Icons.person_outline,
      route: RoutePaths.profile,
      section: NavSection.account,
      requirement: RouteRequirement.authenticated(),
    ),
  ];

  /// Requirement lookup used by the router guard. Routes not listed here
  /// (splash/login/forbidden) are public.
  static RouteRequirement? requirementFor(String path) {
    for (final d in all) {
      if (d.route == path) return d.requirement;
    }
    return null;
  }

  /// Destinations the given profile may see. [profile] == null means
  /// "not loaded" — only authenticated()-level items survive (the
  /// self-service floor from the degrade policy).
  static List<AppDestination> visible(
    PermissionProfile? profile, {
    bool drawerOnly = false,
    bool quickActionsOnly = false,
  }) {
    return all.where((d) {
      if (drawerOnly && !d.showInDrawer) return false;
      if (quickActionsOnly && !d.showInQuickActions) return false;
      return d.requirement.isSatisfiedBy(profile);
    }).toList();
  }
}
