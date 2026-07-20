import 'package:equatable/equatable.dart';

/// The backend's 10 permission objects (GET /v1/w/role-configs/permission-objects).
/// Unknown objectNames from the server are preserved in the raw grants map
/// (forward compatible) but always resolve to "no access" via [PermissionProfile.can].
enum PermObject {
  attendance('ATTENDANCE'),
  user('USER'),
  leave('LEAVE'),
  holiday('HOLIDAY'),
  region('REGION'),
  project('PROJECT'),
  module('MODULE'),
  roleConfig('ROLE_CONFIG'),
  userPermission('USER_PERMISSION'),
  notificationAdmin('NOTIFICATION_ADMIN');

  const PermObject(this.wire);

  /// The objectName string as the backend sends it.
  final String wire;
}

enum PermAction { create, read, update, delete }

class ObjectGrants extends Equatable {
  const ObjectGrants({
    this.create = false,
    this.read = false,
    this.update = false,
    this.delete = false,
  });

  final bool create;
  final bool read;
  final bool update;
  final bool delete;

  bool allows(PermAction action) => switch (action) {
        PermAction.create => create,
        PermAction.read => read,
        PermAction.update => update,
        PermAction.delete => delete,
      };

  factory ObjectGrants.fromJson(Map<String, dynamic> json) => ObjectGrants(
        create: json['create'] == true,
        read: json['read'] == true,
        update: json['update'] == true,
        delete: json['delete'] == true,
      );

  @override
  List<Object?> get props => [create, read, update, delete];
}

/// The caller's resolved permission profile —
/// GET /v1/w/role-configs/my-permissions. The single source of truth for
/// what this user can see and do; never persisted to disk (tenant/user
/// scoped, cheap to refetch).
class PermissionProfile extends Equatable {
  const PermissionProfile({
    required this.username,
    required this.name,
    required this.role,
    required this.tenantId,
    required this.scopeType,
    required this.grantsByObjectName,
    required this.fetchedAt,
  });

  final String username;

  /// Display name from the backend (e.g. "Prince Kumar") — the JWT often
  /// lacks a name claim, so this is the preferred source for showing who
  /// is logged in.
  final String name;

  final String role;
  final String tenantId;
  final String scopeType;

  /// Keyed by the raw backend objectName (upper case) — includes objects
  /// the app doesn't know yet.
  final Map<String, ObjectGrants> grantsByObjectName;

  final DateTime fetchedAt;

  bool can(PermObject object, PermAction action) =>
      grantsByObjectName[object.wire]?.allows(action) ?? false;

  /// Synthetic authority LEAVE_APPROVE (backend: LEAVE + update).
  bool get canApproveLeave => can(PermObject.leave, PermAction.update);

  /// Synthetic authority VIEW_ALL_ATTENDANCE (backend: ATTENDANCE + read).
  bool get canViewAllAttendance =>
      can(PermObject.attendance, PermAction.read);

  /// Checks an `OBJECTNAME_ACTION` authority string (e.g. 'REGION_CREATE'),
  /// mirroring the backend's hasAuthority(...) naming. Also accepts the two
  /// synthetic authorities.
  bool hasAuthority(String authority) {
    switch (authority) {
      case 'VIEW_ALL_ATTENDANCE':
        return canViewAllAttendance;
      case 'LEAVE_APPROVE':
        return canApproveLeave;
    }
    final idx = authority.lastIndexOf('_');
    if (idx <= 0) return false;
    final objectName = authority.substring(0, idx);
    final actionName = authority.substring(idx + 1).toLowerCase();
    final action = PermAction.values
        .where((a) => a.name == actionName)
        .firstOrNull;
    if (action == null) return false;
    final grants = grantsByObjectName[objectName];
    return grants?.allows(action) ?? false;
  }

  factory PermissionProfile.fromJson(Map<String, dynamic> json) {
    final grants = <String, ObjectGrants>{};
    final list = json['permissions'];
    if (list is List) {
      for (final entry in list) {
        if (entry is Map<String, dynamic>) {
          final name = entry['objectName']?.toString().toUpperCase();
          if (name != null && name.isNotEmpty) {
            grants[name] = ObjectGrants.fromJson(entry);
          }
        }
      }
    }
    return PermissionProfile(
      username: json['username']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      tenantId: json['tenantId']?.toString() ?? '',
      scopeType: json['scopeType']?.toString() ?? '',
      grantsByObjectName: grants,
      fetchedAt: DateTime.now(),
    );
  }

  @override
  List<Object?> get props =>
      [username, name, role, tenantId, scopeType, grantsByObjectName, fetchedAt];
}
