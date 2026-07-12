class ApiConfig {
  static const String _host = 'https://pds-app-production.up.railway.app';
  // static const String _host = 'http://192.168.29.161:8080';

  /// Mobile surface — all field-staff endpoints.
  static const String baseUrl = '$_host/v1/m';

  /// Web surface — approvals, permissions, admin endpoints.
  static const String webBaseUrl = '$_host/v1/w';
}
