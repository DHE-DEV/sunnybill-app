import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../../core/providers/app_provider.dart';
import '../../core/providers/tasks_provider.dart';
import '../../core/providers/solar_plants_provider.dart';
import '../theme/app_theme.dart';
import 'qr_scanner_screen.dart';
import 'debug_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Platform.isIOS ? _buildCupertinoScaffold() : _buildMaterialScaffold();
  }

  Widget _buildMaterialScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Einstellungen'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildCupertinoScaffold() {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Einstellungen'),
        backgroundColor: AppTheme.surfaceColor,
      ),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    return Consumer<AppProvider>(
      builder: (context, appProvider, child) {
        return ListView(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          children: [
            // API Konfiguration
            _buildSection(
              title: 'API Konfiguration',
              children: [
                _buildInfoTile(
                  icon: Icons.link,
                  title: 'API Server',
                  subtitle: 'https://prosoltec.voltmaster.cloud/api/app',
                ),
                _buildInfoTile(
                  icon: appProvider.hasApiKey ? Icons.key : Icons.key_off,
                  title: 'API Key',
                  subtitle: appProvider.hasApiKey 
                      ? 'Konfiguriert' 
                      : 'Nicht konfiguriert',
                  subtitleColor: appProvider.hasApiKey 
                      ? AppTheme.successColor 
                      : AppTheme.errorColor,
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showApiKeyDialog(),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: AppTheme.spacingL),

            // Geräteinformationen
            _buildSection(
              title: 'Geräteinformationen',
              children: [
                _buildInfoTile(
                  icon: Icons.smartphone,
                  title: 'Gerätecode',
                  subtitle: appProvider.deviceCode,
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () async {
                      await appProvider.refreshDeviceCode();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Gerätecode wurde erneuert'),
                            backgroundColor: AppTheme.successColor,
                          ),
                        );
                      }
                    },
                  ),
                ),
                _buildInfoTile(
                  icon: appProvider.isOnline ? Icons.cloud_done : Icons.cloud_off,
                  title: 'Verbindungsstatus',
                  subtitle: appProvider.isOnline ? 'Online' : 'Offline',
                  subtitleColor: appProvider.isOnline 
                      ? AppTheme.successColor 
                      : AppTheme.errorColor,
                ),
              ],
            ),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // App-Informationen
            _buildSection(
              title: 'App-Informationen',
              children: [
                _buildInfoTile(
                  icon: Icons.info,
                  title: 'Version',
                  subtitle: '1.0.0',
                ),
                _buildInfoTile(
                  icon: Icons.build,
                  title: 'Build',
                  subtitle: 'Debug',
                ),
              ],
            ),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // Datenmanagement
            _buildSection(
              title: 'Datenmanagement',
              children: [
                Consumer<TasksProvider>(
                  builder: (context, tasksProvider, child) {
                    final hasTasksToSync = tasksProvider.tasksNeedingSync.isNotEmpty;
                    final isLoading = tasksProvider.isLoading;
                    
                    return _buildActionTile(
                      icon: isLoading ? Icons.sync_outlined : Icons.sync,
                      title: 'Daten synchronisieren',
                      subtitle: hasTasksToSync 
                          ? 'Änderungen vorhanden - Sync erforderlich'
                          : 'Lokale Daten mit Server abgleichen',
                      titleColor: hasTasksToSync 
                          ? AppTheme.warningColor 
                          : null,
                      onTap: () => _performFullSync(),
                    );
                  },
                ),
                _buildActionTile(
                  icon: Icons.delete_forever,
                  title: 'Alle Daten löschen',
                  subtitle: 'Lokale Datenbank zurücksetzen',
                  titleColor: AppTheme.errorColor,
                  onTap: () => _showClearDataDialog(),
                ),
              ],
            ),
            
            const SizedBox(height: AppTheme.spacingL),
            
            // Support
            _buildSection(
              title: 'Support',
              children: [
                _buildActionTile(
                  icon: Icons.help,
                  title: 'Hilfe',
                  subtitle: 'Häufig gestellte Fragen',
                  onTap: () {
                    // Navigation zur Hilfe
                  },
                ),
                _buildActionTile(
                  icon: Icons.bug_report,
                  title: 'Fehler melden',
                  subtitle: 'Problem an Support senden',
                  onTap: () {
                    // Fehler-Report
                  },
                ),
                _buildActionTile(
                  icon: Icons.code,
                  title: 'API Debug Logs',
                  subtitle: 'API-Calls und Antworten anzeigen',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const DebugScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppTheme.spacingS),
          child: Text(
            title,
            style: AppTheme.titleMedium.copyWith(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spacingS),
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusL),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Color? subtitleColor,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryColor),
      title: Text(title, style: AppTheme.titleSmall),
      subtitle: Text(
        subtitle,
        style: AppTheme.bodyMedium.copyWith(
          color: subtitleColor ?? AppTheme.textSecondary,
        ),
      ),
      trailing: trailing,
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: titleColor ?? AppTheme.primaryColor),
      title: Text(
        title,
        style: AppTheme.titleSmall.copyWith(color: titleColor),
      ),
      subtitle: Text(subtitle, style: AppTheme.bodyMedium),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _showApiKeyDialog() {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final TextEditingController controller = TextEditingController();
    
    // Aktuellen API Key anzeigen (falls vorhanden)
    if (appProvider.hasApiKey) {
      controller.text = appProvider.apiKey!;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('API Key konfigurieren'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Geben Sie Ihren API Key für die VoltMaster Cloud ein:',
              style: AppTheme.bodyMedium,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      hintText: 'vm_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingS),
                IconButton(
                  onPressed: () async {
                    // QR-Code Scanner öffnen
                    final result = await Navigator.of(context).push<String>(
                      MaterialPageRoute(
                        builder: (context) => const QrScannerScreen(),
                      ),
                    );
                    
                    if (result != null && result.isNotEmpty) {
                      controller.text = result;
                    }
                  },
                  icon: const Icon(Icons.qr_code_scanner),
                  tooltip: 'QR-Code scannen',
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                    foregroundColor: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Oder scannen Sie den QR-Code mit dem Scanner-Button',
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingXS),
            Text(
              'Server: https://prosoltec.voltmaster.cloud/api/app',
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (appProvider.hasApiKey)
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await appProvider.clearApiKey();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('API Key wurde entfernt'),
                      backgroundColor: AppTheme.warningColor,
                    ),
                  );
                }
              },
              style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
              child: const Text('Entfernen'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () async {
              final apiKey = controller.text.trim();
              if (apiKey.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Bitte geben Sie einen API Key ein'),
                    backgroundColor: AppTheme.errorColor,
                  ),
                );
                return;
              }

              Navigator.of(context).pop();
              
              // API Key validieren und speichern
              final isValid = await appProvider.validateApiKey(apiKey);
              
              if (mounted) {
                if (isValid) {
                  await appProvider.setApiKey(apiKey);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('API Key wurde erfolgreich gespeichert'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ungültiger API Key oder Verbindungsfehler'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
  }

  Future<void> _performFullSync() async {
    final appProvider = Provider.of<AppProvider>(context, listen: false);
    final tasksProvider = Provider.of<TasksProvider>(context, listen: false);
    
    if (!appProvider.hasApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte konfigurieren Sie zuerst einen API Key'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (!appProvider.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keine Internetverbindung verfügbar'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // Zeige Fortschritts-Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Synchronisation läuft...'),
          ],
        ),
      ),
    );

    try {
      // Synchronisation starten
      final success = await tasksProvider.syncTasksManually();
      
      Navigator.of(context).pop(); // Dialog schließen
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Synchronisation erfolgreich abgeschlossen'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tasksProvider.error ?? 'Synchronisation fehlgeschlagen'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop(); // Dialog schließen
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synchronisation fehlgeschlagen: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alle Daten löschen'),
        content: const Text(
          'Möchten Sie wirklich alle lokalen Daten löschen? '
          'Diese Aktion kann nicht rückgängig gemacht werden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Abbrechen'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              
              final appProvider = Provider.of<AppProvider>(context, listen: false);
              await appProvider.clearAllData();
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Alle Daten wurden gelöscht'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
  }
}
