import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../../core/providers/app_provider.dart';
import '../../core/providers/tasks_provider.dart';
import '../../core/providers/solar_plants_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/status_card.dart';
import '../widgets/quick_actions.dart';
import '../widgets/recent_tasks.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
    final solarPlantsProvider = Provider.of<SolarPlantsProvider>(context, listen: false);
    
    await Future.wait([
      tasksProvider.loadTasks(),
      solarPlantsProvider.loadSolarPlants(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Platform.isIOS ? _buildCupertinoScaffold() : _buildMaterialScaffold();
  }

  Widget _buildMaterialScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VoMa Dashboard'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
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
            onPressed: _refreshData,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildCupertinoScaffold() {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('VoMa Dashboard'),
        backgroundColor: AppTheme.surfaceColor,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer<AppProvider>(
              builder: (context, appProvider, child) {
                return CupertinoButton(
                  padding: EdgeInsets.zero,
                  child: Icon(
                    appProvider.isOnline ? CupertinoIcons.cloud : CupertinoIcons.cloud,
                    color: appProvider.isOnline ? AppTheme.primaryColor : CupertinoColors.systemRed,
                  ),
                  onPressed: () {
                    // iOS-style alert
                  },
                );
              },
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              child: const Icon(CupertinoIcons.refresh),
              onPressed: _refreshData,
            ),
          ],
        ),
      ),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    return Consumer3<AppProvider, TasksProvider, SolarPlantsProvider>(
      builder: (context, appProvider, tasksProvider, solarPlantsProvider, child) {
        if (tasksProvider.isLoading || solarPlantsProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppTheme.spacingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Willkommens-Bereich
                _buildWelcomeSection(appProvider),
                const SizedBox(height: AppTheme.spacingL),
                
                // Status-Karten
                _buildStatusCards(tasksProvider, solarPlantsProvider),
                const SizedBox(height: AppTheme.spacingL),
                
                // Schnellaktionen
                const QuickActions(),
                const SizedBox(height: AppTheme.spacingL),
                
                // Aktuelle Aufgaben
                RecentTasks(tasks: tasksProvider.tasks.take(5).toList()),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeSection(AppProvider appProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.primaryColorDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Willkommen zurück!',
            style: AppTheme.headlineMedium.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Gerätecode: ${appProvider.deviceCode}',
            style: AppTheme.bodyMedium.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Row(
            children: [
              Icon(
                appProvider.isOnline ? Icons.cloud_done : Icons.cloud_off,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                appProvider.isOnline ? 'Online' : 'Offline',
                style: AppTheme.bodySmall.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCards(TasksProvider tasksProvider, SolarPlantsProvider solarPlantsProvider) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatusCard(
                title: 'Offene Aufgaben',
                value: tasksProvider.openTasks.length.toString(),
                icon: Icons.task_alt,
                color: AppTheme.statusOpen,
                onTap: () {
                  // Navigation zu Aufgaben-Tab
                },
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: StatusCard(
                title: 'In Bearbeitung',
                value: tasksProvider.inProgressTasks.length.toString(),
                icon: Icons.work,
                color: AppTheme.statusInProgress,
                onTap: () {
                  // Navigation zu Aufgaben-Tab
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingM),
        Row(
          children: [
            Expanded(
              child: StatusCard(
                title: 'Solaranlagen',
                value: solarPlantsProvider.solarPlants.length.toString(),
                icon: Icons.solar_power,
                color: AppTheme.primaryColor,
                onTap: () {
                  // Navigation zu Solaranlagen-Tab
                },
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: StatusCard(
                title: 'Gesamtleistung',
                value: '${solarPlantsProvider.totalActiveCapacity.toStringAsFixed(1)} kW',
                icon: Icons.electric_bolt,
                color: AppTheme.successColor,
                onTap: () {
                  // Navigation zu Solaranlagen-Tab
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}