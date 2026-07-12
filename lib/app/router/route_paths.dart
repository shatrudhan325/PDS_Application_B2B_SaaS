/// Every route path in the app. Paths (except splash/login/forbidden)
/// must have a matching entry in the destination registry.
abstract final class RoutePaths {
  static const splash = '/splash';
  static const login = '/login';
  static const forbidden = '/forbidden';

  static const dashboard = '/dashboard';
  static const attendance = '/attendance';
  static const attendanceHistory = '/attendance/history';
  static const tagLocation = '/tag-location';
  static const leaveRequest = '/leave/request';
  static const leaveStatus = '/leave/status';
  static const leaveApprovals = '/leave/approvals';
  static const notifications = '/notifications';
  static const qrScanner = '/qr';
  static const ticket = '/ticket';
  static const map = '/map';
  static const profile = '/profile';
}
