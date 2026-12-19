import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists and clears authentication tokens using platform secure storage.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String accessTokenKey = 'auth_access_token';
  static const String refreshTokenKey = 'auth_refresh_token';

  final FlutterSecureStorage _storage;

  /// Saves the JWT access token securely.
  Future<void> saveToken(String token) async {
    await _storage.write(key: accessTokenKey, value: token);
  }

  /// Reads the stored JWT access token, or `null` if none is saved.
  Future<String?> getToken() async {
    return _storage.read(key: accessTokenKey);
  }

  /// Removes the stored JWT access token.
  Future<void> clearToken() async {
    await _storage.delete(key: accessTokenKey);
  }

  /// Saves an optional refresh token securely.
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: refreshTokenKey, value: token);
  }

  /// Reads the stored refresh token, or `null` if none is saved.
  Future<String?> getRefreshToken() async {
    return _storage.read(key: refreshTokenKey);
  }

  /// Clears both access and refresh tokens.
  Future<void> clearAll() async {
    await _storage.delete(key: accessTokenKey);
    await _storage.delete(key: refreshTokenKey);
  }
}
