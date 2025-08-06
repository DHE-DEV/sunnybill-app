class AppConfig {
  static const String appName = 'VoMa';
  static const String appVersion = '1.0.0';
  
  // API Configuration
  static const String baseUrl = 'https://prosoltec.voltmaster.cloud';
  static const String apiVersion = 'v1';
  static const String apiPath = '/api/app';
  
  // Database Configuration
  static const String databaseName = 'voma.db';
  static const int databaseVersion = 1;
  
  // Device Configuration
  static const int deviceCodeLength = 4;
  static const String deviceCodeSeparator = '-';
  
  // Sync Configuration
  static const Duration syncInterval = Duration(minutes: 15);
  static const Duration offlineTimeout = Duration(seconds: 30);
  
  // UI Configuration
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const double borderRadius = 12.0;
  static const double spacing = 16.0;
}