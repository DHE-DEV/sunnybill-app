import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../../core/providers/solar_plants_provider.dart';
import '../../core/providers/app_provider.dart';
import '../theme/app_theme.dart';

class SolarPlantsScreen extends StatefulWidget {
  const SolarPlantsScreen({super.key});

  @override
  State<SolarPlantsScreen> createState() => _SolarPlantsScreenState();
}

class _SolarPlantsScreenState extends State<SolarPlantsScreen> {
  @override
  void initState() {
    super.initState();
    _refreshPlants();
  }

  Future<void> _refreshPlants() async {
    final provider = Provider.of<SolarPlantsProvider>(context, listen: false);
    await provider.loadSolarPlants();
  }

  @override
  Widget build(BuildContext context) {
    return Platform.isIOS ? _buildCupertinoScaffold() : _buildMaterialScaffold();
  }

  Widget _buildMaterialScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Solaranlagen'),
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
                onPressed: () {},
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshPlants,
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Neue Solaranlage erstellen
        },
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCupertinoScaffold() {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Solaranlagen'),
        backgroundColor: AppTheme.surfaceColor,
      ),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    return Consumer<SolarPlantsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
                const SizedBox(height: AppTheme.spacingM),
                Text('Fehler beim Laden', style: AppTheme.titleMedium),
                const SizedBox(height: AppTheme.spacingS),
                Text(provider.error!, style: AppTheme.bodyMedium),
                const SizedBox(height: AppTheme.spacingL),
                ElevatedButton(
                  onPressed: _refreshPlants,
                  child: const Text('Erneut versuchen'),
                ),
              ],
            ),
          );
        }

        if (provider.solarPlants.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.solar_power, size: 64, color: AppTheme.textHint),
                const SizedBox(height: AppTheme.spacingL),
                Text('Keine Solaranlagen', style: AppTheme.titleLarge),
                const SizedBox(height: AppTheme.spacingS),
                Text('Erstellen Sie Ihre erste Solaranlage', style: AppTheme.bodyMedium),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _refreshPlants,
          child: ListView.builder(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            itemCount: provider.solarPlants.length,
            itemBuilder: (context, index) {
              final plant = provider.solarPlants[index];
              return Card(
                margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryColor,
                    child: const Icon(Icons.solar_power, color: Colors.white),
                  ),
                  title: Text(plant.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (plant.location != null) Text(plant.location!),
                      Text('${plant.totalCapacityKw?.toStringAsFixed(1) ?? '0'} kW'),
                    ],
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.getStatusColor(plant.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      plant.status,
                      style: TextStyle(
                        color: AppTheme.getStatusColor(plant.status),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}