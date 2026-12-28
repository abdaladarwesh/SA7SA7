import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../data/models/create_task_request.dart';
import '../../data/models/task.dart';
import '../../data/models/task_query.dart';
import '../../data/task_service.dart';

class TaskListProvider extends ChangeNotifier {
  TaskListProvider({required this._service, this.pageSize = 20});

  final TaskService _service;
  final int pageSize;

  List<Task> _tasks = [];
  TaskQuery _query = const TaskQuery();
  DateTime? _updatedSince;
  int _lastPage = 0;
  bool _hasMore = false;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSyncing = false;
  bool _isDeleting = false;
  bool _isBatchSyncing = false;
  bool _disposed = false;
  String? _errorMessage;
  String? _loadMoreError;

  int? _totalCount;
  int? _completedCount;

  int? get totalCount => _totalCount;
  int? get completedCount => _completedCount;

  Future<void> loadCounts({String? completedStatusId}) async {
    Future<int?> count(Map<String, dynamic> parameters) async {
      final result =
          await _service.fetchTasks(page: 0, size: 1, parameters: parameters);
      return result.page.total;
    }

    try {
      _totalCount = await count(const {});
      _completedCount = completedStatusId == null
          ? null
          : await count({'status_id': completedStatusId});
      _notify();
    } catch (error) {
      debugPrint('Task counts failed: $error');
    }
  }

  int _generation = 0;

  List<Task> get tasks => List.unmodifiable(_tasks);
  TaskQuery get query => _query;
  DateTime? get updatedSince => _updatedSince;
  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isDeleting => _isDeleting;
  bool get isBatchSyncing => _isBatchSyncing;
  String? get errorMessage => _errorMessage;
  String? get loadMoreError => _loadMoreError;

  Future<void> applyQuery(TaskQuery query) {
    _query = query;
    _tasks = [];
    _hasMore = false;
    _updatedSince = null;
    return refresh();
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    _isLoading = true;
    _isLoadingMore = false;
    _errorMessage = null;
    _loadMoreError = null;
    _notify();

    try {
      final result = await _service.fetchTasks(
        page: 0,
        size: pageSize,
        parameters: _query.toParameters(),
      );
      if (generation != _generation) return;
      _tasks = result.page.tasks;
      _hasMore = result.page.hasMore;
      _lastPage = 0;
      _updatedSince = result.serverTime;
    } catch (error) {
      if (generation != _generation) return;
      _errorMessage = _messageFor(error);
    }
    _isLoading = false;
    _notify();
  }

  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || _isSyncing || !_hasMore) return;
    final generation = _generation;
    _isLoadingMore = true;
    _loadMoreError = null;
    _notify();

    try {
      final result = await _service.fetchTasks(
        page: _lastPage + 1,
        size: pageSize,
        parameters: _query.toParameters(),
      );
      if (generation != _generation) return;
      final known = {for (final task in _tasks) task.id};
      _tasks = [
        ..._tasks,
        ...result.page.tasks.where((t) => !known.contains(t.id)),
      ];
      _hasMore = result.page.hasMore;
      _lastPage++;
    } catch (error) {
      if (generation != _generation) return;
      _loadMoreError = _messageFor(error);
    }
    _isLoadingMore = false;
    _notify();
  }


  Future<void> sync() async {
    final since = _updatedSince;
    if (since == null) return refresh();
    if (_isSyncing || _isLoading || _isLoadingMore) return;
    final generation = _generation;
    _isSyncing = true;

    try {
      final changes = <Task>[];
      DateTime? cursor;
      var page = 0;
      var more = true;
      while (more) {
        final result = await _service.fetchTasks(
          page: page++,
          size: pageSize,
          parameters: {
            'updated_since': since.toUtc().toIso8601String(),
            'include_deleted': true,
            'sort': 'updated_at,asc',
          },
        );
        if (generation != _generation) return;
        cursor ??= result.serverTime;
        changes.addAll(result.page.tasks);
        more = result.page.hasMore;
      }

      if (changes.isNotEmpty) {
        final merged = [..._tasks];
        var needsReload = false;
        for (final change in changes) {
          final index = merged.indexWhere((t) => t.id == change.id);
          if (index >= 0 && _keepsPlace(merged[index], change)) {
            merged[index] = change;
          } else if (index >= 0 || !change.isDeleted || _query.includeDeleted) {
            needsReload = true;
          }
        }
        if (needsReload) {
          await _reloadLoadedPages(generation);
          if (generation != _generation) return;
        } else {
          _tasks = merged;
        }
      }
      _updatedSince = cursor;
    } catch (error) {
      debugPrint('Task sync failed: $error');
    } finally {
      _isSyncing = false;
      _notify();
    }
  }

  Future<void> _reloadLoadedPages(int generation) async {
    final reloaded = <String, Task>{};
    var hasMore = true;
    var page = 0;
    while (hasMore && page <= _lastPage) {
      final result = await _service.fetchTasks(
        page: page++,
        size: pageSize,
        parameters: _query.toParameters(),
      );
      if (generation != _generation) return;
      for (final task in result.page.tasks) {
        reloaded[task.id] = task;
      }
      hasMore = result.page.hasMore;
    }
    _tasks = reloaded.values.toList();
    _hasMore = hasMore;
    _lastPage = page - 1;
  }

  bool _keepsPlace(Task old, Task next) {
    if (next.isDeleted && !_query.includeDeleted) return false;
    bool same(String? wanted, String? actual) =>
        wanted == null || wanted == actual;
    final bound = _query.dueBeforeBound;
    if (!same(_query.statusId, next.statusId) ||
        !same(_query.priorityId, next.priorityId) ||
        !same(_query.typeId, next.typeId) ||
        !same(_query.sourceId, next.sourceId) ||
        (bound != null &&
            (next.dueDate == null || !next.dueDate!.isBefore(bound)))) {
      return false;
    }
    return switch (_query.sort.split(',').first) {
    'created_at' => old.createdAt == next.createdAt,
    'updated_at' => old.updatedAt == next.updatedAt,
    'due_at' => old.dueDate == next.dueDate,
    'task_title' => old.title == next.title,
    'task_id' => old.id == next.id,
    _ => false,
    };
  }

  /// Deletes a task (soft delete by default, or permanent hard delete with all
  /// children when [hard] is true). Returns `null` on success or a user-facing
  /// error message on failure. Handles `404 NOT_FOUND` gracefully by removing
  /// the stale task from the local list.
  Future<String?> deleteTask(
    String taskId, {
    bool hard = false,
    String? completedStatusId,
  }) async {
    if (_isDeleting) return null;
    _isDeleting = true;
    _notify();

    try {
      await _service.deleteTask(taskId, hard: hard);
      _removeLocalTask(taskId, completedStatusId: completedStatusId);
      return null;
    } on ApiError catch (error) {
      if (error.status == 404 || error.error.code == 'NOT_FOUND') {
        _removeLocalTask(taskId, completedStatusId: completedStatusId);
      }
      return ErrorMapper.toUserMessage(error);
    } catch (error) {
      debugPrint('Delete task error: $error');
      return 'Failed to delete task. Please try again.';
    } finally {
      _isDeleting = false;
      _notify();
    }
  }

  /// Sends 1–50 tasks to `POST /api/v1/tasks/batch` and refreshes the list on
  /// success. Returns `null` on success or a user-facing error message.
  Future<String?> batchCreateTasks(
    List<CreateTaskRequest> tasks, {
    String? completedStatusId,
  }) async {
    if (tasks.isEmpty || tasks.length > 50) {
      return 'Batch sync requires between 1 and 50 tasks.';
    }
    if (_isBatchSyncing) return null;
    _isBatchSyncing = true;
    _notify();

    try {
      await _service.batchCreateTasks(tasks);
      await Future.wait([
        refresh(),
        loadCounts(completedStatusId: completedStatusId),
      ]);
      return null;
    } on ApiError catch (error) {
      return ErrorMapper.toUserMessage(error);
    } catch (error) {
      debugPrint('Batch create tasks error: $error');
      return 'Failed to sync tasks. Please try again.';
    } finally {
      _isBatchSyncing = false;
      _notify();
    }
  }

  void _removeLocalTask(String taskId, {String? completedStatusId}) {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index < 0) return;
    final removed = _tasks[index];
    _tasks = [..._tasks]..removeAt(index);

    if (_totalCount != null && _totalCount! > 0) {
      _totalCount = _totalCount! - 1;
    }
    if (completedStatusId != null &&
        removed.statusId == completedStatusId &&
        _completedCount != null &&
        _completedCount! > 0) {
      _completedCount = _completedCount! - 1;
    }
  }

  String _messageFor(Object error) {
    if (error is ApiError) return ErrorMapper.toUserMessage(error);
    debugPrint('Task list error: $error');
    return 'An unexpected error occurred. Please try again.';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
