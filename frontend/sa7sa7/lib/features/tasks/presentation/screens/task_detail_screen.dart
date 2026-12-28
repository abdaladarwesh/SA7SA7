import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/task_model.dart';
import '../../data/task_service.dart';
import '../providers/task_detail_provider.dart';
import '../widgets/subtask_list.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.service,
    required this.lookups,
    required this.taskId,
  });

  final TaskService service;
  final LookupProvider lookups;
  final String taskId;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late final TaskDetailProvider _detail =
      TaskDetailProvider(service: widget.service, taskId: widget.taskId);

  @override
  void initState() {
    super.initState();
    widget.lookups.load();
    _detail.load();
  }

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  bool _isCompleted(TaskModel task) =>
      task.statusId != null &&
      task.statusId == widget.lookups.completedStatusId;

  Future<void> _edit(TaskModel task) async {
    final saved = await Navigator.push<TaskModel>(
      context,
      MaterialPageRoute(
        builder: (_) => TaskFormScreen(
          service: widget.service,
          lookups: widget.lookups,
          task: task,
          childIds: {for (final child in _detail.subtasks) child.taskId},
        ),
      ),
    );
    // Also reload after "back": a conflict may have shown newer data.
    if (mounted) {
      await _detail.load();
      if (saved != null && mounted) _notice('Task saved.');
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final error = await _detail.delete();
    if (!mounted) return;
    if (error != null) return _notice(error);
    Navigator.pop(context);
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open(TaskModel subtask) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailScreen(
          service: widget.service,
          lookups: widget.lookups,
          taskId: subtask.taskId,
        ),
      ),
    );
    if (mounted) _detail.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_detail, widget.lookups]),
      builder: (context, _) {
        final task = _detail.task;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Task Details'),
            actions: [
              if (task != null && !task.isDeleted) ...[
                IconButton(
                  tooltip: 'Edit',
                  onPressed: _detail.isBusy ? null : () => _edit(task),
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: _detail.isBusy ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
          body: SafeArea(child: _body(task)),
        );
      },
    );
  }

  Widget _body(TaskModel? task) {
    if (_detail.notFound) {
      return const MessageView(
        icon: Icons.search_off,
        message: 'This task no longer exists.',
      );
    }
    if (task == null) {
      if (_detail.isLoading) return const LoadingView();
      return MessageView(
        icon: Icons.cloud_off,
        message: _detail.errorMessage ?? 'Could not load the task.',
        actionLabel: 'Retry',
        onAction: _detail.load,
      );
    }

    String? name(LookupKind kind, String? id) =>
        widget.lookups.nameOf(kind, id);
    String? time(DateTime? value) {
      if (value == null) return null;
      String two(int n) => n.toString().padLeft(2, '0');
      final local = value.toLocal();
      return '${local.year}-${two(local.month)}-${two(local.day)} '
          '${two(local.hour)}:${two(local.minute)}';
    }

    final rows = <(String, String?)>[
      ('Status', name(LookupKind.status, task.statusId)),
      ('Priority', name(LookupKind.priority, task.priorityId)),
      ('Type', name(LookupKind.type, task.typeId)),
      ('Source', name(LookupKind.source, task.sourceId)),
      ('Start', time(task.startDate)),
      ('Due', time(task.dueAt)),
      ('Parent task', task.parentId == null ? null : '#${task.parentId}'),
      ('External ref', task.externalRef),
      ('Created', time(task.createdAt)),
      ('Updated', time(task.updatedAt)),
    ];

    return RefreshIndicator(
      onRefresh: _detail.load,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        children: [
          Text(task.taskTitle, style: AppTypography.headingH3),
          if (task.notes?.isNotEmpty ?? false) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(task.notes!, style: AppTypography.bodyLarge),
          ],
          const SizedBox(height: AppSpacing.lg),
          for (final (label, value) in rows)
            if (value != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(label, style: AppTypography.labelMedium),
                    ),
                    Expanded(
                      child: Text(value, style: AppTypography.bodyMedium),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: AppSpacing.xxl),
          SubtaskList(
            subtasks: _detail.subtasks,
            isCompleted: _isCompleted,
            isBusy: _detail.isBusy,
            error: _detail.subtasksError,
            onAdd: (title) => _detail.addSubtask(
              title,
              statusId: widget.lookups.openStatusId,
            ),
            onOpen: _open,
          ),
        ],
      ),
    );
  }
}
