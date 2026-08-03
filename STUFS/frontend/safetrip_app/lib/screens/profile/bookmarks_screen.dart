// lib/screens/profile/bookmarks_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/property_card.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarks = ref.watch(bookmarkProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Saved Places'),
      ),
      body: bookmarks.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bookmark_border_rounded,
                      size: 64, color: AppColors.textHint),
                  const SizedBox(height: 12),
                  const Text('No saved places yet',
                      style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go('/explore'),
                    child: const Text('Start Exploring'),
                  ),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.72,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: bookmarks.length,
              itemBuilder: (_, i) {
                final p = bookmarks[i];
                return PropertyCard(data: {
                  'id': p.id, 'name': p.name,
                  'property_type': p.propertyType,
                  'city': p.city, 'country': p.country,
                  'main_photo_url': p.mainPhotoUrl,
                  'price_level': p.priceLevel,
                  'avg_rating': p.avgRating,
                  'google_rating': p.googleRating,
                  'review_count': p.reviewCount,
                  'is_bookmarked': true,
                  'latitude': p.latitude, 'longitude': p.longitude,
                });
              },
            ),
    );
  }
}
