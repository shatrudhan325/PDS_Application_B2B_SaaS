import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:pds_app/core/ui/ui.dart';

import '../bloc/auth_bloc.dart';

/// App entry gate: requests the runtime OS permissions the field flows
/// need, then kicks off session restore. The router holds here while
/// AuthState is unknown and redirects to /login or /dashboard when the
/// restore resolves — this page never navigates itself.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  bool _permissionsDenied = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final statuses = await [
      Permission.locationWhenInUse,
      Permission.camera,
      // Phone permission is an Android concept; requesting it on iOS
      // always reports denied and would lock the app out permanently.
      if (Platform.isAndroid) Permission.phone,
    ].request();

    final allGranted = statuses.values.every((s) => s.isGranted);
    if (!mounted) return;

    if (!allGranted) {
      setState(() => _permissionsDenied = true);
      return;
    }
    context.read<AuthBloc>().add(const AuthAppStarted());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _permissionsDenied
            ? PdsEmptyState(
                icon: Icons.privacy_tip_outlined,
                title: 'Permissions required',
                message: Platform.isAndroid
                    ? 'Location, camera and phone permissions are '
                        'required to use the app.'
                    : 'Location and camera permissions are '
                        'required to use the app.',
                primaryAction: PdsButton(
                  label: 'Open Settings',
                  onPressed: openAppSettings,
                ),
                secondaryAction: PdsButton(
                  label: 'Try Again',
                  variant: PdsButtonVariant.outline,
                  onPressed: () {
                    setState(() => _permissionsDenied = false);
                    _start();
                  },
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: PdsSpacing.lg),
                  Text('Starting up...', style: PdsType.muted),
                ],
              ),
      ),
    );
  }
}
