import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/ui/ui.dart';

import 'package:pds_app/features/auth/bloc/auth_bloc.dart';
import 'package:pds_app/features/auth/presentation/change_password_page.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';

import '../bloc/profile_cubit.dart';
import '../models/user_profile.dart';

/// Read-only profile — migrated from the legacy GetX screen, decoded from
/// the same JWT claims. "Change Password" is wired to
/// POST /v1/m/session/change-password; "Log Out" dispatches
/// [AuthLogoutRequested] (router redirects to /login on AuthUnauthenticated).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProfileCubit(),
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const _ProfileView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: BlocBuilder<ProfileCubit, UserProfile?>(
        builder: (context, profile) {
          if (profile == null) {
            return const Center(child: CircularProgressIndicator());
          }
          // Prefer the display name from my-permissions ("Prince Kumar") —
          // the JWT usually has no name claim, so the decoded fullName falls
          // back to the email/username.
          final permName =
              context.watch<PermissionsCubit>().state.profile?.name.trim();
          final displayName = (permName?.isNotEmpty ?? false)
              ? permName!
              : profile.fullName;
          final initials = displayName
              .split(' ')
              .where((e) => e.isNotEmpty)
              .map((e) => e[0])
              .take(2)
              .join()
              .toUpperCase();
          return SingleChildScrollView(
            padding: PdsSpacing.page,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: PdsColors.accentSoft,
                  child: Text(
                    initials,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: PdsColors.accent,
                    ),
                  ),
                ),
                const SizedBox(height: PdsSpacing.md),
                Text(displayName, style: PdsType.h3),
                if (profile.role.isNotEmpty) ...[
                  const SizedBox(height: PdsSpacing.xs),
                  Text(profile.role, style: PdsType.muted),
                ],
                const SizedBox(height: PdsSpacing.xl),
                _ProfileInfoTile(
                  label: 'Change Password',
                  value: 'Update your account password',
                  icon: Icons.password,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ChangePasswordPage(),
                    ),
                  ),
                ),
                const SizedBox(height: PdsSpacing.sm),
                ListenableBuilder(
                  listenable: PdsThemeController.instance,
                  builder: (context, _) => _ProfileInfoTile(
                    label: 'Appearance',
                    value: _themeModeLabel(PdsThemeController.instance.mode),
                    icon: Icons.dark_mode_outlined,
                    onTap: () => _showAppearanceSheet(context),
                  ),
                ),
                const SizedBox(height: PdsSpacing.sm),
                const _ProfileInfoTile(
                  label: 'Help Center',
                  value: 'Support & FAQs',
                  icon: Icons.help_center,
                ),
                const SizedBox(height: PdsSpacing.sm),
                _ProfileInfoTile(
                  label: 'Log Out',
                  value: 'Sign out from account',
                  icon: Icons.logout,
                  isDestructive: true,
                  // Router redirects to /login when the bloc emits
                  // AuthUnauthenticated — no navigation needed here.
                  onTap: () => context
                      .read<AuthBloc>()
                      .add(const AuthLogoutRequested()),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _themeModeLabel(ThemeMode mode) => switch (mode) {
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
      ThemeMode.system => 'System default',
    };

IconData _themeModeIcon(ThemeMode mode) => switch (mode) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.brightness_auto_outlined,
    };

void _showAppearanceSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder: (_) => ListenableBuilder(
      listenable: PdsThemeController.instance,
      builder: (sheetContext, _) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PdsSpacing.lg,
                PdsSpacing.lg,
                PdsSpacing.lg,
                PdsSpacing.sm,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Appearance', style: PdsType.h4),
              ),
            ),
            for (final mode in ThemeMode.values)
              PdsListTile(
                title: _themeModeLabel(mode),
                icon: _themeModeIcon(mode),
                selected: PdsThemeController.instance.mode == mode,
                trailing: PdsThemeController.instance.mode == mode
                    ? Icon(Icons.check, color: PdsColors.accent)
                    : null,
                onTap: () {
                  PdsThemeController.instance.setMode(mode);
                  Navigator.of(sheetContext).pop();
                },
              ),
            const SizedBox(height: PdsSpacing.sm),
          ],
        ),
      ),
    ),
  );
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.label,
    required this.value,
    required this.icon,
    this.isDestructive = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isDestructive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: PdsCard(
        color: PdsColors.muted,
        onTap: onTap,
        child: Row(
          children: [
            Icon(
              icon,
              color: isDestructive ? PdsColors.destructive : PdsColors.accent,
              size: 22,
            ),
            const SizedBox(width: PdsSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: PdsType.muted),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isDestructive
                          ? PdsColors.destructive
                          : PdsColors.foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
