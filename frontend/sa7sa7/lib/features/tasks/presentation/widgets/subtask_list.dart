import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../data/models/task_model.dart';
import 'task_card.dart';

/// Child tasks with an inline "Add subtask" field.
class SubtaskList extends StatefulWidget {
  const SubtaskList({
    super.key,
    required this.subtasks,
    required this.isCompleted,
    required this.onAdd,
    required this.onOpen,
    this.isBusy = false,
    this.error,
  });

  final List<TaskModel> subtasks;
  final bool Function(TaskModel) isCompleted;

  /// Returns an error message, or `null` on success.
  final Future<String?> Function(String title) onAdd;
  final void Function(TaskModel) onOpen;
  final bool isBusy;
  final String? error;

  @override
  State<SubtaskList> createState() => _SubtaskListState();
}

class _SubtaskListState extends State<SubtaskList> {
  final _title = TextEditingController();
  String? _addError;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (widget.isBusy) return;
    setState(() => _addError = null);
    final error = await widget.onAdd(_title.text);
    if (!mounted) return;
    if (error == null) {
      _title.clear();
    } else {
      setState(() => _addError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.subtasks.where(widget.isCompleted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Subtasks ($done / ${widget.subtasks.length} completed)',
          style: AppTypography.labelLarge,
        ),
        if (widget.error != null) Text(widget.error!),
        for (final subtask in widget.subtasks)
          ListTile(
            key: ValueKey(subtask.taskId),
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              widget.isCompleted(subtask)
                  ? Icons.check_box
                  : Icons.check_box_outline_blank,
              color: AppColors.actionSecondary,
            ),
            title: Text(subtask.taskTitle),
            subtitle: subtask.dueAt == null
                ? null
                : Text(TaskCard.formatDue(subtask.dueAt!)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => widget.onOpen(subtask),
          ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _title,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            hintText: 'Add subtask',
            errorText: _addError,
            suffixIcon: IconButton(
              tooltip: 'Add subtask',
              onPressed: widget.isBusy ? null : _add,
              icon: const Icon(Icons.add),
            ),
          ),
        ),
      ],
    );
  }
}
