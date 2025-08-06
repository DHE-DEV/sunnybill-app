import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import 'core/app_config.dart';
import 'core/database/database_helper.dart';
import 'core/services/device_service.dart';
import 'core/services/api_service.dart';
import 'core/providers/app_provider.dart';
import 'core/providers/tasks_provider.dart';
import 'core/providers/solar_plants_provider.dart';
import 'ui/screens/main_screen.dart';
import 'ui/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database
  await DatabaseHelper.instance.database;
  
  // Initialize device service
  await DeviceService.instance.initialize();
  
  // Initialize API service
  await ApiService.instance.initialize();
  
  runApp(const VoMaApp());
}

class VoMaApp extends StatelessWidget {
  const VoMaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProxyProvider<AppProvider, TasksProvider>(
          create: (_) => TasksProvider(),
          update: (_, appProvider, tasksProvider) {
            if (tasksProvider == null) {
              return TasksProvider();
            }
            // Triggere Sync wenn App Provider bereit ist
            if (appProvider.hasApiKey && appProvider.isOnline) {
              Future.microtask(() => tasksProvider.syncTasksIfNeeded());
            }
            return tasksProvider;
          },
        ),
        ChangeNotifierProvider(create: (_) => SolarPlantsProvider()),
      ],
      child: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          return Platform.isIOS
              ? CupertinoApp(
                  title: AppConfig.appName,
                  theme: AppTheme.cupertinoTheme,
                  home: const MainScreen(),
                  debugShowCheckedModeBanner: false,
                )
              : MaterialApp(
                  title: AppConfig.appName,
                  theme: AppTheme.materialTheme,
                  home: const MainScreen(),
                  debugShowCheckedModeBanner: false,
                );
        },
      ),
    );
  }
}
