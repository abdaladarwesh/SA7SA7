import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../storage/secure_storage_service.dart';
import '../utils/error_mapper.dart';
import 'api_error.dart';
import 'api_response.dart';

/// Shared HTTP client implementing the SA7SA7 OpenAPI 3.0.3 envelope,
/// bearer token injection, and error mapping.
class ApiClient {
  ApiClient({
    this.baseUrl = defaultBaseUrl,
    this.timeout = defaultTimeout,
    http.Client? httpClient,
    SecureStorageService? secureStorage,
    this.onUnauthorized,
  })  : _httpClient = httpClient ?? http.Client(),
        _secureStorage = secureStorage ?? SecureStorageService();

  static const String defaultBaseUrl = ApiConstants.baseUrl;
  static const Duration defaultTimeout = Duration(seconds: 15);

  final String baseUrl;
  final Duration timeout;
  final http.Client _httpClient;
  final SecureStorageService _secureStorage;

  /// Optional hook invoked when the server responds with HTTP 401.
  final void Function()? onUnauthorized;

  /// Sends an HTTP GET request.
  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    T Function(Object? json)? fromJsonT,
  }) {
    return _send<T>(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      fromJsonT: fromJsonT,
    );
  }

  /// Sends an HTTP POST request.
  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    T Function(Object? json)? fromJsonT,
  }) {
    return _send<T>(
      method: 'POST',
      path: path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      fromJsonT: fromJsonT,
    );
  }

  /// Sends an HTTP PATCH request.
  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    T Function(Object? json)? fromJsonT,
  }) {
    return _send<T>(
      method: 'PATCH',
      path: path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      fromJsonT: fromJsonT,
    );
  }

  /// Sends an HTTP PUT request.
  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    T Function(Object? json)? fromJsonT,
  }) {
    return _send<T>(
      method: 'PUT',
      path: path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      fromJsonT: fromJsonT,
    );
  }

  /// Sends an HTTP DELETE request.
  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    bool requiresAuth = true,
    T Function(Object? json)? fromJsonT,
  }) {
    return _send<T>(
      method: 'DELETE',
      path: path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      requiresAuth: requiresAuth,
      fromJsonT: fromJsonT,
    );
  }

  /// Releases underlying HTTP client resources.
  void close() => _httpClient.close();

  Future<ApiResponse<T>> _send<T>({
    required String method,
    required String path,
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    required bool requiresAuth,
    T Function(Object? json)? fromJsonT,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final requestHeaders = await _buildHeaders(
      extraHeaders: headers,
      hasBody: body != null,
      requiresAuth: requiresAuth,
    );

    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;
    try {
      final request = _dispatch(method, uri, requestHeaders, encodedBody);
      response = await request.timeout(timeout);
    } on TimeoutException {
      throw ApiError.fromNetwork(
        code: ErrorCodes.timeout,
        message: 'Request timed out after ${timeout.inSeconds}s.',
        path: uri.path,
      );
    } on SocketException {
      throw ApiError.fromNetwork(
        code: ErrorCodes.offline,
        message: 'No internet connection.',
        path: uri.path,
      );
    } on http.ClientException catch (e) {
      throw ApiError.fromNetwork(
        code: ErrorCodes.networkError,
        message: e.message,
        path: uri.path,
      );
    }

    return _handleResponse<T>(
      response: response,
      path: uri.path,
      fromJsonT: fromJsonT,
    );
  }

  Future<http.Response> _dispatch(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? encodedBody,
  ) {
    switch (method) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: encodedBody);
      case 'PUT':
        return _httpClient.put(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers, body: encodedBody);
      default:
        throw ArgumentError('Unsupported HTTP method: $method');
    }
  }

  Uri _buildUri(String path, Map<String, dynamic>? queryParameters) {
    final normalizedBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBase$normalizedPath');

    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }

    final stringParams = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null) {
        stringParams[key] = value.toString();
      }
    });

    if (stringParams.isEmpty) {
      return uri;
    }

    return uri.replace(queryParameters: stringParams);
  }

  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? extraHeaders,
    required bool hasBody,
    required bool requiresAuth,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (hasBody) 'Content-Type': 'application/json',
    };

    if (requiresAuth) {
      final token = await _secureStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }

    return headers;
  }

  ApiResponse<T> _handleResponse<T>({
    required http.Response response,
    required String path,
    T Function(Object? json)? fromJsonT,
  }) {
    final statusCode = response.statusCode;
    final decoded = _tryDecodeJson(response.body);

    if (statusCode >= 200 && statusCode < 300) {
      if (decoded == null) {
        return ApiResponse<T>(
          success: true,
          status: statusCode,
          message: 'Request completed successfully',
          timestamp: DateTime.now().toUtc(),
        );
      }
      return ApiResponse<T>.fromJson(decoded, fromJsonT);
    }

    final fallbackCode = _fallbackErrorCode(statusCode, decoded);

    if (statusCode == 401) {
      onUnauthorized?.call();
    }

    if (decoded != null) {
      throw ApiError.fromJson(
        decoded,
        fallbackStatus: statusCode,
        fallbackCode: fallbackCode,
        fallbackPath: path,
      );
    }

    throw ApiError.fromNetwork(
      code: fallbackCode,
      message: _defaultMessageForStatus(statusCode),
      status: statusCode,
      path: path,
    );
  }

  Map<String, dynamic>? _tryDecodeJson(String body) {
    if (body.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  String _fallbackErrorCode(int statusCode, Map<String, dynamic>? body) {
    switch (statusCode) {
      case 400:
        return ErrorCodes.validationError;
      case 401:
        return ErrorCodes.unauthorized;
      case 404:
        return ErrorCodes.notFound;
      case 409:
        if (body != null && body.containsKey('current_task')) {
          return ErrorCodes.versionConflict;
        }
        return ErrorCodes.duplicateResource;
      case 500:
      default:
        return ErrorCodes.internalError;
    }
  }

  String _defaultMessageForStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request';
      case 401:
        return 'Authentication required';
      case 404:
        return 'Resource not found';
      case 409:
        return 'Request conflicts with current resource state';
      case 500:
        return 'Internal server error';
      default:
        return 'Request failed with status $statusCode';
    }
  }
}
