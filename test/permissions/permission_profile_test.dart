import 'package:flutter_test/flutter_test.dart';

import 'package:pds_app/features/permissions/models/permission_profile.dart';

// Mirrors GET /v1/w/role-configs/my-permissions from the API reference.
final _managerJson = <String, dynamic>{
  'username': 'pm.rakesh@acmepower.in',
  'role': 'PROJECT_MANAGER',
  'tenantId': 1,
  'scopeType': 'PROJECT_ONLY',
  'permissions': [
    {
      'objectName': 'ATTENDANCE',
      'create': false,
      'read': true,
      'update': false,
      'delete': false,
    },
    {
      'objectName': 'LEAVE',
      'create': false,
      'read': true,
      'update': true,
      'delete': false,
    },
    // Unknown object from a future backend version — must be tolerated.
    {
      'objectName': 'FUTURE_THING',
      'create': true,
      'read': true,
      'update': true,
      'delete': true,
    },
  ],
};

void main() {
  group('PermissionProfile.fromJson', () {
    test('parses profile fields and grants', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.username, 'pm.rakesh@acmepower.in');
      expect(p.role, 'PROJECT_MANAGER');
      expect(p.tenantId, '1');
      expect(p.scopeType, 'PROJECT_ONLY');
      expect(p.can(PermObject.leave, PermAction.read), isTrue);
      expect(p.can(PermObject.leave, PermAction.update), isTrue);
      expect(p.can(PermObject.leave, PermAction.delete), isFalse);
      expect(p.can(PermObject.attendance, PermAction.create), isFalse);
    });

    test('ungranted objects resolve to no access', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.can(PermObject.region, PermAction.create), isFalse);
      expect(p.can(PermObject.userPermission, PermAction.read), isFalse);
    });

    test('unknown objectNames are preserved but unreachable via can()', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.grantsByObjectName.containsKey('FUTURE_THING'), isTrue);
      expect(p.hasAuthority('FUTURE_THING_CREATE'), isTrue);
    });
  });

  group('synthetic authorities (backend doc)', () {
    test('LEAVE_APPROVE = LEAVE + update', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.canApproveLeave, isTrue);
      expect(p.hasAuthority('LEAVE_APPROVE'), isTrue);
    });

    test('VIEW_ALL_ATTENDANCE = ATTENDANCE + read', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.canViewAllAttendance, isTrue);
      expect(p.hasAuthority('VIEW_ALL_ATTENDANCE'), isTrue);
    });
  });

  group('hasAuthority OBJECT_ACTION strings', () {
    test('matches backend authority naming', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.hasAuthority('LEAVE_UPDATE'), isTrue);
      expect(p.hasAuthority('LEAVE_DELETE'), isFalse);
      expect(p.hasAuthority('REGION_CREATE'), isFalse);
      expect(p.hasAuthority('ATTENDANCE_READ'), isTrue);
    });

    test('multi-underscore object names resolve correctly', () {
      final p = PermissionProfile.fromJson({
        'username': 'a',
        'role': 'ORG_ADMIN',
        'tenantId': 1,
        'scopeType': 'GLOBAL',
        'permissions': [
          {
            'objectName': 'NOTIFICATION_ADMIN',
            'create': false,
            'read': true,
            'update': true,
            'delete': false,
          },
        ],
      });
      expect(p.hasAuthority('NOTIFICATION_ADMIN_UPDATE'), isTrue);
      expect(p.hasAuthority('NOTIFICATION_ADMIN_READ'), isTrue);
      expect(p.hasAuthority('NOTIFICATION_ADMIN_DELETE'), isFalse);
    });

    test('garbage input is false, never throws', () {
      final p = PermissionProfile.fromJson(_managerJson);
      expect(p.hasAuthority(''), isFalse);
      expect(p.hasAuthority('LEAVE'), isFalse);
      expect(p.hasAuthority('_UPDATE'), isFalse);
      expect(p.hasAuthority('LEAVE_FROBNICATE'), isFalse);
    });
  });
}
