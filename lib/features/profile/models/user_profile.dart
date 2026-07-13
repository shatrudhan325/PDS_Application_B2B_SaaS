import 'package:equatable/equatable.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

/// Profile fields decoded from the access token — same claims the legacy
/// TokenDecoder read (name/firstName+lastName, email, mobile/phone, role).
class UserProfile extends Equatable {
  const UserProfile({
    required this.fullName,
    required this.username,
    required this.email,
    required this.mobile,
    required this.role,
  });

  final String fullName;
  final String username;
  final String email;
  final String mobile;
  final String role;

  String get initials => fullName
      .split(' ')
      .where((e) => e.isNotEmpty)
      .map((e) => e[0])
      .take(2)
      .join()
      .toUpperCase();

  factory UserProfile.fromToken(String token) {
    final claims = JwtDecoder.decode(token);

    String? str(Object? v) => v?.toString();

    final firstName = claims['firstName'];
    final lastName = claims['lastName'];
    final fullName = (firstName != null || lastName != null)
        ? '${firstName ?? ''} ${lastName ?? ''}'.trim()
        : str(claims['name']) ?? 'User';

    final username = str(claims['name']) ??
        str(claims['username']) ??
        str(claims['sub']) ??
        '';

    final roles = claims['roles'] ?? claims['role'] ?? claims['roleName'];
    final role = roles is List
        ? roles.map((r) => r.toString()).join(', ')
        : roles?.toString() ?? '';

    return UserProfile(
      fullName: fullName.isEmpty ? 'User' : fullName,
      username: username,
      email: str(claims['email']) ?? '-',
      mobile: str(claims['mobile']) ?? str(claims['phone']) ?? '-',
      role: role,
    );
  }

  @override
  List<Object?> get props => [fullName, username, email, mobile, role];
}
