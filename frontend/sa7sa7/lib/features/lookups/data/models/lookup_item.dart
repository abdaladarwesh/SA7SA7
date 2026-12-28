/// A status, priority, type or source entry.
class LookupItem {
  const LookupItem({required this.id, required this.name});

  final String id;
  final String name;

  /// [kind] is the key prefix, e.g.:
  /// - `priority` -> `{priority_id, priority_name}`
  /// - `type` -> `{type_id, type}`
  /// - `status` -> `{status_id, status}`
  /// - `source` -> `{source_id, source}`
  factory LookupItem.fromJson(Map<String, dynamic> json, String kind) {
    final id = json['id'] ?? json['${kind}_id'];
    final name = json['name'] ??
        json['${kind}_name'] ??
        json[kind] ??
        json['label'] ??
        json['code'];
    return LookupItem(id: '$id', name: '${name ?? id}');
  }
}

class PriorityLookup extends LookupItem {
  const PriorityLookup({required super.id, required super.name});

  factory PriorityLookup.fromJson(Map<String, dynamic> json) {
    final base = LookupItem.fromJson(json, 'priority');
    return PriorityLookup(id: base.id, name: base.name);
  }
}

class TypeLookup extends LookupItem {
  const TypeLookup({required super.id, required super.name});

  factory TypeLookup.fromJson(Map<String, dynamic> json) {
    final base = LookupItem.fromJson(json, 'type');
    return TypeLookup(id: base.id, name: base.name);
  }
}

class StatusLookup extends LookupItem {
  const StatusLookup({required super.id, required super.name});

  factory StatusLookup.fromJson(Map<String, dynamic> json) {
    final base = LookupItem.fromJson(json, 'status');
    return StatusLookup(id: base.id, name: base.name);
  }
}

class SourceLookup extends LookupItem {
  const SourceLookup({required super.id, required super.name});

  factory SourceLookup.fromJson(Map<String, dynamic> json) {
    final base = LookupItem.fromJson(json, 'source');
    return SourceLookup(id: base.id, name: base.name);
  }
}
