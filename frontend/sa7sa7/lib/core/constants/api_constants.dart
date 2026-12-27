/// Centralized API base URL and relative endpoint paths.
abstract final class ApiConstants {
  /// Base URL for the SA7SA7 backend API.
  /// Defaults to the Windows Mobile Hotspot gateway (`192.168.137.1`).
  /// Override anytime with `--dart-define=API_BASE_URL=<url>`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.137.1:8080/api/v1',
  );

  // ── Auth endpoints (relative to [baseUrl]) ─────────────────────────
  static const String loginPath = '/auth/login';
  static const String signUpPath = '/auth/signup';
  static const String otpLoginPath = '/auth/otp/login';
  static const String otpValidatePath = '/auth/otp/validate';
  static const String refreshPath = '/auth/refresh';

  // ── Lookup endpoints (relative to [baseUrl]) ───────────────────────
  static const String prioritiesPath = '/lookups/priorities';
  static const String typesPath = '/lookups/types';
  static const String statusesPath = '/lookups/statuses';
  static const String sourcesPath = '/lookups/sources';

  // ── Task endpoints (relative to [baseUrl]) ─────────────────────────
  static const String tasksPath = '/tasks';
  static const String batchTasksPath = '/tasks/batch';

  static String taskByIdPath(String taskId) => '$tasksPath/$taskId';
  static String subtasksPath(String taskId) => '$tasksPath/$taskId/subtasks';
}
