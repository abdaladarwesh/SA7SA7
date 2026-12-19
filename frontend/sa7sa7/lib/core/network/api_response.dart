/// Standard success response envelope matching the SA7SA7 OpenAPI 3.0.3 spec:
/// `{ success, status, message, timestamp, data }`.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.status,
    required this.message,
    required this.timestamp,
    this.data,
  });

  final bool success;
  final int status;
  final String message;
  final DateTime timestamp;
  final T? data;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json, [
    T Function(Object? json)? fromJsonT,
  ]) {
    final rawData = json['data'];
    final T? parsedData;
    if (rawData == null) {
      parsedData = null;
    } else if (fromJsonT != null) {
      parsedData = fromJsonT(rawData);
    } else {
      parsedData = rawData as T;
    }

    return ApiResponse<T>(
      success: json['success'] as bool? ?? true,
      status: (json['status'] as num?)?.toInt() ?? 200,
      message: json['message'] as String? ?? '',
      timestamp: _parseTimestamp(json['timestamp']),
      data: parsedData,
    );
  }

  Map<String, dynamic> toJson([Object? Function(T value)? toJsonT]) {
    final currentData = data;
    return {
      'success': success,
      'status': status,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      if (currentData != null)
        'data': toJsonT != null ? toJsonT(currentData) : currentData,
    };
  }

  static DateTime _parseTimestamp(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw) ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }
}
