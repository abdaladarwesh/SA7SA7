import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../data/auth_service.dart';

/// Authentication session state.
enum AuthStatus {
  checking,
  unauthenticated,
  authenticated,
}

/// Manages authentication state and actions for the SA7SA7 app.
class AuthProvider extends ChangeNotifier {
  AuthProvider({required this._authService});

  final AuthService _authService;

  AuthStatus _status = AuthStatus.checking;
  bool _isLoading = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  bool get isChecking => _status == AuthStatus.checking;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Checks secure storage for an existing JWT token.
  Future<void> checkSession() async {
    _status = AuthStatus.checking;
    notifyListeners();

    final loggedIn = await _authService.isLoggedIn();
    _status =
        loggedIn ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Signs in with email and password. Returns `true` on success.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    return _runAuthAction(
      () => _authService.login(email: email, password: password),
    );
  }

  /// Creates a new account. Returns `true` on success.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    return _runAuthAction(
      () => _authService.signUp(name: name, email: email, password: password),
    );
  }

  /// Clears stored tokens and moves the app back to the unauthenticated state.
  Future<void> logout() async {
    await _authService.logout();
    _errorMessage = null;
    _isLoading = false;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Clears any displayed auth error message.
  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      _status = AuthStatus.authenticated;
      return true;
    } on ApiError catch (error) {
      _errorMessage = ErrorMapper.toUserMessage(error);
      return false;
    } catch (_) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
