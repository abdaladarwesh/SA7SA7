import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/utils/error_mapper.dart';

/// Handles authentication requests and JWT persistence for SA7SA7.
class AuthService {
  AuthService({
    required this._apiClient,
    required this._secureStorage,
  });

  final ApiClient _apiClient;
  final SecureStorageService _secureStorage;

  /// Returns `true` when a non-empty access token is stored locally.
  Future<bool> isLoggedIn() async {
    final token = await _secureStorage.getToken();
    return token != null && token.isNotEmpty;
  }

  /// Signs in with email and password and saves the returned JWT access token.
  Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiConstants.loginPath,
      requiresAuth: false,
      body: {
        'email': email.trim(),
        'password': password,
      },
      fromJsonT: (raw) => Map<String, dynamic>.from(raw as Map),
    );

    final token = response.data?['accessToken'] as String?;
    if (token == null || token.isEmpty) {
      throw ApiError.fromNetwork(
        code: ErrorCodes.internalError,
        message: 'Authentication response did not include an access token.',
        status: response.status,
        path: ApiConstants.loginPath,
      );
    }

    await _secureStorage.saveToken(token);
  }

  /// Registers a new account and saves the returned JWT access token.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiConstants.signUpPath,
      requiresAuth: false,
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      },
      fromJsonT: (raw) => Map<String, dynamic>.from(raw as Map),
    );

    final token = response.data?['accessToken'] as String?;
    if (token == null || token.isEmpty) {
      throw ApiError.fromNetwork(
        code: ErrorCodes.internalError,
        message: 'Sign up response did not include an access token.',
        status: response.status,
        path: ApiConstants.signUpPath,
      );
    }

    await _secureStorage.saveToken(token);
  }

  /// Clears stored authentication tokens.
  Future<void> logout() async {
    await _secureStorage.clearAll();
  }
}
