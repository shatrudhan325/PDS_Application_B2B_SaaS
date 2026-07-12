import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/permissions_cubit.dart';
import '../models/permission_profile.dart';

enum GateMode {
  /// Widget is removed from the tree when not permitted (default).
  hide,

  /// Widget stays visible but is greyed out and non-interactive.
  disable,

  /// Shows [PermissionGate.fallback] (or nothing) when not permitted.
  placeholder,
}

/// Shows/hides/disables [child] based on the current permission profile.
///
/// While the profile is still loading and nothing is cached, the gate
/// resolves CLOSED — an admin control never flashes for a user who turns
/// out not to have it. Self-service widgets shouldn't be gated at all.
class PermissionGate extends StatelessWidget {
  const PermissionGate({
    super.key,
    required this.object,
    required this.action,
    required this.child,
    this.fallback,
    this.mode = GateMode.hide,
  });

  final PermObject object;
  final PermAction action;
  final Widget child;
  final Widget? fallback;
  final GateMode mode;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PermissionsCubit, PermissionsState>(
      builder: (context, state) {
        final allowed = state.profile?.can(object, action) ?? false;
        if (allowed) return child;

        return switch (mode) {
          GateMode.hide => const SizedBox.shrink(),
          GateMode.placeholder => fallback ?? const SizedBox.shrink(),
          GateMode.disable => IgnorePointer(
              child: Opacity(opacity: 0.4, child: child),
            ),
        };
      },
    );
  }
}

/// For layouts needing multiple checks at once — hands the builder the
/// current profile (null while unloaded/failed-with-no-cache).
class PermissionBuilder extends StatelessWidget {
  const PermissionBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, PermissionProfile? profile)
      builder;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PermissionsCubit, PermissionsState>(
      builder: (context, state) => builder(context, state.profile),
    );
  }
}
