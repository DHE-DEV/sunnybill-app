import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/task.dart';
import '../database/database_helper.dart';
import '../services/api_service.dart';

class TasksProvider extends ChangeNotifier {
  List<Task> _tasks = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters
  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Gefilterte Listen
  List<Task> get openTasks => _tasks.where((task) => task.status == 'open').toList();
  List<Task> get inProgressTasks => _tasks.where((task) => task.status == 'in_progress').toList();
  List<Task> get completedTasks => _tasks.where((task) => task.status == 'completed').toList();
  List<Task> get tasksNeedingSync => _tasks.where((task) => task.needsSync).toList();

  TasksProvider() {
    loadTasks();
    // Verzögerte Initialisierung nach dem AppProvider
    Future.delayed(const Duration(milliseconds: 500), () {
      _attemptSync();
    });
    // Debug: Erstelle Test-Aufgaben wenn keine vorhanden
    _createTestTasksIfEmpty();
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void _setError(String? error) {
    if (_error != error) {
      _error = error;
      notifyListeners();
    }
  }

  void _clearError() {
    _setError(null);
  }

  /// Lädt alle Aufgaben aus der lokalen Datenbank
  Future<void> loadTasks() async {
    _setLoading(true);
    _clearError();
    
    try {
      _tasks = await DatabaseHelper.instance.getTasks();
      notifyListeners();
    } catch (e) {
      _setError('Aufgaben konnten nicht geladen werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Erstellt eine neue Aufgabe
  Future<void> createTask({
    required String title,
    String? description,
    required String status,
    required String priority,
    String? dueDate,
    int? assignedTo,
    int? customerId,
    int? supplierId,
    int? projectId,
  }) async {
    _setLoading(true);
    _clearError();
    
    try {
      final localId = const Uuid().v4();
      final task = Task(
        title: title,
        description: description,
        status: status,
        priority: priority,
        dueDate: dueDate,
        assignedToUser: assignedTo != null ? {'id': assignedTo} : null,
        customerId: customerId,
        supplierId: supplierId,
        projectId: projectId,
        taskTypeId: 8, // Standard Task Type ID (basierend auf API-Antwort)
        isLocal: true,
        needsSync: true,
        localId: localId,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );
      
      await DatabaseHelper.instance.insertTask(task);
      await loadTasks();
      
      // Versuche sofort zu synchronisieren, wenn online
      _attemptSync();
      
    } catch (e) {
      _setError('Aufgabe konnte nicht erstellt werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Aktualisiert eine bestehende Aufgabe
  Future<void> updateTask(Task task, {
    String? title,
    String? description,
    String? status,
    String? priority,
    String? dueDate,
    int? assignedTo,
    int? customerId,
    int? supplierId,
    int? projectId,
  }) async {
    _setLoading(true);
    _clearError();
    
    try {
      final updatedTask = task.copyWith(
        title: title ?? task.title,
        description: description ?? task.description,
        status: status ?? task.status,
        priority: priority ?? task.priority,
        dueDate: dueDate ?? task.dueDate,
        assignedToUser: assignedTo != null ? {'id': assignedTo} : task.assignedToUser,
        customerId: customerId ?? task.customerId,
        supplierId: supplierId ?? task.supplierId,
        projectId: projectId ?? task.projectId,
        needsSync: true,
        updatedAt: DateTime.now().toIso8601String(),
      );
      
      await DatabaseHelper.instance.updateTask(updatedTask);
      await loadTasks();
      
      // Versuche sofort zu synchronisieren, wenn online
      _attemptSync();
      
    } catch (e) {
      _setError('Aufgabe konnte nicht aktualisiert werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Löscht eine Aufgabe
  Future<void> deleteTask(Task task) async {
    _setLoading(true);
    _clearError();
    
    try {
      // Verwende localId für lokale Aufgaben oder id für Server-Aufgaben
      if (task.localId != null) {
        await DatabaseHelper.instance.deleteTaskByLocalId(task.localId!);
      } else if (task.id != null) {
        await DatabaseHelper.instance.deleteTask(task.id!);
      }
      await loadTasks();
      
      // Wenn die Aufgabe auf dem Server existiert, markiere sie zum Löschen
      if (task.id != null && !task.isLocal) {
        // Hier würde die Löschung auf dem Server implementiert werden
        _attemptSync();
      }
      
    } catch (e) {
      _setError('Aufgabe konnte nicht gelöscht werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Ändert den Status einer Aufgabe
  Future<void> updateTaskStatus(Task task, String newStatus) async {
    await updateTask(task, status: newStatus);
  }

  /// Weist eine Aufgabe einem Benutzer zu
  Future<void> assignTask(Task task, int userId) async {
    await updateTask(task, assignedTo: userId);
  }

  /// Synchronisiert Aufgaben mit der API
  Future<void> syncTasks() async {
    _setLoading(true);
    _clearError();
    
    try {
      // Lade Aufgaben von der API
      await _syncFromServer();
      
      // Sende lokale Änderungen an die API
      await _syncToServer();
      
      await loadTasks();
      
    } catch (e) {
      _setError('Synchronisation fehlgeschlagen: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Lädt Aufgaben vom Server
  Future<void> _syncFromServer() async {
    try {
      final serverTasks = await ApiService.instance.getTasks();
      
      for (final serverTask in serverTasks) {
        // Prüfe ob die Aufgabe bereits lokal existiert
        final existingTasks = _tasks.where((t) => t.id == serverTask.id).toList();
        
        if (existingTasks.isEmpty) {
          // Neue Aufgabe vom Server
          await DatabaseHelper.instance.insertTask(serverTask);
        } else {
          // Aktualisiere bestehende Aufgabe, wenn Server-Version neuer ist
          final existingTask = existingTasks.first;
          if (_isServerVersionNewer(existingTask, serverTask)) {
            await DatabaseHelper.instance.updateTask(serverTask);
          }
        }
      }
    } catch (e) {
      debugPrint('Fehler beim Laden vom Server: $e');
      rethrow;
    }
  }

  /// Sendet lokale Änderungen an den Server
  Future<void> _syncToServer() async {
    try {
      final tasksToSync = await DatabaseHelper.instance.getTasksNeedingSync();
      
      for (final task in tasksToSync) {
        if (task.isLocal) {
          // Neue Aufgabe erstellen
          final serverTask = await ApiService.instance.createTask(task);
          
          // Lokale Aufgabe mit Server-ID aktualisieren
          final updatedTask = task.copyWith(
            id: serverTask.id,
            isLocal: false,
            needsSync: false,
          );
          await DatabaseHelper.instance.updateTask(updatedTask);
          
        } else if (task.id != null) {
          // Bestehende Aufgabe aktualisieren
          await ApiService.instance.updateTask(task.id!, task);
          
          // Sync-Flag zurücksetzen
          final updatedTask = task.copyWith(needsSync: false);
          await DatabaseHelper.instance.updateTask(updatedTask);
        }
      }
    } catch (e) {
      debugPrint('Fehler beim Senden an Server: $e');
      rethrow;
    }
  }

  /// Prüft ob die Server-Version neuer ist
  bool _isServerVersionNewer(Task localTask, Task serverTask) {
    if (localTask.updatedAt == null || serverTask.updatedAt == null) {
      return false;
    }
    
    final localDate = DateTime.parse(localTask.updatedAt!);
    final serverDate = DateTime.parse(serverTask.updatedAt!);
    
    return serverDate.isAfter(localDate);
  }

  /// Versucht eine Synchronisation, wenn möglich
  void _attemptSync() {
    Future.delayed(const Duration(seconds: 1), () async {
      if (await _canSync()) {
        syncTasks();
      } else {
        debugPrint('Sync nicht möglich: Kein Internet oder API Token');
      }
    });
  }

  /// Prüft ob eine Synchronisation möglich ist
  Future<bool> _canSync() async {
    // Prüfe API Token
    if (!ApiService.instance.hasToken) {
      debugPrint('Sync nicht möglich: Kein API Token konfiguriert');
      return false;
    }

    // Prüfe Internetverbindung
    try {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        debugPrint('Sync nicht möglich: Keine Internetverbindung');
        return false;
      }
      
      // Teste API-Verbindung mit einem einfachen Request
      await ApiService.instance.getProfile();
      debugPrint('Sync möglich: Internet und API erreichbar');
      return true;
      
    } catch (e) {
      debugPrint('Sync nicht möglich: API-Fehler - $e');
      return false;
    }
  }

  /// Manueller Sync-Trigger mit Benutzer-Feedback
  Future<bool> syncTasksManually() async {
    if (!await _canSync()) {
      _setError('Synchronisation nicht möglich. Überprüfen Sie Ihre Internetverbindung und API-Konfiguration.');
      return false;
    }

    try {
      await syncTasks();
      debugPrint('Manuelle Synchronisation erfolgreich');
      return true;
    } catch (e) {
      _setError('Synchronisation fehlgeschlagen: $e');
      return false;
    }
  }

  /// Synchronisiert nur wenn notwendig und möglich
  Future<void> syncTasksIfNeeded() async {
    if (tasksNeedingSync.isNotEmpty && await _canSync()) {
      try {
        await syncTasks();
        debugPrint('Automatische Synchronisation erfolgreich');
      } catch (e) {
        debugPrint('Automatische Synchronisation fehlgeschlagen: $e');
      }
    }
  }

  /// Filtert Aufgaben nach Status
  List<Task> getTasksByStatus(String status) {
    return _tasks.where((task) => task.status == status).toList();
  }

  /// Filtert Aufgaben nach Priorität
  List<Task> getTasksByPriority(String priority) {
    return _tasks.where((task) => task.priority == priority).toList();
  }

  /// Filtert Aufgaben nach Kunde
  List<Task> getTasksByCustomer(int customerId) {
    return _tasks.where((task) => task.customerId == customerId).toList();
  }

  /// Sucht Aufgaben nach Titel oder Beschreibung
  List<Task> searchTasks(String query) {
    final lowerQuery = query.toLowerCase();
    return _tasks.where((task) {
      return task.title.toLowerCase().contains(lowerQuery) ||
             (task.description?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  /// Erstellt Test-Aufgaben wenn die Datenbank leer ist (nur für Entwicklung)
  Future<void> _createTestTasksIfEmpty() async {
    try {
      final existingTasks = await DatabaseHelper.instance.getTasks();
      if (existingTasks.isEmpty) {
        debugPrint('Erstelle Test-Aufgaben für Entwicklung...');
        
        // Test-Aufgabe 1: Offen, hohe Priorität, wartet auf Sync
        await createTask(
          title: 'Wartung Solar Anlage Müller',
          description: 'Jährliche Wartung der Solaranlage bei Familie Müller durchführen',
          status: 'open',
          priority: 'high',
          dueDate: DateTime.now().add(const Duration(days: 2)).toIso8601String().split('T')[0],
          customerId: 1,
        );
        
        // Test-Aufgabe 2: In Bearbeitung, mittlere Priorität
        await createTask(
          title: 'Installation neuer Wechselrichter',
          description: 'Defekten Wechselrichter in der Anlage Schmidt austauschen',
          status: 'in_progress',
          priority: 'medium',
          dueDate: DateTime.now().add(const Duration(days: 5)).toIso8601String().split('T')[0],
          customerId: 2,
        );
        
        // Test-Aufgabe 3: Abgeschlossen
        await createTask(
          title: 'Dokumentation Update',
          description: 'Betriebshandbuch für neue Anlagen aktualisieren',
          status: 'completed',
          priority: 'low',
          dueDate: DateTime.now().subtract(const Duration(days: 1)).toIso8601String().split('T')[0],
        );
        
        // Test-Aufgabe 4: Dringend, heute fällig
        await createTask(
          title: 'Notfall-Reparatur Anlage Weber',
          description: 'Dringende Reparatur nach Unwetterschaden',
          status: 'open',
          priority: 'urgent',
          dueDate: DateTime.now().toIso8601String().split('T')[0],
          customerId: 3,
        );

        debugPrint('Test-Aufgaben erfolgreich erstellt');
      }
    } catch (e) {
      debugPrint('Fehler beim Erstellen der Test-Aufgaben: $e');
    }
  }
}
