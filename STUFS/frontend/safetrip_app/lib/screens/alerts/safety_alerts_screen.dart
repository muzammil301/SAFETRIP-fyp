// lib/screens/alerts/safety_alerts_screen.dart
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class SafetyAlertsScreen extends StatelessWidget {
  const SafetyAlertsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Safety Alerts')),
      backgroundColor: AppColors.background,
      body: const Center(child: Text('No alerts', style: TextStyle(color: AppColors.textSecondary))),
    );
  }
}
