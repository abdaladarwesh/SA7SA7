import 'dart:isolate';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import 'models/create_task_request.dart';
import 'models/task.dart';
import 'models/task_page.dart';

/// Network access for tasks.
class TaskService {
  TaskService({required this._apiClient});

  final ApiClient _apiClient;

  /// Returns the page together with the server timestamp of the response,
  /// used as the next `updated_since` cursor.
  Future<({TaskPage page, DateTime serverTime})> fetchTasks({
    required int page,
    required int size,
    required Map<String, dynamic> parameters,
  }) async {
    final response = await _apiClient.get<TaskPage>(
      ApiConstants.tasksPath,
      queryParameters: {...parameters, 'page': page, 'size': size},
      fromJsonT: (json) => _parseTaskPageSync(json, page, size),
    );
    return (
      page: response.data ?? const TaskPage(tasks: [], hasMore: false),
      serverTime: response.timestamp,
    );
  }

  /// Parses large task payloads on a background isolate to keep the UI thread
  /// responsive.
  static Future<TaskPage> parseTaskPageInBackground(
    Object? json, {
    required int page,
    required int size,
  }) {
    return Isolate.run(() => _parseTaskPageSync(json, page, size));
  }

  static TaskPage _parseTaskPageSync(Object? json, int page, int size) {
    return TaskPage.fromJson(json, page: page, size: size);
  }

  /// Soft-deletes (`hard: false`) or permanently deletes (`hard: true`) a task
  /// and its children.
  Future<void> deleteTask(String taskId, {bool hard = false}) async {
    await _apiClient.delete<void>(
      ApiConstants.taskByIdPath(taskId),
      queryParameters: {'hard': hard},
    );
  }

  /// Batch-creates or syncs 1..50 tasks via `POST /api/v1/tasks/batch`.
  Future<List<Task>> batchCreateTasks(List<CreateTaskRequest> tasks) async {
    if (tasks.isEmpty || tasks.length > 50) {
      throw ArgumentError('Batch size must be between 1 and 50 tasks.');
    }

    final response = await _apiClient.post<List<Task>>(
      ApiConstants.batchTasksPath,
      body: {'tasks': tasks.map((t) => t.toJson()).toList()},
      fromJsonT: (json) => [
        for (final item in json as List)
          Task.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
    );
    return response.data ?? const [];
  }
}
