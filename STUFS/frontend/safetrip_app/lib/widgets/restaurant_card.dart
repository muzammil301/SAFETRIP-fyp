// lib/widgets/restaurant_card.dart
import 'package:flutter/material.dart';

import '../models/restaurant.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'status_pill.dart';

class RestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback? onMap;
  final VoidCallback? onDetails;

  const RestaurantCard({super.key, required this.restaurant, this.onMap, this.onDetails});

  String get _statusLabel {
    if (restaurant.openNow == true) return 'Open now';
    if (restaurant.openNow == false) return 'Closed';
    return 'Hours unknown';
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = restaurant.displayImage != null && restaurant.displayImage!.isNotEmpty;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      onTap: onMap ?? onDetails,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 90,
                height: 90,
                child: Image.network(
                  restaurant.displayImage!,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  },
                  errorBuilder: (_, __, ___) => Container(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: Icon(Icons.restaurant_menu_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        restaurant.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.heading.copyWith(fontSize: 16),
                      ),
                    ),
                    StatusPill(
                      label: _statusLabel,
                      color: restaurant.openNow == true ? AppColors.safe : AppColors.danger,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  restaurant.categoryText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (restaurant.rating != null)
                      _infoChip(
                        context,
                        icon: Icons.star_rounded,
                        color: Colors.amber,
                        label: restaurant.rating!.toStringAsFixed(1),
                        subtitle: 'Rating',
                      ),
                    if (restaurant.distance != null)
                      _infoChip(
                        context,
                        icon: Icons.location_on_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        label: '${(restaurant.distance! / 1000).toStringAsFixed(1)} km',
                        subtitle: 'Distance',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  restaurant.address ?? 'Address unavailable',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onMap,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('View on map'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChip(BuildContext context, {required IconData icon, required Color color, required String label, required String subtitle}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
