import '../network/api_error.dart';

/// Error codes defined in the SA7SA7 OpenAPI 3.0.3 spec plus client network codes.
abstract final class ErrorCodes {
  static const String validationError = 'VALIDATION_ERROR';
  static const String unauthorized = 'UNAUTHORIZED';
  static const String notFound = 'NOT_FOUND';
  static const String duplicateResource = 'DUPLICATE_RESOURCE';
  static const String versionConflict = 'VERSION_CONFLICT';
  static const String internalError = 'INTERNAL_ERROR';

  // Client-side network codes
  static const String timeout = 'TIMEOUT';
  static const String offline = 'OFFLINE';
  static const String networkError = 'NETWORK_ERROR';
}

/// Converts [ApiError] / [ErrorDetail.code] into user-friendly messages.
abstract final class ErrorMapper {
  /// Returns a user-friendly message for the given [ApiError].
  static String toUserMessage(ApiError error) {
    return fromCode(
      error.error.code,
      fallbackMessage: error.message,
      fieldErrors: error.error.fieldErrors,
    );
  }

  /// Converts an `ErrorDetail.code` into a user-friendly message.
  static String fromCode(
    String code, {
    String? fallbackMessage,
    List<FieldError> fieldErrors = const [],
  }) {
    switch (code.toUpperCase()) {
      case ErrorCodes.validationError:
      case 'VALIDATION_FAILED':
        if (fieldErrors.isNotEmpty) {
          final details = fieldErrors
              .where((e) => e.message.isNotEmpty)
              .map((e) => e.field.isNotEmpty ? '${e.field}: ${e.message}' : e.message)
              .join(', ');
          if (details.isNotEmpty) {
            return 'Please check your input ($details).';
          }
        }
        return 'Please check the entered details and try again.';

      case ErrorCodes.unauthorized:
        return 'Your session has expired. Please sign in again.';

      case ErrorCodes.notFound:
        return 'The requested item could not be found.';

      case ErrorCodes.duplicateResource:
        return 'This item already exists.';

      case ErrorCodes.versionConflict:
        return 'This item was updated elsewhere. Please refresh and try again.';

      case ErrorCodes.internalError:
        return 'Something went wrong on our end. Please try again later.';

      case ErrorCodes.timeout:
        return 'The request timed out. Please check your connection and try again.';

      case ErrorCodes.offline:
        return 'You appear to be offline. Please check your internet connection.';

      case ErrorCodes.networkError:
        return 'Unable to reach the server. Please try again.';

      default:
        if (fallbackMessage != null && fallbackMessage.trim().isNotEmpty) {
          return fallbackMessage;
        }
        return 'An unexpected error occurred. Please try again.';
    }
  }
}
