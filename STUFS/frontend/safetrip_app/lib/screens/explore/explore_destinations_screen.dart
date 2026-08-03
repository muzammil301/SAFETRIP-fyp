// lib/screens/explore/explore_destinations_screen.dart
import 'package:flutter/material.dart';
import '../../widgets/horizontal_card.dart';
import '../../theme/app_theme.dart';

class ExploreDestinationsScreen extends StatelessWidget {
  const ExploreDestinationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore Destinations')),
      backgroundColor: AppColors.background,
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 8,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: HorizontalCard(title: 'Destination ${i+1}', subtitle: 'Safe Score: ${(7 + i%3).toStringAsFixed(1)}', imageUrl: 'https://picsum.photos/800/400?image=${300+i}'),
        ),
      ),
    );
  }
}
