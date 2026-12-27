// Filters and sorting .
class TaskQuery {
  const TaskQuery({
    this.sort = defaultSort,
    this.statusId,
    this.priorityId,
    this.typeId,
    this.sourceId,
    this.dueBefore,
    this.includeDeleted = false,
  });

  static const String defaultSort = 'due_at,asc';

  final String sort;
  final String? statusId;
  final String? priorityId;
  final String? typeId;
  final String? sourceId;

  final DateTime? dueBefore;
  final bool includeDeleted;

  bool get hasFilters =>
      statusId != null ||
      priorityId != null ||
      typeId != null ||
      sourceId != null ||
      dueBefore != null ||
      includeDeleted;

  DateTime? get dueBeforeBound {
    final day = dueBefore;
    return day == null ? null : DateTime(day.year, day.month, day.day + 1);
  }

  Map<String, dynamic> toParameters() => {
        'sort': sort,
        'status_id': statusId,
        'priority_id': priorityId,
        'type_id': typeId,
        'source_id': sourceId,
        'due_before': dueBeforeBound?.toUtc().toIso8601String(),
        if (includeDeleted) 'include_deleted': true,
      };
}
