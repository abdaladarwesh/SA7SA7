import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/lookup_item.dart';

enum LookupKind {
  status('status', ApiConstants.statusesPath),
  priority('priority', ApiConstants.prioritiesPath),
  type('type', ApiConstants.typesPath),
  source('source', ApiConstants.sourcesPath);

  const LookupKind(this.key, this.path);

  final String key;
  final String path;
}

/// Loads and caches lookup tables. A failed table only hides its badges and
/// filter options; it is retried on the next [load].
class LookupProvider extends ChangeNotifier {
  LookupProvider({required this._apiClient});

  final ApiClient _apiClient;
  final Map<LookupKind, List<LookupItem>> _items = {};
  Future<void>? _pending;
  bool _disposed = false;

  List<LookupItem> itemsOf(LookupKind kind) => _items[kind] ?? const [];

  String? nameOf(LookupKind kind, String? id) {
    for (final item in itemsOf(kind)) {
      if (item.id == id) return item.name;
    }
    return null;
  }

  Future<void> load() {
    return _pending ??= _loadMissing().whenComplete(() => _pending = null);
  }

  Future<void> _loadMissing() async {
    await Future.wait(
      LookupKind.values.where((k) => !_items.containsKey(k)).map(_loadKind),
    );
    if (!_disposed) notifyListeners();
  }

  Future<void> _loadKind(LookupKind kind) async {
    try {
      final response = await _apiClient.get<List<LookupItem>>(
        kind.path,
        fromJsonT: (json) => [
          for (final item in json as List)
            LookupItem.fromJson(
              Map<String, dynamic>.from(item as Map),
              kind.key,
            ),
        ],
      );
      _items[kind] = response.data ?? const [];
    } catch (error) {
      debugPrint('Lookup ${kind.key} failed: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
