import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:convert';

import '../../core/services/api_service.dart';
import '../theme/app_theme.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('API Debug Logs'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                ApiService.instance.clearLogs();
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Logs gelöscht'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
            icon: const Icon(Icons.clear_all),
            tooltip: 'Logs löschen',
          ),
          IconButton(
            onPressed: () {
              setState(() {});
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Aktualisieren',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final logs = ApiService.instance.apiLogs;
    
    if (logs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bug_report_outlined,
              size: 64,
              color: AppTheme.textSecondary,
            ),
            SizedBox(height: AppTheme.spacingM),
            Text(
              'Keine API-Calls bisher',
              style: AppTheme.titleMedium,
            ),
            SizedBox(height: AppTheme.spacingS),
            Text(
              'API-Calls werden hier angezeigt sobald sie ausgeführt werden',
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs.reversed.toList()[index]; // Neueste zuerst
        return _buildLogItem(log, index);
      },
    );
  }

  Widget _buildLogItem(ApiCallLog log, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        side: BorderSide(
          color: _getStatusColor(log).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: ExpansionTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _getStatusColor(log).withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusS),
          ),
          child: Icon(
            _getStatusIcon(log),
            color: _getStatusColor(log),
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingS,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: _getMethodColor(log.method).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
              ),
              child: Text(
                log.method,
                style: AppTheme.bodySmall.copyWith(
                  color: _getMethodColor(log.method),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingS),
            Expanded(
              child: Text(
                log.displayUrl,
                style: AppTheme.bodyMedium.copyWith(
                  fontFamily: 'monospace',
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingS,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: _getStatusColor(log).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
              ),
              child: Text(
                log.statusDisplay,
                style: AppTheme.bodySmall.copyWith(
                  color: _getStatusColor(log),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingS),
            Text(
              _formatTime(log.timestamp),
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            if (log.duration != null) ...[
              const SizedBox(width: AppTheme.spacingS),
              Text(
                '${log.duration!.inMilliseconds}ms',
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Full URL
                _buildDetailSection(
                  'URL',
                  log.url,
                  copyable: true,
                ),
                
                // Headers
                if (log.headers.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spacingM),
                  _buildDetailSection(
                    'Headers',
                    log.headers.entries
                        .map((e) => '${e.key}: ${e.value}')
                        .join('\n'),
                    copyable: true,
                  ),
                ],

                // Request Body
                if (log.requestBody != null) ...[
                  const SizedBox(height: AppTheme.spacingM),
                  _buildDetailSection(
                    'Request Body',
                    _formatJson(log.requestBody!),
                    copyable: true,
                  ),
                ],

                // Response Body
                if (log.responseBody != null) ...[
                  const SizedBox(height: AppTheme.spacingM),
                  _buildDetailSection(
                    'Response Body',
                    _formatJson(log.responseBody!),
                    copyable: true,
                  ),
                ],

                // Error
                if (log.error != null) ...[
                  const SizedBox(height: AppTheme.spacingM),
                  _buildDetailSection(
                    'Error',
                    log.error!,
                    copyable: true,
                    color: AppTheme.errorColor,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection(
    String title,
    String content, {
    bool copyable = false,
    Color? color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: AppTheme.titleSmall.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            if (copyable) ...[
              const Spacer(),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: content));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$title in Zwischenablage kopiert'),
                      backgroundColor: AppTheme.successColor,
                      duration: const Duration(seconds: 1),
                    ),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                tooltip: 'Kopieren',
                style: IconButton.styleFrom(
                  minimumSize: const Size(32, 32),
                  padding: const EdgeInsets.all(4),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusS),
            border: Border.all(
              color: AppTheme.textSecondary.withOpacity(0.3),
            ),
          ),
          child: SelectableText(
            content,
            style: AppTheme.bodySmall.copyWith(
              fontFamily: Platform.isIOS ? 'Courier' : 'monospace',
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(ApiCallLog log) {
    if (log.isError) return AppTheme.errorColor;
    if (log.isSuccess) return AppTheme.successColor;
    return AppTheme.warningColor;
  }

  IconData _getStatusIcon(ApiCallLog log) {
    if (log.isError) return Icons.error;
    if (log.isSuccess) return Icons.check_circle;
    return Icons.pending;
  }

  Color _getMethodColor(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return Colors.blue;
      case 'POST':
        return Colors.green;
      case 'PUT':
        return Colors.orange;
      case 'PATCH':
        return Colors.purple;
      case 'DELETE':
        return Colors.red;
      default:
        return AppTheme.textSecondary;
    }
  }

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:'
           '${timestamp.minute.toString().padLeft(2, '0')}:'
           '${timestamp.second.toString().padLeft(2, '0')}';
  }

  String _formatJson(String jsonString) {
    try {
      // Versuche JSON zu parsen und zu formatieren
      final decoded = jsonDecode(jsonString);
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(decoded);
    } catch (e) {
      // Falls kein JSON, gebe original String zurück
      return jsonString;
    }
  }
}
