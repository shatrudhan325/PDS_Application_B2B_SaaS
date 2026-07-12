import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pds_app/core/network/api_exception.dart';
import 'package:pds_app/core/network/error_mapper.dart';

DioException _dioError({
  int? status,
  dynamic body,
  DioExceptionType type = DioExceptionType.badResponse,
  bool authz = false,
}) {
  final options = RequestOptions(path: '/x', extra: {if (authz) 'authz': true});
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  group('extractBackendMessage', () {
    test('reads JSON ApiError convention', () {
      expect(
        extractBackendMessage({'exception': 'Username not found'}),
        'Username not found',
      );
    });

    test('reads plain-text convention verbatim', () {
      expect(
        extractBackendMessage("Today's Attendance not found for x@test.com"),
        "Today's Attendance not found for x@test.com",
      );
    });

    test('falls back when body is unusable', () {
      expect(extractBackendMessage(null, fallback: 'fb'), 'fb');
      expect(extractBackendMessage(<String, dynamic>{}, fallback: 'fb'), 'fb');
    });
  });

  group('mapDioError', () {
    test('timeouts and connection errors → NetworkException', () {
      expect(
        mapDioError(_dioError(type: DioExceptionType.connectionTimeout)),
        isA<NetworkException>(),
      );
      expect(
        mapDioError(_dioError(type: DioExceptionType.connectionError)),
        isA<NetworkException>(),
      );
    });

    test('status codes map to typed exceptions', () {
      expect(mapDioError(_dioError(status: 400, body: {'exception': 'bad'})),
          isA<ValidationException>());
      expect(mapDioError(_dioError(status: 401)), isA<UnauthorizedException>());
      expect(mapDioError(_dioError(status: 403)), isA<ForbiddenException>());
      expect(mapDioError(_dioError(status: 404, body: 'No Data found')),
          isA<NotFoundException>());
      expect(mapDioError(_dioError(status: 422)), isA<UnprocessableException>());
      expect(mapDioError(_dioError(status: 500)), isA<ServerException>());
    });

    test('403-as-500 quirk: generic 500 on authz-guarded call → low-confidence Forbidden', () {
      final e = mapDioError(_dioError(
        status: 500,
        body: {'exception': 'An unexpected error occurred'},
        authz: true,
      ));
      expect(e, isA<ForbiddenException>());
      expect((e as ForbiddenException).confident, isFalse);
    });

    test('generic 500 without authz marker stays ServerException', () {
      final e = mapDioError(_dioError(
        status: 500,
        body: {'exception': 'An unexpected error occurred'},
      ));
      expect(e, isA<ServerException>());
    });

    test('specific 500 on authz call stays ServerException', () {
      final e = mapDioError(_dioError(
        status: 500,
        body: {'exception': 'DB connection refused'},
        authz: true,
      ));
      expect(e, isA<ServerException>());
    });
  });
}
