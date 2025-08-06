import 'package:flutter/material.dart';
import '../../core/models/task.dart';
import '../theme/app_theme.dart';

class TaskFormDialog extends StatefulWidget {
  final Task? task;
  final Function(Map<String, dynamic>) onSave;

  const TaskFormDialog({
    super.key,
    this.task,
    required this.onSave,
  });

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  String _status = 'open';
  String _priority = 'medium';
  DateTime? _dueDate;
  int? _assignedTo;
  int? _customerId;
  
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.task != null) {
      _initializeWithTask(widget.task!);
    }
  }

  void _initializeWithTask(Task task) {
    _titleController.text = task.title;
    _descriptionController.text = task.description ?? '';
    _status = task.status;
    _priority = task.priority;
    _assignedTo = task.assignedTo;
    _customerId = task.customerId;
    
    if (task.dueDate != null) {
      try {
        _dueDate = DateTime.parse(task.dueDate!);
      } catch (e) {
        // Ignore parsing errors
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  widget.task == null ? 'Neue Aufgabe' : 'Aufgabe bearbeiten',
                  style: AppTheme.titleLarge,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingL),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Titel *',
                          hintText: 'Geben Sie einen Titel ein',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Titel ist erforderlich';
                          }
                          return null;
                        },
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const SizedBox(height: AppTheme.spacingM),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Beschreibung',
                          hintText: 'Optionale Beschreibung',
                        ),
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const SizedBox(height: AppTheme.spacingM),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _status,
                              decoration: const InputDecoration(
                                labelText: 'Status',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'open',
                                  child: Text('Offen'),
                                ),
                                DropdownMenuItem(
                                  value: 'in_progress',
                                  child: Text('In Bearbeitung'),
                                ),
                                DropdownMenuItem(
                                  value: 'completed',
                                  child: Text('Abgeschlossen'),
                                ),
                                DropdownMenuItem(
                                  value: 'cancelled',
                                  child: Text('Abgebrochen'),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _status = value!;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacingM),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _priority,
                              decoration: const InputDecoration(
                                labelText: 'Priorität',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'low',
                                  child: Text('Niedrig'),
                                ),
                                DropdownMenuItem(
                                  value: 'medium',
                                  child: Text('Mittel'),
                                ),
                                DropdownMenuItem(
                                  value: 'high',
                                  child: Text('Hoch'),
                                ),
                                DropdownMenuItem(
                                  value: 'urgent',
                                  child: Text('Dringend'),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _priority = value!;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingM),
                      InkWell(
                        onTap: _selectDueDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Fälligkeitsdatum',
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          child: Text(
                            _dueDate != null
                                ? _formatDate(_dueDate!)
                                : 'Kein Datum ausgewählt',
                            style: TextStyle(
                              color: _dueDate != null
                                  ? AppTheme.textPrimary
                                  : AppTheme.textHint,
                            ),
                          ),
                        ),
                      ),
                      if (_dueDate != null) ...[
                        const SizedBox(height: AppTheme.spacingS),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _dueDate = null;
                            });
                          },
                          icon: const Icon(Icons.clear, size: 16),
                          label: const Text('Datum entfernen'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppTheme.spacingM),
                      // Hier könnten weitere Felder für assignedTo und customerId hinzugefügt werden
                      // wenn entsprechende Dropdown-Daten verfügbar sind
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingL),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                    child: const Text('Abbrechen'),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveTask,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.task == null ? 'Erstellen' : 'Speichern'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDueDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      locale: const Locale('de', 'DE'),
    );

    if (selectedDate != null) {
      setState(() {
        _dueDate = selectedDate;
      });
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(date.year, date.month, date.day);
    
    if (selectedDay == today) {
      return 'Heute';
    } else if (selectedDay == today.add(const Duration(days: 1))) {
      return 'Morgen';
    } else if (selectedDay == today.subtract(const Duration(days: 1))) {
      return 'Gestern';
    } else {
      return '${date.day}.${date.month}.${date.year}';
    }
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final taskData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty 
            ? null 
            : _descriptionController.text.trim(),
        'status': _status,
        'priority': _priority,
        'dueDate': _dueDate?.toIso8601String(),
        'assignedTo': _assignedTo,
        'customerId': _customerId,
      };

      await widget.onSave(taskData);
      
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.task == null 
                  ? 'Aufgabe erfolgreich erstellt' 
                  : 'Aufgabe erfolgreich aktualisiert',
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Fehler beim Speichern: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}