/// A single field validation error from the SA7SA7 OpenAPI 3.0.3 spec:
/// `{ field, message }`.
class FieldError {
  const FieldError({
    required this.field,
    required this.message,
  });

  final String field;
  final String message;

  factory FieldError.fromJson(Map<String, dynamic> json) {
    // OpenAPI spec format: { "field": "task_title", "message": "must not be blank" }
    if (json.containsKey('field') && json.containsKey('message')) {
      return FieldError(
        field: json['field']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
      );
    }

    // Fallback for current Spring handler format: { "task_title": "must not be blank" }
    if (json.isNotEmpty) {
      final entry = json.entries.first;
      return FieldError(
        field: entry.key,
        message: entry.value?.toString() ?? '',
      );
    }

    return const FieldError(field: '', message: '');
  }

  Map<String, dynamic> toJson() => {
        'field': field,
        'message': message,
      };
}

/// Error metadata nested inside [ApiError]:
/// `{ code, path, field_errors[] }`.
class ErrorDetail {
  const ErrorDetail({
    required this.code,
    required this.path,
    this.fieldErrors = const [],
  });

  final String code;
  final String path;
  final List<FieldError> fieldErrors;

  factory ErrorDetail.fromJson(
    Map<String, dynamic> json, {
    String fallbackCode = 'INTERNAL_ERROR',
    String fallbackPath = '',
  }) {
    // Prefer OpenAPI `field_errors`; fall back to current backend `fieldsErrors`.
    final rawFieldErrors = json['field_errors'] ?? json['fieldsErrors'];
    final parsedFieldErrors = <FieldError>[];
    if (rawFieldErrors is List) {
      for (final item in rawFieldErrors) {
        if (item is Map<String, dynamic>) {
          parsedFieldErrors.add(FieldError.fromJson(item));
        } else if (item is Map) {
          parsedFieldErrors.add(
            FieldError.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return ErrorDetail(
      code: (json['code'] as String?)?.isNotEmpty == true
          ? json['code'] as String
          : fallbackCode,
      path: json['path'] as String? ?? fallbackPath,
      fieldErrors: parsedFieldErrors,
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'path': path,
        if (fieldErrors.isNotEmpty)
          'field_errors': fieldErrors.map((e) => e.toJson()).toList(),
      };
}

/// Standard error response envelope matching the SA7SA7 OpenAPI 3.0.3 spec:
/// `{ success, status, message, timestamp, error: { code, path, field_errors[] } }`.
class ApiError implements Exception {
  const ApiError({
    required this.success,
    required this.status,
    required this.message,
    required this.timestamp,
    required this.error,
  });

  final bool success;
  final int status;
  final String message;
  final DateTime timestamp;
  final ErrorDetail error;

  /// Parses an [ApiError] (or [VersionConflictApiError] when `current_task`
  /// is present or `error.code == 'VERSION_CONFLICT'`).
  factory ApiError.fromJson(
    Map<String, dynamic> json, {
    int? fallbackStatus,
    String fallbackCode = 'INTERNAL_ERROR',
    String fallbackPath = '',
  }) {
    final status = (json['status'] as num?)?.toInt() ?? fallbackStatus ?? 500;
    final rawError = json['error'];
    final topLevelErrorCode = json['errorCode'] as String?;
    final effectiveFallbackCode =
        (topLevelErrorCode != null && topLevelErrorCode.isNotEmpty)
            ? topLevelErrorCode
            : fallbackCode;

    final errorDetail = rawError is Map<String, dynamic>
        ? ErrorDetail.fromJson(
            rawError,
            fallbackCode: effectiveFallbackCode,
            fallbackPath: fallbackPath,
          )
        : rawError is Map
            ? ErrorDetail.fromJson(
                Map<String, dynamic>.from(rawError),
                fallbackCode: effectiveFallbackCode,
                fallbackPath: fallbackPath,
              )
            : ErrorDetail(code: effectiveFallbackCode, path: fallbackPath);

    final rawTimestamp = json['timestamp'] ?? json['timeStamp'];
    final timestamp = rawTimestamp is String && rawTimestamp.isNotEmpty
        ? DateTime.tryParse(rawTimestamp) ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();

    final message = json['message'] as String? ?? 'An unexpected error occurred';

    final rawCurrentTask = json['current_task'];
    if (rawCurrentTask != null || errorDetail.code == 'VERSION_CONFLICT') {
      final currentTask = rawCurrentTask is Map<String, dynamic>
          ? rawCurrentTask
          : rawCurrentTask is Map
              ? Map<String, dynamic>.from(rawCurrentTask)
              : null;

      return VersionConflictApiError(
        success: json['success'] as bool? ?? false,
        status: status,
        message: message,
        timestamp: timestamp,
        error: errorDetail,
        currentTask: currentTask,
      );
    }

    return ApiError(
      success: json['success'] as bool? ?? false,
      status: status,
      message: message,
      timestamp: timestamp,
      error: errorDetail,
    );
  }

  /// Creates an [ApiError] for client-side failures (timeouts, offline, etc.).
  factory ApiError.fromNetwork({
    required String code,
    required String message,
    int status = 0,
    String path = '',
  }) {
    return ApiError(
      success: false,
      status: status,
      message: message,
      timestamp: DateTime.now().toUtc(),
      error: ErrorDetail(code: code, path: path),
    );
  }

  Map<String, dynamic> toJson() => {
        'success': success,
        'status': status,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'error': error.toJson(),
      };

  @override
  String toString() =>
      'ApiError(status: $status, code: ${error.code}, message: $message, path: ${error.path})';
}

/// 409 optimistic locking conflict error carrying the server's `current_task`
/// snapshot so callers can reconcile stale client state.
class VersionConflictApiError extends ApiError {
  const VersionConflictApiError({
    required super.success,
    required super.status,
    required super.message,
    required super.timestamp,
    required super.error,
    this.currentTask,
  });

  /// Raw `current_task` JSON matching the OpenAPI `TaskResponse` schema.
  final Map<String, dynamic>? currentTask;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        if (currentTask != null) 'current_task': currentTask,
      };

  @override
  String toString() =>
      'VersionConflictApiError(status: $status, code: ${error.code}, message: $message, hasCurrentTask: ${currentTask != null})';
}
