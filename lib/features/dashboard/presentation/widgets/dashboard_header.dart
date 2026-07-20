import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/auth/bloc/auth_bloc.dart';
import 'package:pds_app/features/notifications/bloc/unread_count_cubit.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';
import 'package:pds_app/features/notifications/presentation/notifications_page.dart';
import 'package:pds_app/features/profile/presentation/profile_page.dart';

/// Navy header: greeting/name/role/date, drawer menu button, notification
/// bell with unread badge, and a profile-initial avatar. The greeting/date
/// tick on a 1-minute timer, matching the legacy controller's clock.
class DashboardHeader extends StatefulWidget {
  const DashboardHeader({super.key});

  @override
  State<DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends State<DashboardHeader> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String get _formattedDate => DateFormat('EEEE, MMMM d').format(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthBloc>().state.session;
    // Prefer the display name from my-permissions ("Prince Kumar") — the JWT
    // usually has no name claim, which made this fall back to the email.
    final profileName =
        context.watch<PermissionsCubit>().state.profile?.name.trim();
    final name = (profileName?.isNotEmpty ?? false)
        ? profileName!
        : (session?.name?.trim().isNotEmpty ?? false)
            ? session!.name!.trim()
            : (session?.username.trim().isNotEmpty ?? false)
                ? session!.username.trim()
                : 'Engineer';
    final role = (session?.role.trim().isNotEmpty ?? false)
        ? session!.role.trim()
        : '';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        PdsSpacing.lg,
        MediaQuery.paddingOf(context).top + PdsSpacing.md,
        PdsSpacing.lg,
        PdsSpacing.xl,
      ),
      decoration: BoxDecoration(
        color: PdsColors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(PdsRadius.lg),
          bottomRight: Radius.circular(PdsRadius.lg),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Builder(
                builder: (ctx) => _roundIcon(
                  icon: Icons.menu,
                  onTap: () => Scaffold.of(ctx).openDrawer(),
                ),
              ),
              Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _roundIcon(
                        icon: Icons.notifications_none_rounded,
                        onTap: () => Get.to(() => const NotificationsPage()),
                      ),
                      Positioned(
                        top: -2,
                        right: -2,
                        child: BlocBuilder<UnreadCountCubit, int>(
                          builder: (context, count) {
                            if (count <= 0) return const SizedBox.shrink();
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              constraints:
                                  const BoxConstraints(minWidth: 16, minHeight: 16),
                              decoration: BoxDecoration(
                                color: PdsColors.destructive,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                count > 9 ? '9+' : '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: PdsSpacing.sm + 2),
                  GestureDetector(
                    onTap: () => Get.to(() => const ProfilePage()),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'U',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: PdsColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: PdsSpacing.xl),
          Text(
            _greeting,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: PdsSpacing.xs),
          Text(
            name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: PdsSpacing.sm + 2),
          Row(
            children: [
              if (role.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PdsSpacing.md,
                    vertical: PdsSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: PdsRadius.pill,
                  ),
                  child: Text(
                    role.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              const SizedBox(width: PdsSpacing.sm + 2),
              Text(
                _formattedDate,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _roundIcon({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
