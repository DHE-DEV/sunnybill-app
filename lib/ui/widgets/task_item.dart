import 'package:flutter/material.dart';
import '../../core/models/task.dart';
import '../theme/app_theme.dart';

class TaskItem extends StatelessWidget {
  final Task task;
  final VoidCallback? onTap;
  final Function(String)? onStatusChanged;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TaskItem({
    super.key,
    required this.task,
    this.onTap,
    this.onStatusChanged,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      style: AppTheme.titleMedium.copyWith(
                        decoration: task.status == 'completed' 
                            ? TextDecoration.lineThrough 
                            : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (task.description != null && task.description!.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  task.description!,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppTheme.spacingM),
              Row(
                children: [
                  _PriorityIndicator(priority: task.priority),
                  const SizedBox(width: AppTheme.spacingM),
                  _StatusChip(
                    status: task.status,
                    onChanged: onStatusChanged,
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 20),
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          onEdit?.call();
                          break;
                        case 'delete':
                          onDelete?.call();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 16),
                            SizedBox(width: 8),
                            Text('Bearbeiten'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 16, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Löschen', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (task.dueDate != null) ...[
                    const SizedBox(width: AppTheme.spacingS),
                    Icon(
                      Icons.schedule,
                      size: 16,
                      color: _getDueDateColor(task.dueDate!),
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Text(
                      _formatDate(task.dueDate!),
                      style: AppTheme.bodySmall.copyWith(
                        color: _getDueDateColor(task.dueDate!),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const Spacer(),
                  _buildSyncStatusIndicator(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getDueDateColor(String dateString) {
    try {
      final dueDate = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = dueDate.difference(now).inDays;
      
      if (difference < 0) {
        return AppTheme.errorColor; // Überfällig
      } else if (difference == 0) {
        return AppTheme.warningColor; // Heute fällig
      } else if (difference <= 3) {
        return AppTheme.accentColor; // Bald fällig
      } else {
        return AppTheme.textHint; // Normal
      }
    } catch (e) {
      return AppTheme.textHint;
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = date.difference(now).inDays;
      
      if (difference == 0) {
        return 'Heute';
      } else if (difference == 1) {
        return 'Morgen';
      } else if (difference == -1) {
        return 'Gestern';
      } else if (difference > 0) {
        return 'in $difference Tagen';
      } else {
        return 'vor ${-difference} Tagen';
      }
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildSyncStatusIndicator() {
    if (task.needsSync || task.isLocal) {
      return Tooltip(
        message: task.needsSync 
            ? 'Wartet auf Synchronisierung mit dem Live System'
            : 'Nur lokal gespeichert',
        child: Container(
          padding: const EdgeInsets.all(2),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.cloud,
                size: 18,
                color: task.needsSync 
                    ? AppTheme.warningColor 
                    : AppTheme.textHint,
              ),
              if (task.needsSync)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      size: 6,
                      color: AppTheme.errorColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  final Function(String)? onChanged;

  const _StatusChip({
    required this.status,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getStatusColor(status);
    final label = _getStatusLabel(status);

    return GestureDetector(
      onTap: onChanged != null ? () => _showStatusMenu(context) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingS,
          vertical: AppTheme.spacingXS,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusS),
          border: Border.all(
            color: color.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppTheme.spacingS),
            Text(
              label,
              style: AppTheme.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onChanged != null) ...[
              const SizedBox(width: AppTheme.spacingS),
              Icon(
                Icons.keyboard_arrow_down,
                size: 12,
                color: color,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showStatusMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Status ändern',
              style: AppTheme.titleMedium,
            ),
            const SizedBox(height: AppTheme.spacingM),
            ...['open', 'in_progress', 'completed', 'cancelled'].map(
              (statusOption) => ListTile(
                leading: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppTheme.getStatusColor(statusOption),
                    shape: BoxShape.circle,
                  ),
                ),
                title: Text(_getStatusLabel(statusOption)),
                selected: status == statusOption,
                onTap: () {
                  Navigator.of(context).pop();
                  if (status != statusOption) {
                    onChanged?.call(statusOption);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return 'Offen';
      case 'in_progress':
        return 'In Bearbeitung';
      case 'completed':
        return 'Abgeschlossen';
      case 'cancelled':
        return 'Abgebrochen';
      default:
        return status;
    }
  }
}

class _PriorityIndicator extends StatelessWidget {
  final String priority;

  const _PriorityIndicator({required this.priority});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.getPriorityColor(priority);
    final label = _getPriorityLabel(priority);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppTheme.spacingS),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _getPriorityLabel(String priority) {
    switch (priority.toLowerCase()) {
      case 'low':
        return 'Niedrig';
      case 'medium':
        return 'Mittel';
      case 'high':
        return 'Hoch';
      case 'urgent':
        return 'Dringend';
      default:
        return priority;
    }
  }
}
