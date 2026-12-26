class Subtask {
  const Subtask({required this.title, required this.isCompleted});

  final String title;
  final bool isCompleted;

  factory Subtask.fromJson(Map<String, dynamic> json) => Subtask(
        title: '${json['title'] ?? json['subtask_title'] ?? ''}',
        isCompleted:
            json['completed'] == true || json['is_completed'] == true,
      );
}

//GET /tasks
class Task {
  const Task({
    required this.id,
    required this.title,
    this.dueDate,
    this.createdAt,
    this.updatedAt,
    this.statusId,
    this.priorityId,
    this.typeId,
    this.sourceId,
    this.isDeleted = false,
    this.subtasks = const [],
  });

  final String id;
  final String title;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? statusId;
  final String? priorityId;
  final String? typeId;
  final String? sourceId;
  final bool isDeleted;
  final List<Subtask> subtasks;

  factory Task.fromJson(Map<String, dynamic> json) {
    DateTime? date(Object? raw) =>
        raw is String ? DateTime.tryParse(raw) : null;

    String? ref(String key) {
      final nested = json[key];
      final value = json['${key}_id'] ??
          (nested is Map ? nested['id'] ?? nested['${key}_id'] : null);
      return value?.toString();
    }

    return Task(
      id: '${json['task_id'] ?? json['id']}',
      title: '${json['task_title'] ?? json['title'] ?? ''}',
      dueDate: date(json['due_date'] ?? json['due_at']),
      createdAt: date(json['created_at']),
      updatedAt: date(json['updated_at']),
      statusId: ref('status'),
      priorityId: ref('priority'),
      typeId: ref('type'),
      sourceId: ref('source'),
      isDeleted: json['deleted_at'] != null ||
          json['is_deleted'] == true ||
          json['deleted'] == true,
      subtasks: [
        if (json['subtasks'] case final List list)
          for (final item in list)
            if (item is Map) Subtask.fromJson(Map<String, dynamic>.from(item)),
      ],
    );
  }
}
