import 'task.dart';


class TaskPage {
  const TaskPage({required this.tasks, required this.hasMore, this.total});

  final List<Task> tasks;
  final bool hasMore;

  final int? total;

  factory TaskPage.fromJson(
    Object? json, {
    required int page,
    required int size,
  }) {
    final map = json is Map ? json : const {};
    final raw = json is List
        ? json
        : (map['content'] ?? map['items'] ?? const []) as List;
    final tasks = [
      for (final item in raw)
        Task.fromJson(Map<String, dynamic>.from(item as Map)),
    ];

    final meta = map['page'] is Map ? map['page'] as Map : map;
    final last = meta['last'];
    final totalPages = meta['total_pages'] ?? meta['totalPages'];

    final bool hasMore;
    if (tasks.isEmpty) {
      hasMore = false;
    } else if (last is bool) {
      hasMore = !last;
    } else if (totalPages is num) {
      hasMore = page + 1 < totalPages;
    } else {
      hasMore = tasks.length >= size;
    }

    final total = meta['total_elements'] ?? meta['totalElements'];

    return TaskPage(
      tasks: tasks,
      hasMore: hasMore,
      total: total is num ? total.toInt() : null,
    );
  }
}
