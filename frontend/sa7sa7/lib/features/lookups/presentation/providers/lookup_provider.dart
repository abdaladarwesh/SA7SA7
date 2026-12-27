import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../data/lookup_service.dart';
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

/// Loads and caches all four lookup tables in memory. A failed table only hides
/// its badges and filter options; it is retried on the next [load].
class LookupProvider extends ChangeNotifier {
  LookupProvider({
    ApiClient? apiClient,
    LookupService? service,
  }) : _service = service ??
            LookupService(
              apiClient: apiClient ??
                  (throw ArgumentError('Provide either apiClient or service')),
            );

  final LookupService _service;
  final Map<LookupKind, List<LookupItem>> _items = {};
  Future<void>? _pending;
  bool _disposed = false;

  List<LookupItem> itemsOf(LookupKind kind) => _items[kind] ?? const [];

  LookupItem? _findById(LookupKind kind, String? id) {
    if (id == null) return null;
    for (final item in itemsOf(kind)) {
      if (item.id == id) return item;
    }
    return null;
  }

  String? nameOf(LookupKind kind, String? id) => _findById(kind, id)?.name;

  LookupItem? getPriorityById(String? id) => _findById(LookupKind.priority, id);
  LookupItem? getTypeById(String? id) => _findById(LookupKind.type, id);
  LookupItem? getStatusById(String? id) => _findById(LookupKind.status, id);
  LookupItem? getSourceById(String? id) => _findById(LookupKind.source, id);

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
      final list = await switch (kind) {
        LookupKind.priority => _service.fetchPriorities(),
        LookupKind.type => _service.fetchTypes(),
        LookupKind.status => _service.fetchStatuses(),
        LookupKind.source => _service.fetchSources(),
      };
      _items[kind] = list;
    } catch (error) {
      debugPrint('Lookup ${kind.key} failed: $error');
    }
  }

  void clear() {
    _items.clear();
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
