import 'package:equatable/equatable.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

/// The authenticated identity, decoded once from the access token.
///
/// Multi-tenant note: [tenantId] is display/cache-keying only — the server
/// always derives the tenant from the JWT itself.
class Session extends Equatable {
  const Session({
    required this.username,
    required this.role,
    required this.tenantId,
    required this.expiresAt,
    this.userId,
    this.name,
    this.isMockAllowed = false,
  });

  final String username;
  final String role;
  final String tenantId;
  final DateTime expiresAt;
  final String? userId;
  final String? name;
  final bool isMockAllowed;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Identity marker used to detect user/tenant switches between logins
  /// (triggers a local cache wipe when it changes).
  String get identityKey => '$tenantId::$username';

  factory Session.fromJwt(String accessToken) {
    final claims = JwtDecoder.decode(accessToken);

    String claimString(List<String> keys) {
      for (final k in keys) {
        final v = claims[k];
        if (v != null) return v.toString();
      }
      return '';
    }

    return Session(
      username: claimString(['username', 'sub']),
      role: claimString(['role', 'roles', 'roleName']),
      tenantId: claimString(['tenantId', 'tennentId']),
      userId: claims['id']?.toString(),
      name: claims['name']?.toString(),
      isMockAllowed: claims['mock'] == true,
      expiresAt: JwtDecoder.getExpirationDate(accessToken),
    );
  }

  @override
  List<Object?> get props =>
      [username, role, tenantId, expiresAt, userId, name, isMockAllowed];
}
