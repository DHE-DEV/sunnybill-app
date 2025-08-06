import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class QuickActions extends StatelessWidget {
  const QuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Schnellaktionen',
          style: AppTheme.titleLarge,
        ),
        const SizedBox(height: AppTheme.spacingM),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.add_task,
                label: 'Neue Aufgabe',
                color: AppTheme.primaryColor,
                onTap: () {
                  // Navigation zur Aufgaben-Erstellung
                },
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.solar_power,
                label: 'Neue Anlage',
                color: AppTheme.accentColor,
                onTap: () {
                  // Navigation zur Solaranlagen-Erstellung
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingM),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.sync,
                label: 'Synchronisieren',
                color: AppTheme.successColor,
                onTap: () {
                  // Synchronisation starten
                },
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.analytics,
                label: 'Berichte',
                color: AppTheme.warningColor,
                onTap: () {
                  // Navigation zu Berichten
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(height: AppTheme.spacingS),
              Text(
                label,
                style: AppTheme.bodySmall.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}