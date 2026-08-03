// lib/screens/restaurants/restaurant_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/app_theme.dart';
import '../../models/restaurant.dart';

class RestaurantDetailScreen extends StatelessWidget {
  final Restaurant restaurant;
  const RestaurantDetailScreen({super.key, required this.restaurant});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openDirections() async {
    final address = restaurant.latitude != null && restaurant.longitude != null
        ? '${restaurant.latitude},${restaurant.longitude}'
        : restaurant.address ?? restaurant.name;
    final url = 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}';
    await _launchUrl(url);
  }

  Future<void> _callRestaurant() async {
    if (restaurant.phone == null || restaurant.phone!.isEmpty) return;
    final url = 'tel:${restaurant.phone}';
    await _launchUrl(url);
  }

  Future<void> _openWebsite() async {
    if (restaurant.website == null || restaurant.website!.isEmpty) return;
    await _launchUrl(restaurant.website!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(restaurant.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: restaurant.displayImage != null
                ? Image.network(
                    restaurant.displayImage!,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 220,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.restaurant_menu_outlined, size: 60, color: Colors.white70),
                    ),
                  )
                : Container(
                    height: 220,
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.restaurant_menu_outlined, size: 60, color: Colors.white70),
                  ),
          ),
          const SizedBox(height: 18),
          if (restaurant.photos != null && restaurant.photos!.length > 1) ...[
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: restaurant.photos!.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final photoUrl = restaurant.photos![index];
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      photoUrl,
                      width: 140,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 140,
                        height: 100,
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.broken_image, color: Colors.white70),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  restaurant.name,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ),
              if (restaurant.priceLevel != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(restaurant.priceText, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            restaurant.categoryText,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 12),
          if (restaurant.address != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    restaurant.address!,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (restaurant.rating != null) ...[
                const Icon(Icons.star, color: AppColors.starColor, size: 18),
                const SizedBox(width: 6),
                Text(
                  restaurant.rating!.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 10),
              ],
              if (restaurant.totalReviews != null)
                Text(
                  '${restaurant.totalReviews} reviews',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: restaurant.openNow == true ? Colors.green.shade100 : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  restaurant.openStatusLabel,
                  style: TextStyle(
                    color: restaurant.openNow == true ? Colors.green.shade900 : Colors.red.shade900,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _openDirections,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Directions'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _callRestaurant,
                  icon: const Icon(Icons.phone_outlined),
                  label: const Text('Call'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openWebsite,
                  icon: const Icon(Icons.language_outlined),
                  label: const Text('Website'),
                ),
              ),
            ],
          ),
          if (restaurant.hours != null && restaurant.hours!.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text('Opening Hours', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: restaurant.hours!.map((hour) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(hour, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 24),
          if (restaurant.website != null || restaurant.phone != null || restaurant.latitude != null) ...[
            const Text('Quick Info', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (restaurant.phone != null)
                    _DetailRow(label: 'Phone', value: restaurant.phone!),
                  if (restaurant.website != null)
                    _DetailRow(label: 'Website', value: restaurant.website!),
                  if (restaurant.latitude != null && restaurant.longitude != null)
                    _DetailRow(label: 'Coordinates', value: '${restaurant.latitude}, ${restaurant.longitude}'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
