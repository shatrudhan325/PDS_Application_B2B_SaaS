import 'package:dio/dio.dart';

import 'api_exception.dart';

/// Marker put on requests whose endpoint is permission-guarded server-side.
/// Enables the 500-means-maybe-403 mapping below.
const String kAuthzExtra = 'authz';

/// The generic body GlobalExceptionHandler returns when an @PreAuthorize
/// denial falls through to the catch-all handler (backend known issue:
/// authz failures surface as 500 instead of 403).
const String _kGenericServerError = 'An unexpected error occurred';

/// Extracts a human message from either backend error convention:
/// Convention A: JSON `{"exception": "...", "httpStatus": "..."}` (ApiError)
/// Convention B: a bare plain-text string body.
String extractBackendMessage(dynamic body, {String fallback = ''}) {
  if (body is Map) {
    final m = body['exception'] ?? body['message'] ?? body['error'];
    if (m is String && m.isNotEmpty) return m;
  }
  if (body is String && body.trim().isNotEmpty) return body.trim();
  return fallback;
}

/// Central mapping from a DioException to the app's ApiException taxonomy.
ApiException mapDioError(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return const NetworkException();
    default:
      break;
  }

  final response = e.response;
  if (response == null) return const NetworkException();

  final status = response.statusCode ?? 0;
  final message = extractBackendMessage(
    response.data,
    fallback: 'Request failed ($status)',
  );
  final isAuthzGuarded = e.requestOptions.extra[kAuthzExtra] == true;

  switch (status) {
    case 400:
      return ValidationException(message);
    case 401:
      return UnauthorizedException(message);
    case 403:
      return ForbiddenException(message);
    case 404:
      return NotFoundException(message);
    case 422:
      return UnprocessableException(message);
    default:
      if (status >= 500) {
        // Backend quirk: @PreAuthorize denial comes back as a generic 500.
        // On an authz-guarded request, treat it as a low-confidence 403.
        if (isAuthzGuarded && message == _kGenericServerError) {
          return const ForbiddenException(
            'You may not have permission for this action',
            confident: false,
          );
        }
        return ServerException(message);
      }
      return ServerException(message);
  }
}
