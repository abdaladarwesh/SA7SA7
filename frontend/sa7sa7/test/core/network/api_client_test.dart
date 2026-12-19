import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sa7sa7/core/network/api_client.dart';
import 'package:sa7sa7/core/network/api_error.dart';
import 'package:sa7sa7/core/network/api_response.dart';
import 'package:sa7sa7/core/storage/secure_storage_service.dart';
import 'package:sa7sa7/core/utils/error_mapper.dart';

class _InMemorySecureStorageService extends SecureStorageService {
  String? _token;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> clearToken() async => _token = null;
}

void main() {
  late _InMemorySecureStorageService storage;

  setUp(() {
    storage = _InMemorySecureStorageService();
  });

  group('ApiResponse', () {
    test('parses standard envelope with typed data', () {
      final json = {
        'success': true,
        'status': 200,
        'message': 'Request completed successfully',
        'timestamp': '2026-12-19T12:00:00Z',
        'data': {'task_id': 42, 'task_title': 'Revise Chapter 4'},
      };

      final response = ApiResponse<Map<String, dynamic>>.fromJson(
        json,
        (raw) => Map<String, dynamic>.from(raw as Map),
      );

      expect(response.success, isTrue);
      expect(response.status, 200);
      expect(response.message, 'Request completed successfully');
      expect(response.timestamp, DateTime.utc(2026, 12, 19, 12));
      expect(response.data?['task_id'], 42);
    });

    test('parses empty envelope', () {
      final response = ApiResponse<Object?>.fromJson({
        'success': true,
        'status': 200,
        'message': 'Task deleted',
        'timestamp': '2026-12-19T12:00:00Z',
      });

      expect(response.success, isTrue);
      expect(response.data, isNull);
    });
  });

  group('ApiError', () {
    test('parses OpenAPI field_errors format', () {
      final error = ApiError.fromJson({
        'success': false,
        'status': 400,
        'message': 'Validation failed',
        'timestamp': '2026-12-19T12:00:00Z',
        'error': {
          'code': 'VALIDATION_ERROR',
          'path': '/api/v1/tasks',
          'field_errors': [
            {'field': 'task_title', 'message': 'must not be blank'},
          ],
        },
      });

      expect(error, isNot(isA<VersionConflictApiError>()));
      expect(error.status, 400);
      expect(error.error.code, 'VALIDATION_ERROR');
      expect(error.error.path, '/api/v1/tasks');
      expect(error.error.fieldErrors, hasLength(1));
      expect(error.error.fieldErrors.first.field, 'task_title');
      expect(error.error.fieldErrors.first.message, 'must not be blank');
    });

    test('parses current backend fieldsErrors fallback format', () {
      final error = ApiError.fromJson({
        'success': false,
        'status': 400,
        'message': 'Invalid request',
        'timestamp': '2026-12-19T12:00:00Z',
        'error': {
          'code': 'VALIDATION_ERROR',
          'path': '/api/v1/tasks',
          'fieldsErrors': [
            {'task_title': 'must not be blank'},
          ],
        },
      });

      expect(error.error.fieldErrors.first.field, 'task_title');
      expect(error.error.fieldErrors.first.message, 'must not be blank');
    });

    test('returns VersionConflictApiError when current_task is present', () {
      final error = ApiError.fromJson({
        'success': false,
        'status': 409,
        'message': 'Version conflict',
        'timestamp': '2026-12-19T12:00:00Z',
        'error': {
          'code': 'VERSION_CONFLICT',
          'path': '/api/v1/tasks/7',
        },
        'current_task': {
          'task_id': 7,
          'version': 3,
          'task_title': 'Updated elsewhere',
        },
      });

      expect(error, isA<VersionConflictApiError>());
      final conflict = error as VersionConflictApiError;
      expect(conflict.currentTask?['version'], 3);
      expect(conflict.currentTask?['task_title'], 'Updated elsewhere');
    });

    test('parses SecurityModule ErrorResponse format', () {
      final error = ApiError.fromJson(
        {
          'status': 400,
          'errorCode': 'VALIDATION_FAILED',
          'message': 'Validation failed for fields: {email=must be valid}',
          'error': '400 BAD_REQUEST',
          'timeStamp': '2026-12-19T12:00:00Z',
        },
        fallbackPath: '/api/v1/auth/login',
      );

      expect(error.status, 400);
      expect(error.error.code, 'VALIDATION_FAILED');
      expect(error.error.path, '/api/v1/auth/login');
      expect(error.timestamp, DateTime.utc(2026, 12, 19, 12));
      expect(
        ErrorMapper.toUserMessage(error),
        'Please check the entered details and try again.',
      );
    });
  });

  group('ApiClient', () {
    test('attaches Authorization Bearer token and query parameters', () async {
      await storage.saveToken('jwt-token-123');

      late http.Request captured;
      final client = ApiClient(
        secureStorage: storage,
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'success': true,
              'status': 200,
              'message': 'OK',
              'timestamp': '2026-12-19T12:00:00Z',
              'data': {'items': []},
            }),
            200,
          );
        }),
      );

      final result = await client.get<Map<String, dynamic>>(
        '/tasks',
        queryParameters: {'page': 0, 'size': 20, 'status_id': null},
        fromJsonT: (raw) => Map<String, dynamic>.from(raw as Map),
      );

      expect(captured.headers['Authorization'], 'Bearer jwt-token-123');
      expect(captured.url.queryParameters, {'page': '0', 'size': '20'});
      expect(result.success, isTrue);
      client.close();
    });

    test('triggers onUnauthorized callback on HTTP 401', () async {
      var unauthorizedCalled = false;
      final client = ApiClient(
        secureStorage: storage,
        onUnauthorized: () => unauthorizedCalled = true,
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'status': 401,
              'message': 'Missing or invalid JWT token',
              'timestamp': '2026-12-19T12:00:00Z',
              'error': {'code': 'UNAUTHORIZED', 'path': '/api/v1/tasks'},
            }),
            401,
          );
        }),
      );

      await expectLater(
        () => client.get<void>('/tasks'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.status, 'status', 401)
              .having((e) => e.error.code, 'code', ErrorCodes.unauthorized),
        ),
      );
      expect(unauthorizedCalled, isTrue);
      client.close();
    });

    test('maps 409 conflict with current_task to VersionConflictApiError', () async {
      final client = ApiClient(
        secureStorage: storage,
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'status': 409,
              'message': 'Stale version',
              'timestamp': '2026-12-19T12:00:00Z',
              'error': {'code': 'VERSION_CONFLICT', 'path': '/api/v1/tasks/1'},
              'current_task': {'task_id': 1, 'version': 2},
            }),
            409,
          );
        }),
      );

      await expectLater(
        () => client.patch<void>('/tasks/1', body: {'version': 1}),
        throwsA(isA<VersionConflictApiError>()),
      );
      client.close();
    });

    test('maps timeout and offline errors cleanly', () async {
      final timeoutClient = ApiClient(
        secureStorage: storage,
        timeout: const Duration(milliseconds: 20),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('', 200);
        }),
      );

      await expectLater(
        () => timeoutClient.get<void>('/tasks'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.error.code, 'code', ErrorCodes.timeout),
        ),
      );
      timeoutClient.close();

      final offlineClient = ApiClient(
        secureStorage: storage,
        httpClient: MockClient((_) async {
          throw const SocketException('No internet');
        }),
      );

      await expectLater(
        () => offlineClient.get<void>('/tasks'),
        throwsA(
          isA<ApiError>()
              .having((e) => e.error.code, 'code', ErrorCodes.offline),
        ),
      );
      offlineClient.close();
    });
  });

  group('ErrorMapper', () {
    test('maps all OpenAPI ErrorDetail codes to user-friendly messages', () {
      expect(
        ErrorMapper.fromCode(
          ErrorCodes.validationError,
          fieldErrors: const [
            FieldError(field: 'task_title', message: 'must not be blank'),
          ],
        ),
        'Please check your input (task_title: must not be blank).',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.unauthorized),
        'Your session has expired. Please sign in again.',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.notFound),
        'The requested item could not be found.',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.duplicateResource),
        'This item already exists.',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.versionConflict),
        'This item was updated elsewhere. Please refresh and try again.',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.internalError),
        'Something went wrong on our end. Please try again later.',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.timeout),
        'The request timed out. Please check your connection and try again.',
      );
      expect(
        ErrorMapper.fromCode(ErrorCodes.offline),
        'You appear to be offline. Please check your internet connection.',
      );
    });
  });
}
