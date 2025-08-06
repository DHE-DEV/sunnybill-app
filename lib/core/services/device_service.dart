import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../app_config.dart';

class DeviceService {
  static final DeviceService _instance = DeviceService._internal();
  static DeviceService get instance => _instance;
  DeviceService._internal();

  static const String _deviceCodeKey = 'device_code';
  static const String _deviceInfoKey = 'device_info';
  
  String? _deviceCode;
  Map<String, dynamic>? _deviceInfo;

  /// Initialisiert den Device Service und generiert bei Bedarf einen Gerätecode
  Future<void> initialize() async {
    await _loadDeviceCode();
    await _loadDeviceInfo();
    
    if (_deviceCode == null) {
      await _generateAndSaveDeviceCode();
    }
  }

  /// Gibt den aktuellen Gerätecode zurück
  String get deviceCode => _deviceCode ?? '';

  /// Gibt die Geräteinformationen zurück
  Map<String, dynamic> get deviceInfo => _deviceInfo ?? {};

  /// Lädt den gespeicherten Gerätecode
  Future<void> _loadDeviceCode() async {
    final prefs = await SharedPreferences.getInstance();
    _deviceCode = prefs.getString(_deviceCodeKey);
  }

  /// Lädt die gespeicherten Geräteinformationen
  Future<void> _loadDeviceInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final deviceInfoString = prefs.getString(_deviceInfoKey);
    if (deviceInfoString != null) {
      // In einer echten App würde hier JSON.decode verwendet werden
      _deviceInfo = {'raw': deviceInfoString};
    }
  }

  /// Generiert einen neuen 4-stelligen alphanumerischen Gerätecode
  Future<void> _generateAndSaveDeviceCode() async {
    _deviceCode = _generateDeviceCode();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_deviceCodeKey, _deviceCode!);
  }

  /// Generiert einen 4-stelligen alphanumerischen Code im Format "XX-XX"
  String _generateDeviceCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    
    String code = '';
    for (int i = 0; i < AppConfig.deviceCodeLength; i++) {
      if (i == AppConfig.deviceCodeLength ~/ 2) {
        code += AppConfig.deviceCodeSeparator;
      }
      code += chars[random.nextInt(chars.length)];
    }
    
    return code;
  }

  /// Sammelt Geräteinformationen
  Future<void> _collectDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    
    try {
      final info = await deviceInfo.deviceInfo;
      _deviceInfo = info.data;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_deviceInfoKey, info.data.toString());
    } catch (e) {
      _deviceInfo = {'error': 'Could not get device info: $e'};
    }
  }

  /// Regeneriert den Gerätecode (nur für Debug-Zwecke)
  Future<void> regenerateDeviceCode() async {
    await _generateAndSaveDeviceCode();
  }

  /// Löscht alle gespeicherten Gerätedaten
  Future<void> clearDeviceData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_deviceCodeKey);
    await prefs.remove(_deviceInfoKey);
    _deviceCode = null;
    _deviceInfo = null;
  }
}