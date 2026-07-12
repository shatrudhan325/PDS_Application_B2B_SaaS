import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:pds_app/app/router/route_paths.dart';
import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';

/// Shown when a route's authority requirement isn't met. The retry button
/// force-refetches the profile — covers the backend's 403-as-500 quirk
/// where a denial may have been a false positive, and grants changed
/// server-side mid-session.
class ForbiddenPage extends StatelessWidget {
  const ForbiddenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PdsEmptyState(
        icon: Icons.lock_outline,
        title: "You don't have access to this section",
        message: 'If you believe this is a mistake, ask your administrator '
            'to grant you the permission, then retry.',
        primaryAction: PdsButton(
          label: 'Back to Dashboard',
          onPressed: () => context.go(RoutePaths.dashboard),
        ),
        secondaryAction: PdsButton(
          label: 'Retry Permissions',
          variant: PdsButtonVariant.outline,
          onPressed: () => context.read<PermissionsCubit>().load(force: true),
        ),
      ),
    );
  }
}
