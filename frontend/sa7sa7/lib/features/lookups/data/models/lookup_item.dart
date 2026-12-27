/// A status, priority, type or source entry.
class LookupItem {
  const LookupItem({required this.id, required this.name});

  final String id;
  final String name;

  /// [kind] is the key prefix, e.g. `status` for `status_id` / `status_name`.
  factory LookupItem.fromJson(Map<String, dynamic> json, String kind) {
    final id = json['id'] ?? json['${kind}_id'];
    final name = json['name'] ??
        json['${kind}_name'] ??
        json['label'] ??
        json['code'];
    return LookupItem(id: '$id', name: '${name ?? id}');
  }
}
