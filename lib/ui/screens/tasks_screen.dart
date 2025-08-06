import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../../core/providers/tasks_provider.dart';
import '../../core/providers/app_provider.dart';
import '../../core/models/task.dart';
import '../theme/app_theme.dart';
import '../widgets/task_item.dart';
import '../widgets/task_form_dialog.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  String _selectedStatus = 'all';
  String _selectedPriority = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _refreshTasks();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshTasks() async {
    final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
    await tasksProvider.loadTasks();
  }

  Future<void> _syncTasks(TasksProvider tasksProvider) async {
    final success = await tasksProvider.syncTasksManually();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success 
              ? 'Synchronisation erfolgreich' 
              : 'Synchronisation fehlgeschlagen',
          ),
          backgroundColor: success 
            ? Colors.green 
            : AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Platform.isIOS ? _buildCupertinoScaffold() : _buildMaterialScaffold();
  }

  Widget _buildMaterialScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aufgaben'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Alle'),
            Tab(text: 'Offen'),
            Tab(text: 'Bearbeitung'),
            Tab(text: 'Erledigt'),
          ],
        ),
        actions: [
          Consumer<AppProvider>(
            builder: (context, appProvider, child) {
              return IconButton(
                icon: Icon(
                  appProvider.isOnline ? Icons.cloud_done : Icons.cloud_off,
                  color: appProvider.isOnline ? Colors.white : Colors.red[300],
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        appProvider.isOnline ? 'Online' : 'Offline',
                      ),
                    ),
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshTasks,
          ),
          Consumer<TasksProvider>(
            builder: (context, tasksProvider, child) {
              final hasPendingSync = tasksProvider.tasksNeedingSync.isNotEmpty;
              return IconButton(
                icon: Icon(
                  Icons.sync,
                  color: hasPendingSync ? Colors.orange : Colors.white,
                ),
                onPressed: () => _syncTasks(tasksProvider),
                tooltip: hasPendingSync ? 'Synchronisation ausstehend' : 'Synchronisieren',
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTaskList('all'),
                _buildTaskList('open'),
                _buildTaskList('in_progress'),
                _buildTaskList('completed'),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateTaskDialog,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCupertinoScaffold() {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Aufgaben'),
        backgroundColor: AppTheme.surfaceColor,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.refresh),
              onPressed: _refreshTasks,
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.line_horizontal_3_decrease),
              onPressed: _showFilterDialog,
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildCupertinoSegmentedControl(),
            _buildSearchBar(),
            Expanded(child: _buildTaskList(_getSelectedStatus())),
          ],
        ),
      ),
    );
  }

  Widget _buildCupertinoSegmentedControl() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: CupertinoSegmentedControl<String>(
        children: const {
          'all': Text('Alle'),
          'open': Text('Offen'),
          'in_progress': Text('Bearbeitung'),
          'completed': Text('Erledigt'),
        },
        onValueChanged: (value) {
          setState(() {
            _selectedStatus = value;
          });
        },
        groupValue: _selectedStatus,
      ),
    );
  }

  String _getSelectedStatus() {
    if (Platform.isIOS) {
      return _selectedStatus;
    } else {
      switch (_tabController.index) {
        case 0:
          return 'all';
        case 1:
          return 'open';
        case 2:
          return 'in_progress';
        case 3:
          return 'completed';
        default:
          return 'all';
      }
    }
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Aufgaben durchsuchen...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
          ),
          filled: true,
          fillColor: AppTheme.backgroundColor,
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildTaskList(String status) {
    return Consumer<TasksProvider>(
      builder: (context, tasksProvider, child) {
        if (tasksProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (tasksProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppTheme.errorColor,
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  'Fehler beim Laden der Aufgaben',
                  style: AppTheme.titleMedium,
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  tasksProvider.error!,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spacingL),
                ElevatedButton(
                  onPressed: _refreshTasks,
                  child: const Text('Erneut versuchen'),
                ),
              ],
            ),
          );
        }

        List<Task> filteredTasks = _getFilteredTasks(tasksProvider, status);

        if (filteredTasks.isEmpty) {
          return _buildEmptyState(status);
        }

        return RefreshIndicator(
          onRefresh: _refreshTasks,
          child: ListView.builder(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            itemCount: filteredTasks.length,
            itemBuilder: (context, index) {
              final task = filteredTasks[index];
              return TaskItem(
                task: task,
                onTap: () => _showTaskDetails(task),
                onStatusChanged: (newStatus) => _updateTaskStatus(task, newStatus),
                onEdit: () => _showEditTaskDialog(task),
                onDelete: () => _deleteTask(task),
              );
            },
          ),
        );
      },
    );
  }

  List<Task> _getFilteredTasks(TasksProvider tasksProvider, String status) {
    List<Task> tasks;

    // Filter nach Status
    switch (status) {
      case 'open':
        tasks = tasksProvider.openTasks;
        break;
      case 'in_progress':
        tasks = tasksProvider.inProgressTasks;
        break;
      case 'completed':
        tasks = tasksProvider.completedTasks;
        break;
      default:
        tasks = tasksProvider.tasks;
    }

    // Filter nach Suchbegriff
    if (_searchQuery.isNotEmpty) {
      tasks = tasksProvider.searchTasks(_searchQuery);
    }

    // Filter nach Priorität
    if (_selectedPriority != 'all') {
      tasks = tasks.where((task) => task.priority == _selectedPriority).toList();
    }

    return tasks;
  }

  Widget _buildEmptyState(String status) {
    String message;
    String description;
    IconData icon;

    switch (status) {
      case 'open':
        message = 'Keine offenen Aufgaben';
        description = 'Alle Aufgaben sind bearbeitet oder erledigt';
        icon = Icons.check_circle_outline;
        break;
      case 'in_progress':
        message = 'Keine Aufgaben in Bearbeitung';
        description = 'Starten Sie mit einer neuen Aufgabe';
        icon = Icons.work_outline;
        break;
      case 'completed':
        message = 'Keine erledigten Aufgaben';
        description = 'Schließen Sie Aufgaben ab, um sie hier zu sehen';
        icon = Icons.task_alt;
        break;
      default:
        message = 'Keine Aufgaben vorhanden';
        description = 'Erstellen Sie Ihre erste Aufgabe';
        icon = Icons.add_task;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: AppTheme.textHint,
          ),
          const SizedBox(height: AppTheme.spacingL),
          Text(
            message,
            style: AppTheme.titleLarge.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            description,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textHint,
            ),
            textAlign: TextAlign.center,
          ),
          if (status == 'all') ...[
            const SizedBox(height: AppTheme.spacingL),
            ElevatedButton.icon(
              onPressed: _showCreateTaskDialog,
              icon: const Icon(Icons.add),
              label: const Text('Neue Aufgabe'),
            ),
          ],
        ],
      ),
    );
  }

  void _showCreateTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => TaskFormDialog(
        onSave: (taskData) async {
          final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
          await tasksProvider.createTask(
            title: taskData['title'],
            description: taskData['description'],
            status: taskData['status'],
            priority: taskData['priority'],
            dueDate: taskData['dueDate'],
            assignedTo: taskData['assignedTo'],
            customerId: taskData['customerId'],
          );
        },
      ),
    );
  }

  void _showEditTaskDialog(Task task) {
    showDialog(
      context: context,
      builder: (context) => TaskFormDialog(
        task: task,
        onSave: (taskData) async {
          final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
          await tasksProvider.updateTask(
            task,
            title: taskData['title'],
            description: taskData['description'],
            status: taskData['status'],
            priority: taskData['priority'],
            dueDate: taskData['dueDate'],
            assignedTo: taskData['assignedTo'],
            customerId: taskData['customerId'],
          );
        },
      ),
    );
  }

  void _showTaskDetails(Task task) {
    // Navigation zu Task-Details Screen
    // Hier würde normalerweise Navigator.push verwendet werden
  }

  Future<void> _updateTaskStatus(Task task, String newStatus) async {
    final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
    await tasksProvider.updateTaskStatus(task, newStatus);
  }

  Future<void> _deleteTask(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aufgabe löschen'),
        content: Text('Möchten Sie die Aufgabe "${task.title}" wirklich löschen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
      await tasksProvider.deleteTask(task);
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _selectedPriority,
              decoration: const InputDecoration(labelText: 'Priorität'),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('Alle')),
                DropdownMenuItem(value: 'low', child: Text('Niedrig')),
                DropdownMenuItem(value: 'medium', child: Text('Mittel')),
                DropdownMenuItem(value: 'high', child: Text('Hoch')),
                DropdownMenuItem(value: 'urgent', child: Text('Dringend')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedPriority = value!;
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedPriority = 'all';
              });
              Navigator.of(context).pop();
            },
            child: const Text('Zurücksetzen'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Anwenden'),
          ),
        ],
      ),
    );
  }
}
