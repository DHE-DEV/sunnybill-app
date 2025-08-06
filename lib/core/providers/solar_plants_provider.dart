import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/solar_plant.dart';
import '../database/database_helper.dart';
import '../services/api_service.dart';

class SolarPlantsProvider extends ChangeNotifier {
  List<SolarPlant> _solarPlants = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters
  List<SolarPlant> get solarPlants => _solarPlants;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Gefilterte Listen
  List<SolarPlant> get activePlants => _solarPlants.where((plant) => plant.status == 'active').toList();
  List<SolarPlant> get inactivePlants => _solarPlants.where((plant) => plant.status == 'inactive').toList();
  List<SolarPlant> get plantsInMaintenance => _solarPlants.where((plant) => plant.status == 'maintenance').toList();
  List<SolarPlant> get plantsNeedingSync => _solarPlants.where((plant) => plant.needsSync).toList();

  SolarPlantsProvider() {
    loadSolarPlants();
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

  /// Lädt alle Solaranlagen aus der lokalen Datenbank
  Future<void> loadSolarPlants() async {
    _setLoading(true);
    _clearError();
    
    try {
      _solarPlants = await DatabaseHelper.instance.getSolarPlants();
      notifyListeners();
    } catch (e) {
      _setError('Solaranlagen konnten nicht geladen werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Erstellt eine neue Solaranlage
  Future<void> createSolarPlant({
    String? plantNumber,
    required String name,
    String? location,
    double? totalCapacityKw,
    required String status,
    int? customerId,
  }) async {
    _setLoading(true);
    _clearError();
    
    try {
      final localId = const Uuid().v4();
      final plant = SolarPlant(
        plantNumber: plantNumber,
        name: name,
        location: location,
        totalCapacityKw: totalCapacityKw,
        status: status,
        customerId: customerId,
        isLocal: true,
        needsSync: true,
        localId: localId,
        createdAt: DateTime.now().toIso8601String(),
        updatedAt: DateTime.now().toIso8601String(),
      );
      
      await DatabaseHelper.instance.insertSolarPlant(plant);
      await loadSolarPlants();
      
      // Versuche sofort zu synchronisieren, wenn online
      _attemptSync();
      
    } catch (e) {
      _setError('Solaranlage konnte nicht erstellt werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Aktualisiert eine bestehende Solaranlage
  Future<void> updateSolarPlant(SolarPlant plant, {
    String? plantNumber,
    String? name,
    String? location,
    double? totalCapacityKw,
    String? status,
    int? customerId,
  }) async {
    _setLoading(true);
    _clearError();
    
    try {
      final updatedPlant = plant.copyWith(
        plantNumber: plantNumber ?? plant.plantNumber,
        name: name ?? plant.name,
        location: location ?? plant.location,
        totalCapacityKw: totalCapacityKw ?? plant.totalCapacityKw,
        status: status ?? plant.status,
        customerId: customerId ?? plant.customerId,
        needsSync: true,
        updatedAt: DateTime.now().toIso8601String(),
      );
      
      await DatabaseHelper.instance.updateSolarPlant(updatedPlant);
      await loadSolarPlants();
      
      // Versuche sofort zu synchronisieren, wenn online
      _attemptSync();
      
    } catch (e) {
      _setError('Solaranlage konnte nicht aktualisiert werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Löscht eine Solaranlage
  Future<void> deleteSolarPlant(SolarPlant plant) async {
    _setLoading(true);
    _clearError();
    
    try {
      if (plant.id != null) {
        await DatabaseHelper.instance.deleteSolarPlant(plant.id!);
      }
      await loadSolarPlants();
      
      // Wenn die Solaranlage auf dem Server existiert, markiere sie zum Löschen
      if (plant.id != null && !plant.isLocal) {
        // Hier würde die Löschung auf dem Server implementiert werden
        _attemptSync();
      }
      
    } catch (e) {
      _setError('Solaranlage konnte nicht gelöscht werden: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Ändert den Status einer Solaranlage
  Future<void> updatePlantStatus(SolarPlant plant, String newStatus) async {
    await updateSolarPlant(plant, status: newStatus);
  }

  /// Synchronisiert Solaranlagen mit der API
  Future<void> syncSolarPlants() async {
    _setLoading(true);
    _clearError();
    
    try {
      // Lade Solaranlagen von der API
      await _syncFromServer();
      
      // Sende lokale Änderungen an die API
      await _syncToServer();
      
      await loadSolarPlants();
      
    } catch (e) {
      _setError('Synchronisation fehlgeschlagen: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Lädt Solaranlagen vom Server
  Future<void> _syncFromServer() async {
    try {
      final serverPlants = await ApiService.instance.getSolarPlants();
      
      for (final serverPlant in serverPlants) {
        // Prüfe ob die Solaranlage bereits lokal existiert
        final existingPlants = _solarPlants.where((p) => p.id == serverPlant.id).toList();
        
        if (existingPlants.isEmpty) {
          // Neue Solaranlage vom Server
          await DatabaseHelper.instance.insertSolarPlant(serverPlant);
        } else {
          // Aktualisiere bestehende Solaranlage, wenn Server-Version neuer ist
          final existingPlant = existingPlants.first;
          if (_isServerVersionNewer(existingPlant, serverPlant)) {
            await DatabaseHelper.instance.updateSolarPlant(serverPlant);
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
      final plantsToSync = await DatabaseHelper.instance.getSolarPlantsNeedingSync();
      
      for (final plant in plantsToSync) {
        if (plant.isLocal) {
          // Neue Solaranlage erstellen
          final serverPlant = await ApiService.instance.createSolarPlant(plant);
          
          // Lokale Solaranlage mit Server-ID aktualisieren
          final updatedPlant = plant.copyWith(
            id: serverPlant.id,
            isLocal: false,
            needsSync: false,
          );
          await DatabaseHelper.instance.updateSolarPlant(updatedPlant);
          
        } else if (plant.id != null) {
          // Bestehende Solaranlage aktualisieren
          await ApiService.instance.updateSolarPlant(plant.id!, plant);
          
          // Sync-Flag zurücksetzen
          final updatedPlant = plant.copyWith(needsSync: false);
          await DatabaseHelper.instance.updateSolarPlant(updatedPlant);
        }
      }
    } catch (e) {
      debugPrint('Fehler beim Senden an Server: $e');
      rethrow;
    }
  }

  /// Prüft ob die Server-Version neuer ist
  bool _isServerVersionNewer(SolarPlant localPlant, SolarPlant serverPlant) {
    if (localPlant.updatedAt == null || serverPlant.updatedAt == null) {
      return false;
    }
    
    final localDate = DateTime.parse(localPlant.updatedAt!);
    final serverDate = DateTime.parse(serverPlant.updatedAt!);
    
    return serverDate.isAfter(localDate);
  }

  /// Versucht eine Synchronisation, wenn möglich
  void _attemptSync() {
    // Hier würde geprüft werden, ob eine Internetverbindung besteht
    // und dann die Synchronisation gestartet werden
    Future.delayed(const Duration(seconds: 1), () {
      syncSolarPlants();
    });
  }

  /// Filtert Solaranlagen nach Status
  List<SolarPlant> getPlantsByStatus(String status) {
    return _solarPlants.where((plant) => plant.status == status).toList();
  }

  /// Filtert Solaranlagen nach Kunde
  List<SolarPlant> getPlantsByCustomer(int customerId) {
    return _solarPlants.where((plant) => plant.customerId == customerId).toList();
  }

  /// Sucht Solaranlagen nach Name oder Standort
  List<SolarPlant> searchPlants(String query) {
    final lowerQuery = query.toLowerCase();
    return _solarPlants.where((plant) {
      return plant.name.toLowerCase().contains(lowerQuery) ||
             (plant.location?.toLowerCase().contains(lowerQuery) ?? false) ||
             (plant.plantNumber?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
  }

  /// Berechnet die Gesamtkapazität aller aktiven Anlagen
  double get totalActiveCapacity {
    return activePlants.fold(0.0, (sum, plant) => sum + (plant.totalCapacityKw ?? 0.0));
  }

  /// Gibt die Anzahl der Anlagen nach Status zurück
  Map<String, int> get plantCountByStatus {
    final counts = <String, int>{};
    for (final plant in _solarPlants) {
      counts[plant.status] = (counts[plant.status] ?? 0) + 1;
    }
    return counts;
  }

  /// Gibt Statistiken über die Solaranlagen zurück
  Map<String, dynamic> get statistics {
    return {
      'total_plants': _solarPlants.length,
      'active_plants': activePlants.length,
      'inactive_plants': inactivePlants.length,
      'maintenance_plants': plantsInMaintenance.length,
      'total_capacity': _solarPlants.fold(0.0, (sum, plant) => sum + (plant.totalCapacityKw ?? 0.0)),
      'active_capacity': totalActiveCapacity,
      'plants_needing_sync': plantsNeedingSync.length,
    };
  }
}