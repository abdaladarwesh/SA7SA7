/// Centralized API base URL and relative endpoint paths.
abstract final class ApiConstants {
  /// Base URL for the SA7SA7 backend API.
  static const String baseUrl = 'http://192.168.100.28:8080/api/v1';

  // ── Auth endpoints (relative to [baseUrl]) ─────────────────────────
  static const String loginPath = '/auth/login';
  static const String signUpPath = '/auth/signup';
  static const String otpLoginPath = '/auth/otp/login';
  static const String otpValidatePath = '/auth/otp/validate';
  static const String refreshPath = '/auth/refresh';
}
