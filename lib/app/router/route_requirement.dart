import 'package:pds_app/features/permissions/models/permission_profile.dart';

/// Declares what a route (or navigation destination) needs. Shared by the
/// router guard and the destination registry so they can never drift.
class RouteRequirement {
  const RouteRequirement._(this.object, this.action, this.requiresAuth);

  /// No session needed (login, splash).
  const RouteRequirement.public() : this._(null, null, false);

  /// Any valid session — the self-service floor.
  const RouteRequirement.authenticated() : this._(null, null, true);

  /// Session + a specific backend grant (objectName + CRUD action).
  const RouteRequirement.authority(PermObject object, PermAction action)
      : this._(object, action, true);

  final PermObject? object;
  final PermAction? action;
  final bool requiresAuth;

  bool get requiresAuthority => object != null;

  /// True when [profile] satisfies this requirement. Authentication is
  /// checked separately by the router.
  bool isSatisfiedBy(PermissionProfile? profile) {
    if (!requiresAuthority) return true;
    if (profile == null) return false;
    return profile.can(object!, action!);
  }
}
