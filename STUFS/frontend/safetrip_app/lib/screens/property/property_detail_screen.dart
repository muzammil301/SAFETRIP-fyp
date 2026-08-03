// lib/screens/property/property_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/review_card.dart';

class PropertyDetailScreen extends ConsumerWidget {
  final int propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propAsync = ref.watch(propertyDetailProvider(propertyId));
    final isBookmarked = ref.watch(bookmarkProvider).any((p) => p.id == propertyId);

    return propAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (_, __) => Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Property not found')),
      ),
      data: (prop) => Scaffold(
        backgroundColor: AppColors.background,
        body: CustomScrollView(
          slivers: [
            // ── Photo header ─────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              backgroundColor: AppColors.surface,
              leading: CircleAvatar(
                backgroundColor: Colors.white.withOpacity(0.9),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                  onPressed: () => context.pop(),
                ),
              ),
              actions: [
                CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.9),
                  child: IconButton(
                    icon: Icon(
                      isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: isBookmarked ? AppColors.primary : AppColors.textPrimary,
                    ),
                    onPressed: () => ref.read(bookmarkProvider.notifier).toggle(prop),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.9),
                  child: IconButton(
                    icon: const Icon(Icons.share_outlined, color: AppColors.textPrimary),
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 8),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: prop.mainPhotoUrl != null
                    ? CachedNetworkImage(
                        imageUrl: prop.mainPhotoUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          color: AppColors.primarySurface,
                          child: const Icon(Icons.image_rounded,
                              size: 60, color: AppColors.primary),
                        ),
                      )
                    : Container(
                        color: AppColors.primarySurface,
                        child: const Icon(Icons.hotel_rounded,
                            size: 60, color: AppColors.primary),
                      ),
              ),
            ),

            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Main info ────────────────────────────────────────
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(prop.name,
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary)),
                            ),
                            if (prop.priceLevel != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySurface,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  prop.priceDisplay,
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.location_on_rounded,
                                color: AppColors.textSecondary, size: 16),
                            const SizedBox(width: 4),
                            Text(prop.locationDisplay,
                                style: const TextStyle(
                                    color: AppColors.textSecondary, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Rating row
                        Row(
                          children: [
                            RatingBarIndicator(
                              rating: prop.avgRating ?? prop.googleRating ?? 0,
                              itemBuilder: (_, __) =>
                                  const Icon(Icons.star_rounded, color: AppColors.starColor),
                              itemCount: 5,
                              itemSize: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              prop.displayRating,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: AppColors.textPrimary),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(${prop.reviewCount} reviews)',
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ── Description ─────────────────────────────────────
                  if (prop.description != null)
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('About',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(prop.description!,
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                  height: 1.6)),
                        ],
                      ),
                    ),

                  const SizedBox(height: 8),

                  // ── Amenities ────────────────────────────────────────
                  if (prop.amenities.isNotEmpty)
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Amenities',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: prop.amenities.map((a) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Text(a,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textPrimary)),
                            )).toList(),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 8),

                  // ── Reviews section ──────────────────────────────────
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Reviews',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                            ElevatedButton.icon(
                              onPressed: () =>
                                  context.push('/review/write/$propertyId'),
                              icon: const Icon(Icons.edit_rounded, size: 16),
                              label: const Text('Write Review'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ReviewsList(propertyId: propertyId),
                      ],
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),

        // ── Bottom action bar ──────────────────────────────────────
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12)],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.phone_rounded, size: 18),
                  label: const Text('Contact'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  label: const Text('Book Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewsList extends ConsumerWidget {
  final int propertyId;
  const _ReviewsList({required this.propertyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(FutureProvider((r) =>
        r.watch(apiServiceProvider).getReviews(propertyId)));

    return reviewsAsync.when(
      loading: () => const CircularProgressIndicator(color: AppColors.primary),
      error: (_, __) => const Text('Failed to load reviews',
          style: TextStyle(color: AppColors.textSecondary)),
      data: (data) {
        final items = (data['items'] as List).cast<Map<String, dynamic>>();
        if (items.isEmpty) {
          return const Text(
            'No reviews yet. Be the first!',
            style: TextStyle(color: AppColors.textSecondary));
        }
        return Column(
          children: items.take(5)
              .map((r) => ReviewCard(review: Review.fromJson(r)))
              .toList(),
        );
      },
    );
  }
}
