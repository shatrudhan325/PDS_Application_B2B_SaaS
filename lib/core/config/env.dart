/// App environment configuration.
///
/// Host can be overridden at build time:
///   flutter run --dart-define=API_HOST=http://192.168.29.161:8080
class AppEnv {
  const AppEnv._({required this.host});

  final String host;

  /// Mobile surface — field-staff endpoints (`/v1/m`).
  String get mobileBase => '$host/v1/m';

  /// Web surface — approvals, permissions, admin endpoints (`/v1/w`).
  String get webBase => '$host/v1/w';

  /// Version sent as `applicationVersion` on login.
  ///
  /// Pinned to '1.0.1' because the production backend's version gate
  /// rejects anything else — verified live 2026-07-11: sending the real
  /// PackageInfo version 1.0.2 returned 400 "Please update the app to the
  /// latest version V-1.0.1" (the gate appears to compare for equality,
  /// not minimum). Once the backend accepts newer versions, drop this pin
  /// (empty value = send the real PackageInfo version), or override per
  /// build: --dart-define=APP_VERSION_OVERRIDE=x.y.z
  static const String appVersionOverride = String.fromEnvironment(
    'APP_VERSION_OVERRIDE',
    defaultValue: '1.0.1',
  );

  static const AppEnv current = AppEnv._(
    host: String.fromEnvironment(
      'API_HOST',
      defaultValue:
          //'https://pds-app-production.up.railway.app',
          'https://live.trinetra.co',
    ),
  );
}
