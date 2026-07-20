import 'package:go_router/go_router.dart';

import 'package:pds_app/core/config/env.dart';
import 'package:pds_app/core/device/device_identity.dart';
import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/features/auth/bloc/auth_bloc.dart';
import 'package:pds_app/features/auth/data/auth_repository.dart';
import 'package:pds_app/features/notifications/bloc/unread_count_cubit.dart';
import 'package:pds_app/features/notifications/data/notification_repository.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';
import 'package:pds_app/features/permissions/data/permission_repository.dart';
import 'package:pds_app/Widgets/Notifications/push_notification_service.dart';

import 'router/app_router.dart';

/// Composition root — plain constructors, no service locator.
/// Built once in main() and handed to [App].
class AppDependencies {
  AppDependencies._({
    required this.apiClient,
    required this.authRepository,
    required this.authBloc,
    required this.permissionsCubit,
    required this.unreadCountCubit,
    required this.router,
  });

  final ApiClient apiClient;
  final AuthRepository authRepository;
  final AuthBloc authBloc;
  final PermissionsCubit permissionsCubit;
  final UnreadCountCubit unreadCountCubit;
  final GoRouter router;

  factory AppDependencies.create() {
    // ApiClient and AuthBloc reference each other (refresh failure →
    // forced logout); break the cycle with a late-bound callback.
    late final AuthBloc authBloc;

    final apiClient = ApiClient(
      AppEnv.current,
      onSessionInvalid: ([message]) =>
          authBloc.add(AuthSessionInvalidated(message: message)),
    );

    // Push token register/unregister runs outside the widget tree; hand it
    // the shared Dio stack so there is exactly one auth/refresh path.
    PushNotificationService.instance.configure(apiClient);

    final authRepository = AuthRepository(apiClient, DeviceIdentity());
    authBloc = AuthBloc(authRepository);

    final permissionsCubit =
        PermissionsCubit(PermissionRepository(apiClient));

    final unreadCountCubit =
        UnreadCountCubit(NotificationRepository(apiClient));

    final router = buildRouter(auth: authBloc, permissions: permissionsCubit);

    return AppDependencies._(
      apiClient: apiClient,
      authRepository: authRepository,
      authBloc: authBloc,
      permissionsCubit: permissionsCubit,
      unreadCountCubit: unreadCountCubit,
      router: router,
    );
  }
}
