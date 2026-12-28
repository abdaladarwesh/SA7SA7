import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/task.dart';
import '../providers/task_list_provider.dart';
import '../widgets/batch_add_tasks_sheet.dart';
import '../widgets/delete_task_dialog.dart';
import '../widgets/task_card.dart';
import '../widgets/task_filter_sheet.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({
    super.key,
    required this.tasks,
    required this.lookups,
    this.onLogout,
    this.onAddTask,
  });

  final TaskListProvider tasks;
  final LookupProvider lookups;
  final VoidCallback? onLogout;
  final VoidCallback? onAddTask;

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

enum _View {
  all('All Tasks'),
  active('Active'),
  completed('Completed'),
  overdue('Overdue');

  const _View(this.label);

  final String label;
}

class _TaskListScreenState extends State<TaskListScreen>
    with WidgetsBindingObserver {
  _View _view = _View.all;
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadCounts();
      widget.tasks.refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.tasks.sync();
      _loadCounts();
    }
  }

  String? get _completedStatusId {
    for (final item in widget.lookups.itemsOf(LookupKind.status)) {
      final name = item.name.toLowerCase();
      if (name.startsWith('complete') || name == 'done') return item.id;
    }
    return null;
  }

  bool _isCompleted(Task task) =>
      task.statusId != null && task.statusId == _completedStatusId;


  bool _isVisible(Task task) {
    if (!task.title.toLowerCase().contains(_search.toLowerCase())) return false;
    final today = DateUtils.dateOnly(DateTime.now());
    return switch (_view) {
      _View.all => true,
      _View.active => !_isCompleted(task),
      _View.completed => _isCompleted(task),
      _View.overdue =>
        !_isCompleted(task) && (task.dueDate?.isBefore(today) ?? false),
    };
  }

  Future<void> _loadCounts() async {
    await widget.lookups.load();
    if (!mounted) return;
    await widget.tasks.loadCounts(completedStatusId: _completedStatusId);
  }

  Future<void> _refresh() async {
    await Future.wait([_loadCounts(), widget.tasks.refresh()]);
    if (!mounted) return;
    final error = widget.tasks.errorMessage;
    if (error != null && widget.tasks.tasks.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _openFilters() async {
    widget.lookups.load();
    final query = await TaskFilterSheet.show(
      context,
      initial: widget.tasks.query,
      lookups: widget.lookups,
    );
    if (query != null && mounted) widget.tasks.applyQuery(query);
  }

  void _addTask() {
    final onAddTask = widget.onAddTask;
    if (onAddTask != null) return onAddTask();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Adding tasks is not available yet.')),
    );
  }

  Future<void> _confirmDelete(Task task) async {
    final action = await DeleteTaskDialog.show(
      context,
      taskTitle: task.title,
      hasSubtasks: task.subtasks.isNotEmpty,
    );
    if (action == null || !mounted) return;

    final hard = action == DeleteTaskAction.hardDelete;
    final error = await widget.tasks.deleteTask(
      task.id,
      hard: hard,
      completedStatusId: _completedStatusId,
    );
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppColors.statusError,
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          hard ? 'Task permanently deleted.' : 'Task deleted.',
        ),
      ),
    );
  }

  Future<void> _openBatchAdd({int initialCount = 2}) async {
    final count = await BatchAddTasksSheet.show(
      context,
      tasks: widget.tasks,
      lookups: widget.lookups,
      completedStatusId: _completedStatusId,
      initialCount: initialCount,
    );
    if (count == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Synced $count ${count == 1 ? 'task' : 'tasks'} successfully.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.tasks, widget.lookups]),
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: _list()),
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.lg,
                  horizontal: AppSpacing.lg,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 220,
                      height: 50,
                      child: FilledButton(
                        onPressed: _addTask,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.purple900,
                          padding: EdgeInsets.zero,
                          side: const BorderSide(color: AppColors.purple500),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.borderSm,
                          ),
                        ),
                        child: const Text('Add New Task'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.bgSurface,
                        borderRadius: AppRadius.borderSm,
                        border: Border.all(color: AppColors.purple500),
                      ),
                      child: PopupMenuButton<String>(
                        tooltip: 'Batch actions',
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.playlist_add,
                          color: AppColors.purple900,
                        ),
                        onSelected: (value) {
                          if (value == 'batch_2') {
                            _openBatchAdd(initialCount: 2);
                          } else if (value == 'batch_5') {
                            _openBatchAdd(initialCount: 5);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'batch_2',
                            child: Row(
                              children: [
                                Icon(Icons.playlist_add, size: 18),
                                SizedBox(width: AppSpacing.sm),
                                Text('Add multiple tasks'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'batch_5',
                            child: Row(
                              children: [
                                Icon(Icons.library_add_outlined, size: 18),
                                SizedBox(width: AppSpacing.sm),
                                Text('Quick batch (5 tasks)'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list() {
    final provider = widget.tasks;
    final visible = provider.tasks.where(_isVisible).toList();
    final error = provider.errorMessage;
    final filtered = provider.query.hasFilters ||
        _search.isNotEmpty ||
        _view != _View.all;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        addAutomaticKeepAlives: false,
        itemCount: 1 +
            (visible.isEmpty ? 1 : visible.length) +
            (provider.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _header(),
            );
          }

          if (visible.isEmpty) {
            if (provider.isLoading) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.xxxl),
                child: LoadingView(),
              );
            }
            if (error != null) {
              return MessageView(
                icon: Icons.cloud_off,
                message: error,
                actionLabel: 'Retry',
                onAction: _refresh,
              );
            }
            if (!provider.hasMore) {
              return MessageView(
                icon: Icons.task_alt,
                message: filtered ? 'No matching tasks.' : 'No tasks yet.',
              );
            }
            return _footer();
          }

          final taskIndex = index - 1;
          if (taskIndex < visible.length) {
            final task = visible[taskIndex];
            return RepaintBoundary(
              key: ValueKey(task.id),
              child: TaskCard(
                task: task,
                lookups: widget.lookups,
                isCompleted: _isCompleted(task),
                onDelete: () => _confirmDelete(task),
              ),
            );
          }

          return _footer();
        },
      ),
    );
  }

  Widget _menu() {
    return IconButton(
      tooltip: 'Filter & sort',
      onPressed: _openFilters,
      icon: const Icon(
        Icons.tune,
        color: AppColors.neutral700,
        size: 22,
      ),
    );
  }

  Widget _header() {
    final total = widget.tasks.totalCount;
    final completed = widget.tasks.completedCount;
    final remaining =
        total == null || completed == null ? null : total - completed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.xxl),
        Text('My Tasks', style: AppTypography.headingH3),
        Text(
          'Manage everything in one place.',
          style:
              AppTypography.bodyMedium.copyWith(color: AppColors.neutral700),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _counter(remaining, 'Remaining'),
            _counter(completed, 'Completed'),
            _counter(total, 'All Tasks'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          height: 36,
          child: TextField(
            onChanged: (value) => setState(() => _search = value.trim()),
            textAlignVertical: TextAlignVertical.center,
            style: AppTypography.labelMedium
                .copyWith(color: AppColors.textOnAction),
            decoration: InputDecoration(
              hintText: 'Search Tasks....',
              hintStyle: AppTypography.labelMedium
                  .copyWith(color: AppColors.textOnAction),
              prefixIcon: const Icon(
                Icons.search,
                size: 18,
                color: AppColors.textOnAction,
              ),
              fillColor: AppColors.green300,
              contentPadding: EdgeInsets.zero,
              enabledBorder: const OutlineInputBorder(
                borderRadius: AppRadius.borderSm,
                borderSide: BorderSide(color: AppColors.green700),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: AppRadius.borderSm,
                borderSide: BorderSide(color: AppColors.green900, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  for (final view in _View.values) ...[
                    if (view != _View.all)
                      const SizedBox(width: AppSpacing.sm),
                    Expanded(child: _chip(view)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _menu(),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Task list', style: AppTypography.labelSmall),
          ],
        ),
      ],
    );
  }

  Widget _counter(int? value, String label) {
    final style =
        AppTypography.labelLarge.copyWith(color: AppColors.textSecondary);
    return Column(
      children: [
        Text('${value ?? '-'}', style: style),
        Text(label, style: style),
      ],
    );
  }

  Widget _chip(_View view) {
    final selected = _view == view;
    return InkWell(
      onTap: () => setState(() => _view = view),
      borderRadius: AppRadius.borderFull,
      child: Container(
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.actionSecondary : null,
          borderRadius: AppRadius.borderFull,
          border: Border.all(color: AppColors.purple900),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            view.label,
            style: AppTypography.bodySmall.copyWith(
              color: selected ? AppColors.textOnAction : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  /// Building the footer means the end of the list is near, so load more.
  /// This also covers a first page too short to scroll.
  Widget _footer() {
    final provider = widget.tasks;
    final error = provider.loadMoreError;
    if (error != null) {
      return TextButton.icon(
        onPressed: provider.loadMore,
        icon: const Icon(Icons.refresh),
        label: Text('$error Tap to retry.'),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) provider.loadMore();
    });
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: LoadingView(),
    );
  }
}
