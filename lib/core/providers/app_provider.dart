import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/device_service.dart';
import '../services/api_service.dart';
import '../database/database_helper.dart';

class AppProvider extends ChangeNotifier {
  bool _isOnline = true;
  bool _isLoading = false;
  String? _error;
  String _deviceCode = '';
  String? _apiKey;
  
  // Getters
  bool get isOnline => _isOnline;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get deviceCode => _deviceCode;
  String? get apiKey => _apiKey;
  bool get hasApiKey => _apiKey != null && _apiKey!.isNotEmpty;

  AppProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    setLoading(true);
    
    try {
      // Device Code laden
      _deviceCode = DeviceService.instance.deviceCode;
      
      // API Key laden
      await _loadApiKey();
      
      // Connectivity überwachen
      _checkConnectivity();
      _listenToConnectivityChanges();
      
      clearError();
    } catch (e) {
      setError('Initialisierung fehlgeschlagen: $e');
    } finally {
      setLoading(false);
    }
  }

  void setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void setError(String? error) {
    if (_error != error) {
      _error = error;
      notifyListeners();
    }
  }

  void clearError() {
    setError(null);
  }

  Future<void> _checkConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      _updateConnectivityStatus(connectivityResult);
    } catch (e) {
      debugPrint('Connectivity check failed: $e');
      _isOnline = false;
      notifyListeners();
    }
  }

  void _listenToConnectivityChanges() {
    Connectivity().onConnectivityChanged.listen((ConnectivityResult result) {
      _updateConnectivityStatus(result);
    });
  }

  void _updateConnectivityStatus(ConnectivityResult result) {
    final wasOnline = _isOnline;
    _isOnline = result != ConnectivityResult.none;
    
    if (wasOnline != _isOnline) {
      notifyListeners();
      
      if (_isOnline) {
        // Wenn wieder online, Sync starten
        _triggerSync();
      }
    }
  }

  Future<void> _triggerSync() async {
    // Hier würde die Synchronisation mit der API gestartet werden
    debugPrint('Triggering sync after connectivity restored');
  }

  Future<void> refreshDeviceCode() async {
    try {
      await DeviceService.instance.regenerateDeviceCode();
      _deviceCode = DeviceService.instance.deviceCode;
      notifyListeners();
    } catch (e) {
      setError('Gerätecode konnte nicht erneuert werden: $e');
    }
  }

  Future<void> clearAllData() async {
    setLoading(true);
    try {
      await DatabaseHelper.instance.clearAllData();
      await DeviceService.instance.clearDeviceData();
      await DeviceService.instance.initialize();
      _deviceCode = DeviceService.instance.deviceCode;
      clearError();
    } catch (e) {
      setError('Daten konnten nicht gelöscht werden: $e');
    } finally {
      setLoading(false);
    }
  }

  // App-weite Einstellungen
  Future<void> setSetting(String key, String value) async {
    try {
      await DatabaseHelper.instance.setSetting(key, value);
    } catch (e) {
      setError('Einstellung konnte nicht gespeichert werden: $e');
    }
  }

  Future<String?> getSetting(String key) async {
    try {
      return await DatabaseHelper.instance.getSetting(key);
    } catch (e) {
      setError('Einstellung konnte nicht geladen werden: $e');
      return null;
    }
  }

  // API Key Management
  Future<void> _loadApiKey() async {
    try {
      _apiKey = await getSetting('api_key');
      if (_apiKey != null && _apiKey!.isNotEmpty) {
        ApiService.instance.setToken(_apiKey!);
      }
    } catch (e) {
      debugPrint('Fehler beim Laden des API Keys: $e');
    }
  }

  Future<void> setApiKey(String apiKey) async {
    try {
      setLoading(true);
      
      // API Key validieren (Test-Request)
      ApiService.instance.setToken(apiKey);
      
      // Wenn erfolgreich, speichern
      await setSetting('api_key', apiKey);
      _apiKey = apiKey;
      
      clearError();
      notifyListeners();
    } catch (e) {
      setError('Ungültiger API Key: $e');
      ApiService.instance.setToken(''); // Token zurücksetzen
    } finally {
      setLoading(false);
    }
  }

  Future<void> clearApiKey() async {
    try {
      await setSetting('api_key', '');
      _apiKey = null;
      ApiService.instance.setToken('');
      notifyListeners();
    } catch (e) {
      setError('API Key konnte nicht gelöscht werden: $e');
    }
  }

  Future<bool> validateApiKey(String apiKey) async {
    try {
      setLoading(true);
      
      // Temporär den API Key setzen für Test
      final oldKey = _apiKey;
      ApiService.instance.setToken(apiKey);
      
      // Test-Request
      await ApiService.instance.getProfile();
      
      // Wenn erfolgreich, ist der Key gültig
      return true;
    } catch (e) {
      // Key ist ungültig, alten Key wiederherstellen
      if (_apiKey != null) {
        ApiService.instance.setToken(_apiKey!);
      }
      return false;
    } finally {
      setLoading(false);
    }
  }
}
