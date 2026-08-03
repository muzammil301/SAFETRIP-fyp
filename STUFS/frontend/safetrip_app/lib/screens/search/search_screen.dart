// lib/screens/search/search_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl  = TextEditingController();
  final _focus = FocusNode();
  String _query = '';

  static const _recentSearches = [
    'Hotels in Dubai', 'Restaurants in Tokyo',
    'Best resorts Bali', 'Singapore attractions',
  ];

  static const _popularDestinations = [
    {'name': 'Dubai',     'icon': Icons.location_city_rounded,  'color': 0xFFFF6B35},
    {'name': 'Tokyo',     'icon': Icons.temple_buddhist_rounded, 'color': 0xFF7C4DFF},
    {'name': 'Bali',      'icon': Icons.beach_access_rounded,    'color': 0xFF00BCD4},
    {'name': 'Singapore', 'icon': Icons.business_rounded,        'color': 0xFF00AA6C},
    {'name': 'Paris',     'icon': Icons.castle_rounded,          'color': 0xFFE91E63},
    {'name': 'New York',  'icon': Icons.apartment_rounded,       'color': 0xFF607D8B},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchAsync = _query.length >= 2
        ? ref.watch(searchProvider(_query))
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search hotels, restaurants, cities…',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _ctrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: _query.isEmpty
          ? _EmptySearch(
              recentSearches: _recentSearches,
              popularDestinations: _popularDestinations,
              onTap: (q) {
                _ctrl.text = q;
                setState(() => _query = q);
              },
            )
          : searchAsync!.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary)),
              error: (_, __) => const Center(
                  child: Text('Search failed',
                      style: TextStyle(color: AppColors.textSecondary))),
              data: (results) => results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.search_off_rounded,
                              size: 56, color: AppColors.textHint),
                          const SizedBox(height: 12),
                          Text('No results for "$_query"',
                              style: const TextStyle(
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) =>
                          _SearchResultTile(property: results[i]),
                    ),
            ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  final List<String> recentSearches;
  final List<Map<String, dynamic>> popularDestinations;
  final ValueChanged<String> onTap;

  const _EmptySearch({
    required this.recentSearches,
    required this.popularDestinations,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recent searches
          const Text('Recent Searches',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          ...recentSearches.map((s) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history_rounded,
                    color: AppColors.textSecondary, size: 20),
                title: Text(s,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.textPrimary)),
                trailing: const Icon(Icons.north_west_rounded,
                    color: AppColors.textHint, size: 16),
                onTap: () => onTap(s),
              )),

          const SizedBox(height: 20),
          const Text('Popular Destinations',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.1,
            children: popularDestinations.map((d) {
              final color = Color(d['color'] as int);
              return GestureDetector(
                onTap: () => onTap(d['name'] as String),
                child: Container(
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withOpacity(0.25)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(d['icon'] as IconData, color: color, size: 28),
                      const SizedBox(height: 6),
                      Text(d['name'] as String,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: color)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final Property property;
  const _SearchResultTile({required this.property});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/property/${property.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                property.propertyType == 'hotel'
                    ? Icons.hotel_rounded
                    : property.propertyType == 'restaurant'
                        ? Icons.restaurant_rounded
                        : Icons.attractions_rounded,
                color: AppColors.primary,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(property.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(property.locationDisplay,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary)),
                  if (property.avgRating != null || property.googleRating != null)
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: AppColors.starColor, size: 14),
                        const SizedBox(width: 2),
                        Text(property.displayRating,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                      ],
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                property.propertyType,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
