/// Request payload for `POST /api/v1/tasks` and `POST /api/v1/tasks/batch`.
class CreateTaskRequest {
  const CreateTaskRequest({
    required this.taskTitle,
    required this.priorityId,
    required this.typeId,
    required this.statusId,
    required this.sourceId,
    this.notes,
    this.startDate,
    this.dueAt,
    this.parentId,
    this.externalRef,
  });

  final String taskTitle;
  final String? notes;
  final int priorityId;
  final DateTime? startDate;
  final DateTime? dueAt;
  final int typeId;
  final int statusId;
  final int sourceId;
  final int? parentId;
  final String? externalRef;

  Map<String, dynamic> toJson() => {
        'task_title': taskTitle,
        if (notes != null) 'notes': notes,
        'priority_id': priorityId,
        if (startDate != null) 'start_date': startDate!.toUtc().toIso8601String(),
        if (dueAt != null) 'due_at': dueAt!.toUtc().toIso8601String(),
        'type_id': typeId,
        'status_id': statusId,
        'source_id': sourceId,
        if (parentId != null) 'parent_id': parentId,
        if (externalRef != null) 'external_ref': externalRef,
      };
}
