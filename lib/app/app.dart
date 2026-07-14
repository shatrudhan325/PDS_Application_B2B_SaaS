import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/Widgets/Notifications/push_notification_service.dart';
import 'package:pds_app/core/theme/pds_theme.dart';
import 'package:pds_app/core/theme/pds_theme_controller.dart';
import 'package:pds_app/features/auth/bloc/auth_bloc.dart';

import 'di.dart';

class App extends StatefulWidget {
  const App({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Grants can change server-side while the app is backgrounded — the
    // backend evicts its cache instantly, the client refetches on resume.
    if (state == AppLifecycleState.resumed) {
      widget.deps.permissionsCubit.refreshIfStale();
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return RepositoryProvider.value(
      value: deps.apiClient,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: deps.authBloc),
          BlocProvider.value(value: deps.permissionsCubit),
          BlocProvider.value(value: deps.unreadCountCubit),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            // Session lifecycle side effects live here, not in screens:
            if (state is AuthAuthenticated) {
              deps.permissionsCubit.load(force: true);
              // Fire-and-forget: needs the Bearer token saved by login; the
              // Android 13+ notification dialog appears over the dashboard.
              unawaited(PushNotificationService.instance.registerDevice());
            } else if (state is AuthUnauthenticated) {
              deps.permissionsCubit.clear();
            }
          },
          child: ListenableBuilder(
            listenable: PdsThemeController.instance,
            builder: (context, _) => MaterialApp.router(
              debugShowCheckedModeBanner: false,
              title: 'PDS App',
              theme: PdsTheme.light,
              darkTheme: PdsTheme.dark,
              themeMode: PdsThemeController.instance.mode,
              routerConfig: deps.router,
            ),
          ),
        ),
      ),
    );
  }
}
