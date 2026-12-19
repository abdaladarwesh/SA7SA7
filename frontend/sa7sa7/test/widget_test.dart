import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sa7sa7/core/network/api_client.dart';
import 'package:sa7sa7/core/storage/secure_storage_service.dart';
import 'package:sa7sa7/features/auth/data/auth_service.dart';
import 'package:sa7sa7/features/auth/presentation/providers/auth_provider.dart';
import 'package:sa7sa7/main.dart';

class _FakeSecureStorage extends SecureStorageService {
  _FakeSecureStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async => this.token = token;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<void> clearAll() async => token = null;
}

AuthProvider _createAuthProvider({String? initialToken}) {
  final storage = _FakeSecureStorage(token: initialToken);
  return AuthProvider(
    authService: AuthService(
      apiClient: ApiClient(secureStorage: storage),
      secureStorage: storage,
    ),
  );
}

void main() {
  testWidgets('Starts on Login page when not logged in and toggles to Create Account',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MyApp(authProvider: _createAuthProvider()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsNWidgets(2));
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Sign up to get started'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(
      find.text('By signing up you agree to our Terms and Privacy Policy'),
      findsOneWidget,
    );
  });

  testWidgets('Starts on increment page when logged in and increments counter',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MyApp(authProvider: _createAuthProvider(initialToken: 'valid-jwt')),
    );
    await tester.pumpAndSettle();

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}
