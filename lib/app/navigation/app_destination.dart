import 'package:flutter/widgets.dart';

import '../router/route_requirement.dart';

enum NavSection { main, attendance, leave, admin, tools, account }

/// One entry in the app's navigation — drawer items, quick actions and
/// route guards all read from the same declaration.
class AppDestination {
  const AppDestination({
    required this.id,
    required this.title,
    required this.icon,
    required this.route,
    required this.section,
    required this.requirement,
    this.showInDrawer = true,
    this.showInQuickActions = false,
  });

  final String id;
  final String title;
  final IconData icon;
  final String route;
  final NavSection section;
  final RouteRequirement requirement;
  final bool showInDrawer;
  final bool showInQuickActions;
}
