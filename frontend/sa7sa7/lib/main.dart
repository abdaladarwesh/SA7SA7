import 'package:material_ui/material_ui.dart';

import 'core/network/api_client.dart';
import 'core/storage/secure_storage_service.dart';
import 'core/theme/theme.dart';
import 'features/auth/data/auth_service.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/auth_screen.dart';
import 'features/tasks/presentation/screens/tasks_home.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.authProvider,
    this.apiClient,
  });

  final AuthProvider? authProvider;
  final ApiClient? apiClient;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ApiClient? _ownedApiClient;
  late final ApiClient _apiClient;
  late final AuthProvider _authProvider;
  late final bool _ownsProvider;

  @override
  void initState() {
    super.initState();
    final provided = widget.authProvider;
    if (provided != null) {
      _authProvider = provided;
      _ownsProvider = false;
      final providedClient = widget.apiClient;
      if (providedClient != null) {
        _apiClient = providedClient;
      } else {
        _ownedApiClient = ApiClient(onUnauthorized: () => provided.logout());
        _apiClient = _ownedApiClient!;
      }
    } else {
      final secureStorage = SecureStorageService();
      late final AuthProvider createdProvider;
      _ownedApiClient = widget.apiClient == null
          ? ApiClient(
              secureStorage: secureStorage,
              onUnauthorized: () => createdProvider.logout(),
            )
          : null;
      _apiClient = widget.apiClient ?? _ownedApiClient!;
      createdProvider = AuthProvider(
        authService: AuthService(
          apiClient: _apiClient,
          secureStorage: secureStorage,
        ),
      );
      _authProvider = createdProvider;
      _ownsProvider = true;
    }

    _authProvider.checkSession();
  }

  @override
  void dispose() {
    _ownedApiClient?.close();
    if (_ownsProvider) {
      _authProvider.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _authProvider,
      builder: (context, _) {
        final Widget home = switch (_authProvider.status) {
          AuthStatus.checking => const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          AuthStatus.authenticated => TasksHome(
              apiClient: _apiClient,
              onLogout: _authProvider.logout,
            ),
          AuthStatus.unauthenticated => AuthScreen(
              authProvider: _authProvider,
            ),
        };

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SA7SA7',
          theme: AppTheme.light,
          home: home,
        );
      },
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({
    super.key,
    required this.title,
    this.onLogout,
  });

  final String title;
  final VoidCallback? onLogout;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          if (widget.onLogout != null)
            IconButton(
              onPressed: widget.onLogout,
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
