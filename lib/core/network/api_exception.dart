/// Unified error taxonomy for every backend call.
///
/// Repositories throw ONLY these; UI never inspects Dio errors or raw
/// response bodies. See error_mapper.dart for the mapping rules covering
/// both backend error conventions.
sealed class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// 401 after the refresh attempt (or no usable session).
class UnauthorizedException extends ApiException {
  const UnauthorizedException([super.message = 'Session expired']);
}

/// 403, or the backend's 403-as-500 quirk on permission-guarded calls.
class ForbiddenException extends ApiException {
  const ForbiddenException(super.message, {this.confident = true});

  /// False when inferred from a generic 500 on an authz-guarded request
  /// (the @PreAuthorize-denial-returns-500 backend bug) — treat as
  /// "probably no permission" and refetch the profile to confirm.
  final bool confident;
}

/// 400 — validation, including the min-app-version rejection on login.
class ValidationException extends ApiException {
  const ValidationException(super.message);
}

/// 404 — including the plain-text-body convention ("No Data found").
class NotFoundException extends ApiException {
  const NotFoundException(super.message);
}

/// 422 and other unprocessable business-rule rejections.
class UnprocessableException extends ApiException {
  const UnprocessableException(super.message);
}

/// Genuine 5xx.
class ServerException extends ApiException {
  const ServerException([super.message = 'Something went wrong']);
}

/// Timeout / no connectivity — never treated as an auth failure.
class NetworkException extends ApiException {
  const NetworkException([super.message = 'Cannot connect to the server']);
}

/// Known backend bug: POST /v1/m/auth/login returns 200 with a null body
/// on wrong password / wrong device / wrong phone number.
class NullBodyLoginException extends ApiException {
  const NullBodyLoginException()
      : super('Invalid credentials or unrecognized device');
}
