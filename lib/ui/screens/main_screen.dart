import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../../core/providers/app_provider.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'tasks_screen.dart';
import 'solar_plants_screen.dart';
import 'settings_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const TasksScreen(),
    const SolarPlantsScreen(),
    const SettingsScreen(),
  ];

  final List<BottomNavigationBarItem> _materialItems = [
    const BottomNavigationBarItem(
      icon: Icon(Icons.home),
      label: 'Home',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.task_alt),
      label: 'Aufgaben',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.solar_power),
      label: 'Solaranlagen',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.settings),
      label: 'Einstellungen',
    ),
  ];

  final List<BottomNavigationBarItem> _cupertinoItems = [
    const BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.home),
      label: 'Home',
    ),
    const BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.checkmark_alt),
      label: 'Aufgaben',
    ),
    const BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.sun_max),
      label: 'Solaranlagen',
    ),
    const BottomNavigationBarItem(
      icon: Icon(CupertinoIcons.settings),
      label: 'Einstellungen',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        if (Platform.isIOS) {
          return _buildCupertinoTabScaffold();
        } else {
          return _buildMaterialScaffold();
        }
      },
    );
  }

  Widget _buildMaterialScaffold() {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        items: _materialItems,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: AppTheme.textSecondary,
        backgroundColor: AppTheme.surfaceColor,
        elevation: 8,
      ),
    );
  }

  Widget _buildCupertinoTabScaffold() {
    return CupertinoTabScaffold(
      tabBar: CupertinoTabBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        items: _cupertinoItems,
        activeColor: AppTheme.primaryColor,
        inactiveColor: AppTheme.textSecondary,
        backgroundColor: AppTheme.surfaceColor,
      ),
      tabBuilder: (context, index) {
        return CupertinoTabView(
          builder: (context) => _screens[index],
        );
      },
    );
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }
}