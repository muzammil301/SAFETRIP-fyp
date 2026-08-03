// lib/screens/trips/my_trips_screen.dart
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class MyTripsScreen extends StatelessWidget {
  const MyTripsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Trips')),
      backgroundColor: AppColors.background,
      body: const Center(child: Text('No trips yet', style: TextStyle(color: AppColors.textSecondary))),
    );
  }
}
