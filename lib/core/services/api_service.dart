import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../app_config.dart';
import '../models/task.dart';
import '../models/solar_plant.dart';

/// API Call Log für Debug-Zwecke
class ApiCallLog {
  final String method;
  final String url;
  final Map<String, String> headers;
  final String? requestBody;
  final int? statusCode;
  final String? responseBody;
  final String? error;
  final DateTime timestamp;
  final Duration? duration;

  ApiCallLog({
    required this.method,
    required this.url,
    required this.headers,
    this.requestBody,
    this.statusCode,
    this.responseBody,
    this.error,
    required this.timestamp,
    this.duration,
  });

  bool get isSuccess => statusCode != null && statusCode! >= 200 && statusCode! < 300;
  bool get isError => error != null || (statusCode != null && statusCode! >= 400);

  String get displayUrl => url.length > 50 ? '...${url.substring(url.length - 47)}' : url;
  
  String get statusDisplay {
    if (error != null) return 'ERROR';
    if (statusCode != null) return statusCode.toString();
    return 'PENDING';
  }
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  static ApiService get instance => _instance;
  ApiService._internal();

  static const String _tokenKey = 'api_token';
  String? _apiToken;
  
  // Debug logging
  final List<ApiCallLog> _apiLogs = [];
  List<ApiCallLog> get apiLogs => List.unmodifiable(_apiLogs);
  
  void clearLogs() {
    _apiLogs.clear();
  }

  /// Basis-URL für alle API-Aufrufe
  String get baseUrl => '${AppConfig.baseUrl}${AppConfig.apiPath}';

  /// Standard-Headers für alle Requests
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_apiToken != null) 'Authorization': 'Bearer $_apiToken',
  };

  /// Initialisiert den API Service und lädt den gespeicherten Token
  Future<void> initialize() async {
    await _loadToken();
  }

  /// Lädt den gespeicherten API Token
  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _apiToken = prefs.getString(_tokenKey);
  }

  /// Speichert den API Token
  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _apiToken = token;
  }

  /// Löscht den gespeicherten Token
  Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _apiToken = null;
  }

  /// Setzt den API Token
  void setToken(String token) {
    _apiToken = token;
    _saveToken(token);
  }

  /// Prüft ob ein Token vorhanden ist
  bool get hasToken => _apiToken != null && _apiToken!.isNotEmpty;

  /// Generische HTTP Request Methode
  Future<Map<String, dynamic>> _request(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
  }) async {
    final startTime = DateTime.now();
    String? requestBodyString;
    
    try {
      // URL mit Query-Parametern erstellen
      var uri = Uri.parse('$baseUrl$endpoint');
      if (queryParams != null && queryParams.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParams);
      }

      // Request Body für Logging
      if (body != null) {
        requestBodyString = jsonEncode(body);
      }

      // Log Request Start
      debugPrint('API REQUEST: $method ${uri.toString()}');
      if (requestBodyString != null) {
        debugPrint('REQUEST BODY: $requestBodyString');
      }

      // Request erstellen
      late http.Response response;
      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: _headers);
          break;
        case 'POST':
          response = await http.post(
            uri,
            headers: _headers,
            body: requestBodyString,
          );
          break;
        case 'PUT':
          response = await http.put(
            uri,
            headers: _headers,
            body: requestBodyString,
          );
          break;
        case 'PATCH':
          response = await http.patch(
            uri,
            headers: _headers,
            body: requestBodyString,
          );
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: _headers);
          break;
        default:
          throw Exception('Unsupported HTTP method: $method');
      }

      final duration = DateTime.now().difference(startTime);
      
      // Log successful response
      debugPrint('API RESPONSE: ${response.statusCode} (${duration.inMilliseconds}ms)');
      debugPrint('RESPONSE BODY: ${response.body}');

      // Add to logs
      _addLog(ApiCallLog(
        method: method,
        url: uri.toString(),
        headers: _headers,
        requestBody: requestBodyString,
        statusCode: response.statusCode,
        responseBody: response.body,
        timestamp: startTime,
        duration: duration,
      ));

      return _handleResponse(response);
    } catch (e) {
      final duration = DateTime.now().difference(startTime);
      
      // Log error
      debugPrint('API ERROR: $e (${duration.inMilliseconds}ms)');

      // Add error to logs
      _addLog(ApiCallLog(
        method: method,
        url: '$baseUrl$endpoint',
        headers: _headers,
        requestBody: requestBodyString,
        error: e.toString(),
        timestamp: startTime,
        duration: duration,
      ));

      throw ApiException('Network error: $e');
    }
  }

  /// Fügt einen Log-Eintrag hinzu (max 50 Einträge)
  void _addLog(ApiCallLog log) {
    _apiLogs.add(log);
    if (_apiLogs.length > 50) {
      _apiLogs.removeAt(0);
    }
  }

  /// Behandelt HTTP Responses
  Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      
      if (statusCode >= 200 && statusCode < 300) {
        return data;
      } else {
        final message = data['message'] ?? 'Unknown error';
        throw ApiException('API Error ($statusCode): $message', statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to parse response: $e', statusCode);
    }
  }

  // AUTHENTICATION METHODS

  /// Ruft das Benutzerprofil ab
  Future<Map<String, dynamic>> getProfile() async {
    final response = await _request('GET', '/profile');
    return response['data'] ?? response;
  }

  /// Logout
  Future<void> logout() async {
    await _request('POST', '/logout');
    await _clearToken();
  }

  // TASKS METHODS

  /// Ruft alle Aufgaben ab
  Future<List<Task>> getTasks({int page = 1, int perPage = 15}) async {
    final response = await _request('GET', '/tasks', queryParams: {
      'page': page.toString(),
      'per_page': perPage.toString(),
    });
    
    final data = response['data'] as List<dynamic>;
    return data.map((json) => Task.fromJson(json as Map<String, dynamic>)).toList();
  }

  /// Ruft eine einzelne Aufgabe ab
  Future<Task> getTask(int taskId) async {
    final response = await _request('GET', '/tasks/$taskId');
    return Task.fromJson(response['data'] ?? response);
  }

  /// Erstellt eine neue Aufgabe
  Future<Task> createTask(Task task) async {
    final response = await _request('POST', '/tasks', body: task.toJson());
    return Task.fromJson(response['data'] ?? response);
  }

  /// Aktualisiert eine Aufgabe
  Future<Task> updateTask(int taskId, Task task) async {
    final response = await _request('PUT', '/tasks/$taskId', body: task.toJson());
    return Task.fromJson(response['data'] ?? response);
  }

  /// Löscht eine Aufgabe
  Future<void> deleteTask(int taskId) async {
    await _request('DELETE', '/tasks/$taskId');
  }

  /// Ändert den Status einer Aufgabe
  Future<Task> updateTaskStatus(int taskId, String status) async {
    final response = await _request('PATCH', '/tasks/$taskId/status', body: {
      'status': status,
    });
    return Task.fromJson(response['data'] ?? response);
  }

  /// Weist eine Aufgabe zu
  Future<Task> assignTask(int taskId, int userId) async {
    final response = await _request('PATCH', '/tasks/$taskId/assign', body: {
      'assigned_to': userId,
    });
    return Task.fromJson(response['data'] ?? response);
  }

  // SOLAR PLANTS METHODS

  /// Ruft alle Solaranlagen ab
  Future<List<SolarPlant>> getSolarPlants() async {
    final response = await _request('GET', '/solar-plants');
    
    final data = response['data'] as List<dynamic>;
    return data.map((json) => SolarPlant.fromJson(json as Map<String, dynamic>)).toList();
  }

  /// Ruft eine einzelne Solaranlage ab
  Future<SolarPlant> getSolarPlant(int plantId) async {
    final response = await _request('GET', '/solar-plants/$plantId');
    return SolarPlant.fromJson(response['data'] ?? response);
  }

  /// Erstellt eine neue Solaranlage
  Future<SolarPlant> createSolarPlant(SolarPlant plant) async {
    final response = await _request('POST', '/solar-plants', body: plant.toJson());
    return SolarPlant.fromJson(response['data'] ?? response);
  }

  /// Aktualisiert eine Solaranlage
  Future<SolarPlant> updateSolarPlant(int plantId, SolarPlant plant) async {
    final response = await _request('PUT', '/solar-plants/$plantId', body: plant.toJson());
    return SolarPlant.fromJson(response['data'] ?? response);
  }

  /// Löscht eine Solaranlage
  Future<void> deleteSolarPlant(int plantId) async {
    await _request('DELETE', '/solar-plants/$plantId');
  }

  /// Ruft Solaranlagen-Komponenten ab
  Future<List<Map<String, dynamic>>> getSolarPlantComponents(int plantId) async {
    final response = await _request('GET', '/solar-plants/$plantId/components');
    return List<Map<String, dynamic>>.from(response['data'] ?? []);
  }

  /// Ruft Solaranlagen-Statistiken ab
  Future<Map<String, dynamic>> getSolarPlantStatistics(int plantId) async {
    final response = await _request('GET', '/solar-plants/$plantId/statistics');
    return response['data'] ?? response;
  }

  // CUSTOMERS METHODS

  /// Ruft alle Kunden ab
  Future<List<Map<String, dynamic>>> getCustomers() async {
    final response = await _request('GET', '/customers');
    return List<Map<String, dynamic>>.from(response['data'] ?? []);
  }

  /// Ruft einen einzelnen Kunden ab
  Future<Map<String, dynamic>> getCustomer(int customerId) async {
    final response = await _request('GET', '/customers/$customerId');
    return response['data'] ?? response;
  }

  /// Erstellt einen neuen Kunden
  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> customerData) async {
    final response = await _request('POST', '/customers', body: customerData);
    return response['data'] ?? response;
  }

  // PROJECTS METHODS

  /// Ruft alle Projekte ab
  Future<List<Map<String, dynamic>>> getProjects() async {
    final response = await _request('GET', '/projects');
    return List<Map<String, dynamic>>.from(response['data'] ?? []);
  }

  /// Ruft ein einzelnes Projekt ab
  Future<Map<String, dynamic>> getProject(int projectId) async {
    final response = await _request('GET', '/projects/$projectId');
    return response['data'] ?? response;
  }

  /// Erstellt ein neues Projekt
  Future<Map<String, dynamic>> createProject(Map<String, dynamic> projectData) async {
    final response = await _request('POST', '/projects', body: projectData);
    return response['data'] ?? response;
  }

  // OPTIONS METHODS

  /// Ruft Benutzer für Dropdowns ab
  Future<List<Map<String, dynamic>>> getUsers() async {
    final response = await _request('GET', '/users');
    return List<Map<String, dynamic>>.from(response['data'] ?? []);
  }

  /// Ruft Aufgaben-Optionen ab
  Future<Map<String, dynamic>> getTaskOptions() async {
    final response = await _request('GET', '/options/tasks');
    return response['data'] ?? response;
  }

  /// Ruft Projekt-Optionen ab
  Future<Map<String, dynamic>> getProjectOptions() async {
    final response = await _request('GET', '/options/projects');
    return response['data'] ?? response;
  }

  /// Ruft Kunden-Optionen ab
  Future<Map<String, dynamic>> getCustomerOptions() async {
    final response = await _request('GET', '/options/customers');
    return response['data'] ?? response;
  }

  // COSTS METHODS

  /// Ruft Kosten-Übersicht ab
  Future<Map<String, dynamic>> getCostsOverview() async {
    final response = await _request('GET', '/costs/overview');
    return response['data'] ?? response;
  }

  /// Ruft Projekt-Kosten ab
  Future<List<Map<String, dynamic>>> getProjectCosts(int projectId) async {
    final response = await _request('GET', '/projects/$projectId/costs');
    return List<Map<String, dynamic>>.from(response['data'] ?? []);
  }

  /// Fügt Projekt-Kosten hinzu
  Future<Map<String, dynamic>> addProjectCost(int projectId, Map<String, dynamic> costData) async {
    final response = await _request('POST', '/projects/$projectId/costs', body: costData);
    return response['data'] ?? response;
  }
}

/// Custom Exception für API-Fehler
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => 'ApiException: $message${statusCode != null ? ' (Status: $statusCode)' : ''}';
}
