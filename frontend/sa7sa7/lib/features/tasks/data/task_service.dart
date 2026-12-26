import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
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
      fromJsonT: (json) => TaskPage.fromJson(json, page: page, size: size),
    );
    return (
      page: response.data ?? const TaskPage(tasks: [], hasMore: false),
      serverTime: response.timestamp,
    );
  }
}
