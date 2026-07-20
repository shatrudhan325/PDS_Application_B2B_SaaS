import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:pds_app/app/navigation/app_destination.dart';
import 'package:pds_app/app/navigation/destination_registry.dart';
import 'package:pds_app/app/router/route_paths.dart';
import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/auth/bloc/auth_bloc.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';

/// Permission-driven navigation drawer. Renders whatever the destination
/// registry allows for the current permission profile — a field engineer
/// and an org admin see different menus from the same declaration.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const _sectionTitles = {
    NavSection.main: 'Main',
    NavSection.attendance: 'Attendance',
    NavSection.leave: 'Leave',
    NavSection.admin: 'Administration',
    NavSection.tools: 'Tools',
    NavSection.account: 'Account',
  };

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          _header(context),
          Expanded(
            child: BlocBuilder<PermissionsCubit, PermissionsState>(
              builder: (context, permState) {
                final profile = permState.profile;
                final destinations =
                    DestinationRegistry.visible(profile, drawerOnly: true);

                final bySection = <NavSection, List<AppDestination>>{};
                for (final d in destinations) {
                  bySection.putIfAbsent(d.section, () => []).add(d);
                }

                return ListView(
                  padding: const EdgeInsets.only(
                    left: PdsSpacing.sm,
                    right: PdsSpacing.sm,
                    bottom: PdsSpacing.lg,
                  ),
                  children: [
                    if (permState is PermissionsFailed && profile == null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          PdsSpacing.sm,
                          PdsSpacing.md,
                          PdsSpacing.sm,
                          0,
                        ),
                        child: PdsAlert(
                          variant: PdsAlertVariant.warning,
                          message:
                              'Some features unavailable — permissions could not be loaded.',
                          actionLabel: 'Retry',
                          onAction: () =>
                              context.read<PermissionsCubit>().load(force: true),
                        ),
                      ),
                    for (final section in NavSection.values)
                      if (bySection.containsKey(section)) ...[
                        PdsSectionLabel(_sectionTitles[section]!),
                        for (final d in bySection[section]!)
                          PdsListTile(
                            icon: d.icon,
                            title: d.title,
                            onTap: () {
                              // closeDrawer(), not Navigator.pop(): on
                              // Android 14+ predictive back the drawer's
                              // local-history entry isn't reliably popped,
                              // leaving the drawer open behind the pushed
                              // screen.
                              Scaffold.of(context).closeDrawer();
                              // push (not go): stacks the screen on top of
                              // the dashboard so the system back button and
                              // AppBar back arrows return here.
                              if (d.route != RoutePaths.dashboard) {
                                context.push(d.route);
                              }
                            },
                          ),
                      ],
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: PdsSpacing.sm,
                        vertical: PdsSpacing.md,
                      ),
                      child: Divider(),
                    ),
                    PdsListTile(
                      icon: Icons.logout,
                      title: 'Logout',
                      destructive: true,
                      onTap: () {
                        Scaffold.of(context).closeDrawer();
                        // Router redirects to /login when the bloc emits
                        // AuthUnauthenticated — no navigation needed here.
                        context
                            .read<AuthBloc>()
                            .add(const AuthLogoutRequested());
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final session = state.session;
        // Prefer the display name from my-permissions ("Prince Kumar") —
        // the JWT usually has no name claim, so session.name is null and
        // the header used to show the email instead.
        final permName = context
            .watch<PermissionsCubit>()
            .state
            .profile
            ?.name
            .trim();
        final displayName = (permName?.isNotEmpty ?? false)
            ? permName!
            : session?.name ?? session?.username ?? '';
        return Container(
          width: double.infinity,
          color: PdsColors.primary,
          padding: EdgeInsets.fromLTRB(
            PdsSpacing.lg,
            MediaQuery.paddingOf(context).top + PdsSpacing.lg,
            PdsSpacing.lg,
            PdsSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: PdsColors.primaryForeground,
                child: Icon(Icons.person, size: 30, color: PdsColors.primary),
              ),
              const SizedBox(height: PdsSpacing.md),
              Text(
                displayName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: PdsColors.primaryForeground,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: PdsSpacing.sm),
              Wrap(
                spacing: PdsSpacing.sm,
                runSpacing: PdsSpacing.xs,
                children: [
                  if (session?.role.isNotEmpty ?? false)
                    PdsBadge(
                      label: session!.role,
                      variant: PdsBadgeVariant.secondary,
                    ),
                  if (session?.tenantId.isNotEmpty ?? false)
                    PdsBadge(
                      label: 'Tenant ${session!.tenantId}',
                      variant: PdsBadgeVariant.secondary,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
