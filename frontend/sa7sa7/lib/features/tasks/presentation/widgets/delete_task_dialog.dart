import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// User selection returned by [DeleteTaskDialog.show].
enum DeleteTaskAction {
  softDelete,
  hardDelete,
}

/// Confirmation dialog styled with SA7SA7 Figma tokens supporting both
/// soft delete (`hard=false`) and permanent hard delete (`hard=true`).
class DeleteTaskDialog extends StatefulWidget {
  const DeleteTaskDialog({
    super.key,
    required this.taskTitle,
    this.hasSubtasks = false,
  });

  final String taskTitle;
  final bool hasSubtasks;

  /// Shows the confirmation dialog and returns the chosen [DeleteTaskAction],
  /// or `null` if the user cancels.
  static Future<DeleteTaskAction?> show(
    BuildContext context, {
    required String taskTitle,
    bool hasSubtasks = false,
  }) {
    return showDialog<DeleteTaskAction>(
      context: context,
      builder: (_) => DeleteTaskDialog(
        taskTitle: taskTitle,
        hasSubtasks: hasSubtasks,
      ),
    );
  }

  @override
  State<DeleteTaskDialog> createState() => _DeleteTaskDialogState();
}

class _DeleteTaskDialogState extends State<DeleteTaskDialog> {
  bool _confirmHardDelete = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.borderMd,
        side: BorderSide(color: AppColors.purple500),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _confirmHardDelete
                        ? AppColors.statusError.withValues(alpha: 0.14)
                        : AppColors.accentPeach.withValues(alpha: 0.45),
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: Icon(
                    _confirmHardDelete
                        ? Icons.delete_forever_outlined
                        : Icons.delete_outline,
                    color: _confirmHardDelete
                        ? AppColors.statusError
                        : AppColors.purple900,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _confirmHardDelete ? 'Delete Permanently?' : 'Delete Task?',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              _confirmHardDelete
                  ? 'This will permanently delete "${widget.taskTitle}"${widget.hasSubtasks ? ' and all of its subtasks' : ''}. This action cannot be undone.'
                  : 'Remove "${widget.taskTitle}" from your active tasks list?',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.neutral700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: () =>
                  setState(() => _confirmHardDelete = !_confirmHardDelete),
              borderRadius: AppRadius.borderXs,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Checkbox(
                      value: _confirmHardDelete,
                      activeColor: AppColors.statusError,
                      onChanged: (value) => setState(
                        () => _confirmHardDelete = value ?? false,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Permanently delete task and its children',
                        style: AppTypography.bodySmall.copyWith(
                          color: _confirmHardDelete
                              ? AppColors.statusError
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.neutral700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    _confirmHardDelete
                        ? DeleteTaskAction.hardDelete
                        : DeleteTaskAction.softDelete,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _confirmHardDelete
                        ? AppColors.statusError
                        : AppColors.purple900,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.borderSm,
                    ),
                  ),
                  child: Text(
                    _confirmHardDelete ? 'Delete Forever' : 'Delete',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
