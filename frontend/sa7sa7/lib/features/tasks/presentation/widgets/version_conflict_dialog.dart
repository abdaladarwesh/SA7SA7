import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/task_model.dart';
import 'task_card.dart';

/// Shown on `409 VERSION_CONFLICT`: displays the server's copy of the task.
class VersionConflictDialog extends StatelessWidget {
  const VersionConflictDialog({
    super.key,
    required this.current,
    required this.lookups,
  });

  /// The server's `current_task`, or `null` if it was not sent.
  final TaskModel? current;
  final LookupProvider lookups;

  /// Resolves to `true` when the user wants to reload the latest data.
  static Future<bool> show(
    BuildContext context, {
    required TaskModel? current,
    required LookupProvider lookups,
  }) async {
    final reload = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          VersionConflictDialog(current: current, lookups: lookups),
    );
    return reload ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final task = current;
    final status = lookups.nameOf(LookupKind.status, task?.statusId);
    final priority = lookups.nameOf(LookupKind.priority, task?.priorityId);
    final due = task?.dueAt;

    return AlertDialog(
      title: const Text('Task was changed'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Someone else saved this task after you opened it. '
              'Reloading replaces your edits with the latest data.',
            ),
            if (task != null) ...[
              const SizedBox(height: AppSpacing.lg),
              const Text('Latest version', style: AppTypography.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Text('Title: ${task.taskTitle}'),
              if (task.notes?.isNotEmpty ?? false) Text('Notes: ${task.notes}'),
              if (status != null) Text('Status: $status'),
              if (priority != null) Text('Priority: $priority'),
              if (due != null) Text('Due: ${TaskCard.formatDue(due)}'),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep editing'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Reload latest'),
        ),
      ],
    );
  }
}
