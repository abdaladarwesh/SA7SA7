import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../data/models/task_model.dart';
import '../../data/models/task_requests.dart';
import '../../data/task_service.dart';

/// One task and its direct subtasks.
class TaskDetailProvider extends ChangeNotifier {
  TaskDetailProvider({required this.service, required this.taskId});

  final TaskService service;
  final String taskId;

  TaskModel? _task;
  List<TaskModel> _subtasks = [];
  bool _isLoading = false;
  bool _isBusy = false;
  bool _notFound = false;
  bool _disposed = false;
  String? _errorMessage;
  String? _subtasksError;

  TaskModel? get task => _task;
  List<TaskModel> get subtasks => List.unmodifiable(_subtasks);
  bool get isLoading => _isLoading;

  /// True while a subtask is being created or the task deleted.
  bool get isBusy => _isBusy;
  bool get notFound => _notFound;
  String? get errorMessage => _errorMessage;
  String? get subtasksError => _subtasksError;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notFound = false;
    _notify();

    try {
      _task = await service.getTask(taskId);
      await _loadSubtasks();
    } catch (error) {
      if (_isNotFound(error)) {
        _markNotFound();
      } else {
        _errorMessage = _messageFor(error);
      }
    }
    _isLoading = false;
    _notify();
  }

  Future<void> _loadSubtasks() async {
    _subtasksError = null;
    try {
      _subtasks = await service.getSubtasks(taskId);
    } catch (error) {
      _subtasksError = _messageFor(error);
    }
  }

  /// Creates a subtask that inherits the parent's lookups and due date.
  /// Returns an error message, or `null` on success.
  Future<String?> addSubtask(String title, {String? statusId}) async {
    final parent = _task;
    final text = title.trim();
    if (text.isEmpty || text.length > 255) {
      return 'Title must be 1 to 255 characters.';
    }
    if (parent == null || _isBusy) return 'Please wait.';
    _isBusy = true;
    _notify();

    String? failure;
    try {
      final today = DateUtils.dateOnly(DateTime.now());
      final parentDue = parent.dueAt;
      final created = await service.createSubtask(
        taskId,
        CreateSubtaskRequest(
          taskTitle: text,
          priorityId: parent.priorityId,
          typeId: parent.typeId,
          statusId: statusId ?? parent.statusId,
          sourceId: parent.sourceId,
          startDate: today,
          dueAt: parentDue != null && parentDue.isAfter(today)
              ? parentDue
              : DateTime(today.year, today.month, today.day, 23, 59),
        ),
      );
      _subtasks = [..._subtasks, created];
      _subtasksError = null;
    } catch (error) {
      if (_isNotFound(error)) _markNotFound();
      failure = _messageFor(error);
    }
    _isBusy = false;
    _notify();
    return failure;
  }

  /// Soft delete. Returns an error message, or `null` on success.
  Future<String?> delete() async {
    if (_isBusy) return 'Please wait.';
    _isBusy = true;
    _notify();

    String? failure;
    try {
      await service.deleteTask(taskId);
    } catch (error) {
      failure = _messageFor(error);
    }
    _isBusy = false;
    _notify();
    return failure;
  }

  void _markNotFound() {
    _notFound = true;
    _task = null;
    _subtasks = [];
  }

  bool _isNotFound(Object error) =>
      error is ApiError &&
      (error.status == 404 || error.error.code == ErrorCodes.notFound);

  String _messageFor(Object error) {
    if (error is ApiError) return ErrorMapper.toUserMessage(error);
    debugPrint('Task detail error: $error');
    return 'An unexpected error occurred. Please try again.';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
