// UNUSED — commented out 2026-07-13, no remaining imports anywhere in the app.
// Superseded during the GetX -> flutter_bloc re-architecture. Safe to delete;
// kept here (disabled) for reference. See MEMORY.md / pds-app-rearchitecture notes.
/*
import 'package:jwt_decoder/jwt_decoder.dart';
import 'token_store.dart';

class TokenDecoder {
  static Future<Map<String, dynamic>?> _decode() async {
    final token = await TokenStorage.getAccessToken();
    if (token == null || token.isEmpty) return null;

    try {
      return JwtDecoder.decode(token);
    } catch (e) {
      print("JWT decode error: $e");
      return null;
    }
  }

  static Future<String?> getUserName() async {
    final decoded = await _decode();
    if (decoded == null) return null;

    if (decoded.containsKey('name')) return decoded['name']?.toString();
    if (decoded.containsKey('username')) return decoded['username']?.toString();
    if (decoded.containsKey('sub')) return decoded['sub']?.toString();
    return null;
  }

  static Future<String?> getRole() async {
    final decoded = await _decode();
    if (decoded == null) return null;

    final dynamic roles =
        decoded['roles'] ?? decoded['role'] ?? decoded['roleName'];

    if (roles == null) return null;

    if (roles is String) {
      return roles;
    } else if (roles is List) {
      return roles.map((r) => r.toString()).join(', ');
    } else {
      return roles.toString();
    }
  }

  /// Get User ID (Optional helper)
  static Future<String?> getUserId() async {
    final decoded = await _decode();
    if (decoded == null) return null;
    return decoded['id']?.toString();
  }

  /// Full Name (supports firstName + lastName OR name)
  static Future<String?> getFullName() async {
    final decoded = await _decode();
    if (decoded == null) return null;

    final firstName = decoded['firstName'];
    final lastName = decoded['lastName'];

    if (firstName != null || lastName != null) {
      return "${firstName ?? ''} ${lastName ?? ''}".trim();
    }

    return decoded['name']?.toString();
  }

  /// Email
  static Future<String?> getEmail() async {
    final decoded = await _decode();
    if (decoded == null) return null;
    return decoded['email']?.toString();
  }

  static Future<String?> getrole() async {
    final decoded = await _decode();
    if (decoded == null) return null;
    return decoded['roles']?.toString();
  }

  static Future<bool> getMockAllowed() async {
    final decoded = await _decode();
    if (decoded == null) return false;
    return decoded['mock'] == true;
  }

  /// Mobile / Phone
  static Future<String?> getMobile() async {
    final decoded = await _decode();
    if (decoded == null) return null;

    return decoded['mobile']?.toString() ?? decoded['phone']?.toString();
  }
}
*/
