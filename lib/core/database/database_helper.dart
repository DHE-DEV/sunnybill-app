import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../app_config.dart';
import '../models/task.dart';
import '../models/solar_plant.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static DatabaseHelper get instance => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, AppConfig.databaseName);

    return await openDatabase(
      path,
      version: AppConfig.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tasks Tabelle
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        title TEXT NOT NULL,
        description TEXT,
        status TEXT NOT NULL,
        priority TEXT NOT NULL,
        due_date TEXT,
        assigned_to INTEGER,
        customer_id INTEGER,
        supplier_id INTEGER,
        project_id INTEGER,
        created_at TEXT,
        updated_at TEXT,
        is_local INTEGER DEFAULT 0,
        needs_sync INTEGER DEFAULT 0,
        local_id TEXT UNIQUE
      )
    ''');

    // Solar Plants Tabelle
    await db.execute('''
      CREATE TABLE solar_plants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        server_id INTEGER,
        plant_number TEXT,
        name TEXT NOT NULL,
        location TEXT,
        total_capacity_kw REAL,
        status TEXT NOT NULL,
        customer_id INTEGER,
        created_at TEXT,
        updated_at TEXT,
        is_local INTEGER DEFAULT 0,
        needs_sync INTEGER DEFAULT 0,
        local_id TEXT UNIQUE
      )
    ''');

    // Sync Status Tabelle
    await db.execute('''
      CREATE TABLE sync_status (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        last_sync TEXT,
        sync_in_progress INTEGER DEFAULT 0
      )
    ''');

    // App Settings Tabelle
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    // Initiale Sync-Status Einträge
    await db.insert('sync_status', {
      'table_name': 'tasks',
      'last_sync': null,
      'sync_in_progress': 0,
    });

    await db.insert('sync_status', {
      'table_name': 'solar_plants',
      'last_sync': null,
      'sync_in_progress': 0,
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Hier würden Migrations für zukünftige Versionen implementiert
  }

  // TASKS CRUD Operations
  Future<int> insertTask(Task task) async {
    final db = await database;
    return await db.insert('tasks', _taskToMap(task));
  }

  Future<List<Task>> getTasks() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('tasks');
    return List.generate(maps.length, (i) => _mapToTask(maps[i]));
  }

  Future<Task?> getTask(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return _mapToTask(maps.first);
    }
    return null;
  }

  Future<int> updateTask(Task task) async {
    final db = await database;
    return await db.update(
      'tasks',
      _taskToMap(task),
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<int> deleteTask(int id) async {
    final db = await database;
    return await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteTaskByLocalId(String localId) async {
    final db = await database;
    return await db.delete(
      'tasks',
      where: 'local_id = ?',
      whereArgs: [localId],
    );
  }

  Future<List<Task>> getTasksNeedingSync() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'tasks',
      where: 'needs_sync = ?',
      whereArgs: [1],
    );
    return List.generate(maps.length, (i) => _mapToTask(maps[i]));
  }

  // SOLAR PLANTS CRUD Operations
  Future<int> insertSolarPlant(SolarPlant plant) async {
    final db = await database;
    return await db.insert('solar_plants', _solarPlantToMap(plant));
  }

  Future<List<SolarPlant>> getSolarPlants() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('solar_plants');
    return List.generate(maps.length, (i) => _mapToSolarPlant(maps[i]));
  }

  Future<SolarPlant?> getSolarPlant(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'solar_plants',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return _mapToSolarPlant(maps.first);
    }
    return null;
  }

  Future<int> updateSolarPlant(SolarPlant plant) async {
    final db = await database;
    return await db.update(
      'solar_plants',
      _solarPlantToMap(plant),
      where: 'id = ?',
      whereArgs: [plant.id],
    );
  }

  Future<int> deleteSolarPlant(int id) async {
    final db = await database;
    return await db.delete(
      'solar_plants',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<SolarPlant>> getSolarPlantsNeedingSync() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'solar_plants',
      where: 'needs_sync = ?',
      whereArgs: [1],
    );
    return List.generate(maps.length, (i) => _mapToSolarPlant(maps[i]));
  }

  // SYNC STATUS Operations
  Future<void> updateSyncStatus(String tableName, String lastSync) async {
    final db = await database;
    await db.update(
      'sync_status',
      {'last_sync': lastSync},
      where: 'table_name = ?',
      whereArgs: [tableName],
    );
  }

  Future<String?> getLastSyncTime(String tableName) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sync_status',
      where: 'table_name = ?',
      whereArgs: [tableName],
    );
    if (maps.isNotEmpty) {
      return maps.first['last_sync'] as String?;
    }
    return null;
  }

  // APP SETTINGS Operations
  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (maps.isNotEmpty) {
      return maps.first['value'] as String?;
    }
    return null;
  }

  // Helper Methods
  Map<String, dynamic> _taskToMap(Task task) {
    return {
      'server_id': task.id,
      'title': task.title,
      'description': task.description,
      'status': task.status,
      'priority': task.priority,
      'due_date': task.dueDate,
      'assigned_to': task.assignedTo,
      'customer_id': task.customerId,
      'supplier_id': task.supplierId,
      'project_id': task.projectId,
      'created_at': task.createdAt,
      'updated_at': task.updatedAt,
      'is_local': task.isLocal ? 1 : 0,
      'needs_sync': task.needsSync ? 1 : 0,
      'local_id': task.localId,
    };
  }

  Task _mapToTask(Map<String, dynamic> map) {
    return Task(
      id: map['server_id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String?,
      status: map['status'] as String,
      priority: map['priority'] as String,
      dueDate: map['due_date'] as String?,
      assignedToUser: map['assigned_to'] != null ? {'id': map['assigned_to']} : null,
      customerId: map['customer_id'] as int?,
      supplierId: map['supplier_id'] as int?,
      projectId: map['project_id'] as int?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      isLocal: (map['is_local'] as int) == 1,
      needsSync: (map['needs_sync'] as int) == 1,
      localId: map['local_id'] as String?,
    );
  }

  Map<String, dynamic> _solarPlantToMap(SolarPlant plant) {
    return {
      'server_id': plant.id,
      'plant_number': plant.plantNumber,
      'name': plant.name,
      'location': plant.location,
      'total_capacity_kw': plant.totalCapacityKw,
      'status': plant.status,
      'customer_id': plant.customerId,
      'created_at': plant.createdAt,
      'updated_at': plant.updatedAt,
      'is_local': plant.isLocal ? 1 : 0,
      'needs_sync': plant.needsSync ? 1 : 0,
      'local_id': plant.localId,
    };
  }

  SolarPlant _mapToSolarPlant(Map<String, dynamic> map) {
    return SolarPlant(
      id: map['server_id'] as int?,
      plantNumber: map['plant_number'] as String?,
      name: map['name'] as String,
      location: map['location'] as String?,
      totalCapacityKw: map['total_capacity_kw'] as double?,
      status: map['status'] as String,
      customerId: map['customer_id'] as int?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      isLocal: (map['is_local'] as int) == 1,
      needsSync: (map['needs_sync'] as int) == 1,
      localId: map['local_id'] as String?,
    );
  }

  // Database cleanup
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('tasks');
    await db.delete('solar_plants');
    await db.delete('app_settings');
    await db.update('sync_status', {'last_sync': null});
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
