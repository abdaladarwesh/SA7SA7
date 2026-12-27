import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../lookups/presentation/providers/lookup_provider.dart';
import '../../data/models/task.dart';

/// A task row as in the Figma "Tasks & Subtasks" frame.
class TaskCard extends StatefulWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.lookups,
    this.isCompleted = false,
    this.onDelete,
  });

  final Task task;
  final LookupProvider lookups;
  final bool isCompleted;
  final VoidCallback? onDelete;

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String formatDue(DateTime due, {DateTime? now}) {
    final local = due.toLocal();
    final today = now ?? DateTime.now();
    if (DateUtils.isSameDay(local, today)) return 'Due Today';
    final label = '${_months[local.month - 1]} ${local.day}';
    return local.year == today.year ? label : '$label, ${local.year}';
  }

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final priority =
        widget.lookups.nameOf(LookupKind.priority, task.priorityId);
    final type = widget.lookups.nameOf(LookupKind.type, task.typeId);
    final source = widget.lookups.nameOf(LookupKind.source, task.sourceId);
    final due = task.dueDate;
    final hasSubtasks = task.subtasks.isNotEmpty;

    return Opacity(
      opacity: task.isDeleted ? 0.5 : 1,
      child: InkWell(
        onTap: hasSubtasks
            ? () => setState(() => _expanded = !_expanded)
            : null,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 30),
                  if (priority != null) _PriorityBadge(priority),
                  const Spacer(),
                  if (due != null)
                    Text(
                      TaskCard.formatDue(due),
                      style: AppTypography.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.borderXs,
                      border:
                          Border.all(color: AppColors.purple300, width: 1.5),
                    ),
                    child: widget.isCompleted
                        ? const Icon(
                            Icons.check,
                            size: 14,
                            color: AppColors.actionSecondary,
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(task.title, style: AppTypography.labelLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          [?type, ?source].join('  •  '),
                          style: AppTypography.bodySmall
                              .copyWith(color: AppColors.neutral700),
                        ),
                      ],
                    ),
                  ),
                  if (widget.onDelete != null)
                    IconButton(
                      tooltip: 'Delete task',
                      onPressed: widget.onDelete,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.neutral700,
                        size: 20,
                      ),
                    ),
                  Icon(
                    _expanded && hasSubtasks
                        ? Icons.keyboard_arrow_down
                        : Icons.chevron_right,
                    color: AppColors.neutral700,
                  ),
                ],
              ),
              if (_expanded && hasSubtasks) _Subtasks(task.subtasks),
              const SizedBox(height: AppSpacing.lg),
              const Divider(
                height: 2,
                thickness: 2,
                indent: 20,
                endIndent: 20,
                color: AppColors.purple900,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final lower = name.toLowerCase();
    final (fill, border) = lower.contains('high') || lower.contains('urgent')
        ? (const Color(0xFFF7D1B9), AppColors.accentPeach)
        : lower.contains('low')
            ? (const Color(0xFF91F880), const Color(0xFF67A061))
            : (const Color(0xFFA4ABD1), const Color(0xFF6769AB));

    return Container(
      constraints: const BoxConstraints(minWidth: 68),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadius.borderXs,
        border: Border.all(color: border),
      ),
      child: Text(
        lower.contains('priority') ? name : '$name Priority',
        textAlign: TextAlign.center,
        style: AppTypography.bodySmall,
      ),
    );
  }
}

class _Subtasks extends StatelessWidget {
  const _Subtasks(this.subtasks);

  final List<Subtask> subtasks;

  @override
  Widget build(BuildContext context) {
    final done = subtasks.where((s) => s.isCompleted).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.xl, 14, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${subtasks.length} Subtasks',
                  style: AppTypography.labelSmall),
              Text('$done / ${subtasks.length} completed',
                  style: AppTypography.labelSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: AppRadius.borderFull,
            child: ColoredBox(
              color: AppColors.progressTrack,
              child: Row(
                children: [
                  for (final (index, subtask) in subtasks.indexed)
                    Expanded(
                      child: Container(
                        height: 16,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: subtask.isCompleted
                              ? AppColors.actionSecondary
                              : null,
                          borderRadius: AppRadius.borderFull,
                        ),
                        child: Text(
                          '${index + 1}.${subtask.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: subtask.isCompleted
                                ? AppColors.textOnAction
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
