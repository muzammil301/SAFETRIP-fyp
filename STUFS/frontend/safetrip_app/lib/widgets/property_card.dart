// lib/widgets/property_card.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../providers/providers.dart';
import '../models/models.dart';

class PropertyCard extends ConsumerWidget {
  final Map<String, dynamic> data;
  const PropertyCard({super.key, required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = data['id'] as int;
    final name = data['name'] as String;
    final type = data['property_type'] as String? ?? '';
    final city = data['city'] as String?;
    final country = data['country'] as String?;
    final photoUrl = data['main_photo_url'] as String?;
    final priceLevel = data['price_level'] as int?;
    final avgRating = (data['avg_rating'] as num?)?.toDouble();
    final googleRating = (data['google_rating'] as num?)?.toDouble();
    final reviewCount = data['review_count'] as int? ?? 0;
    final isBookmarked = ref.watch(bookmarkProvider).any((p) => p.id == id);

    final rating = avgRating ?? googleRating;
    final location = [city, country].where((s) => s != null).join(', ');
    final priceStr = priceLevel != null ? '\$' * priceLevel : '';

    return GestureDetector(
      onTap: () => context.push('/property/$id'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          border: Border.all(color: AppColors.divider, width: 1),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Photo ─────────────────────────────────────────────────
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                  child: SizedBox(
                    height: 130,
                    width: double.infinity,
                    child: photoUrl != null
                        ? CachedNetworkImage(
                            imageUrl: photoUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: AppColors.primarySurface),
                            errorWidget: (_, __, ___) =>
                                _PlaceholderPhoto(type: type),
                          )
                        : _PlaceholderPhoto(type: type),
                  ),
                ),

                // Bookmark button
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () {
                      final prop = Property(
                        id: id,
                        name: name,
                        propertyType: type,
                        city: city,
                        country: country,
                        mainPhotoUrl: photoUrl,
                        priceLevel: priceLevel,
                        avgRating: avgRating,
                        googleRating: googleRating,
                        reviewCount: reviewCount,
                        isBookmarked: isBookmarked,
                      );
                      ref.read(bookmarkProvider.notifier).toggle(prop);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        border: Border.all(color: AppColors.divider, width: 1),
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 4)
                        ],
                      ),
                      child: Icon(
                        isBookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 18,
                        color: isBookmarked
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),

                // Type badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      type,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),

            // ── Info ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                          height: 1.3)),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            size: 11, color: AppColors.textSecondary),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (rating != null)
                        Row(
                          children: [
                            RatingBarIndicator(
                              rating: rating,
                              itemSize: 12,
                              itemCount: 5,
                              itemBuilder: (_, __) => const Icon(
                                  Icons.star_rounded,
                                  color: AppColors.starColor),
                            ),
                            const SizedBox(width: 3),
                            Text(rating.toStringAsFixed(1),
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary)),
                          ],
                        )
                      else
                        const SizedBox(),
                      if (priceStr.isNotEmpty)
                        Text(priceStr,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderPhoto extends StatelessWidget {
  final String type;
  const _PlaceholderPhoto({required this.type});

  IconData get _icon {
    switch (type) {
      case 'hotel':
        return Icons.hotel_rounded;
      case 'restaurant':
        return Icons.restaurant_rounded;
      default:
        return Icons.attractions_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primarySurface,
      child: Center(
        child: Icon(_icon, size: 40, color: AppColors.primary.withOpacity(0.4)),
      ),
    );
  }
}
