// lib/screens/restaurants/restaurant_recommendation_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dropdown_search/dropdown_search.dart';

import '../../widgets/restaurant_card.dart';
import '../../models/restaurant.dart';
import '../../providers/city_provider.dart';
import '../../providers/restaurant_providers.dart';

class RestaurantRecommendationScreen extends ConsumerStatefulWidget {
  const RestaurantRecommendationScreen({super.key});

  @override
  ConsumerState<RestaurantRecommendationScreen> createState() => _RestaurantRecommendationScreenState();
}

class _RestaurantRecommendationScreenState extends ConsumerState<RestaurantRecommendationScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _countrySearchController = TextEditingController();
  final TextEditingController _citySearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _countrySearchController.dispose();
    _citySearchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final state = ref.read(restaurantNotifierProvider);
    if (!_scrollController.hasClients || state.loadingMore || state.loading || !state.hasMore) return;
    final threshold = _scrollController.position.maxScrollExtent - 120;
    if (_scrollController.position.pixels >= threshold) {
      final country = ref.read(selectedCountryProvider) ?? '';
      final city = ref.read(selectedCityProvider) ?? '';
      if (country.isEmpty || city.isEmpty) return;
      ref.read(restaurantNotifierProvider.notifier).loadMore(country: country, city: city, q: null);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openMap(Restaurant item) async {
    final query = item.latitude != null && item.longitude != null
        ? '${item.latitude},${item.longitude}'
        : item.address ?? item.name;
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    await _openUrl(uri.toString());
  }

  Future<void> _searchRestaurants() async {
    final country = ref.read(selectedCountryProvider) ?? '';
    final city = ref.read(selectedCityProvider) ?? '';
    if (country.isEmpty || city.isEmpty) return;
    ref.read(restaurantNotifierProvider.notifier).fetch(country: country, city: city, q: null);
  }

  @override
  Widget build(BuildContext context) {
    final mappingAsync = ref.watch(countriesCitiesProvider);
    final selectedCountry = ref.watch(selectedCountryProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final citiesAsync = ref.watch(citiesForCountryProvider(selectedCountry));
    final state = ref.watch(restaurantNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Verified Restaurants')),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            children: [
              mappingAsync.when(
                data: (map) {
                  final countries = map.keys.toList()..sort();
                  if (selectedCountry == null && countries.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      ref.read(selectedCountryProvider.notifier).state = countries.first;
                    });
                  }

                  final selectedCountryValue = selectedCountry ?? (countries.isNotEmpty ? countries.first : null);
                  final selectedCityValue = selectedCity != null &&
                          (citiesAsync.valueOrNull ?? []).contains(selectedCity)
                      ? selectedCity
                      : null;

                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: DropdownSearch<String>(
                              items: (String filter, dynamic loadProps) async {
                                final normalized = filter.trim().toLowerCase();
                                if (normalized.isEmpty) {
                                  return countries;
                                }
                                return countries.where((country) => country.toLowerCase().contains(normalized)).toList();
                              },
                              selectedItem: selectedCountryValue,
                              popupProps: PopupProps.menu(
                                showSearchBox: true,
                                searchFieldProps: TextFieldProps(controller: _countrySearchController, decoration: const InputDecoration(hintText: 'Search country')),
                                emptyBuilder: (_, __) => const Center(child: Padding(padding: EdgeInsets.all(16), child: Text('No countries found'))),
                              ),
                              decoratorProps: DropDownDecoratorProps(
                                decoration: InputDecoration(
                                  labelText: 'Country',
                                  border: const OutlineInputBorder(),
                                  prefixIcon: const Icon(Icons.public_rounded),
                                ),
                              ),
                              onSelected: (value) {
                                ref.read(selectedCountryProvider.notifier).state = value;
                                ref.read(selectedCityProvider.notifier).state = null;
                              },
                              validator: (value) => value == null || value.isEmpty ? 'Select a country' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: DropdownSearch<String>(
                              items: (String filter, dynamic loadProps) async {
                                final cities = await ref.read(citiesForCountryProvider(selectedCountryValue).future);
                                final normalized = filter.trim().toLowerCase();
                                if (normalized.isEmpty) {
                                  return cities;
                                }
                                return cities.where((city) => city.toLowerCase().contains(normalized)).toList();
                              },
                              selectedItem: selectedCityValue,
                              enabled: selectedCountryValue != null,
                              popupProps: PopupProps.menu(
                                showSearchBox: true,
                                searchFieldProps: TextFieldProps(controller: _citySearchController, decoration: const InputDecoration(hintText: 'Search city')),
                                emptyBuilder: (_, __) => const Center(child: Padding(padding: EdgeInsets.all(16), child: Text('No cities found'))),
                              ),
                              decoratorProps: DropDownDecoratorProps(
                                decoration: InputDecoration(
                                  labelText: 'City',
                                  border: const OutlineInputBorder(),
                                  prefixIcon: const Icon(Icons.location_city_rounded),
                                ),
                              ),
                              onSelected: (value) {
                                ref.read(selectedCityProvider.notifier).state = value;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: (selectedCityValue == null || selectedCityValue.isEmpty) ? null : _searchRestaurants,
                          icon: const Icon(Icons.search_rounded),
                          label: const Text('Search'),
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const SizedBox(height: 56, child: Center(child: CircularProgressIndicator())),
                error: (e, _) => Center(
                  child: Text('Failed to load countries: ${e.toString()}', style: const TextStyle(color: Colors.red)),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _buildResults(context, state, selectedCountry, selectedCity),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context, dynamic state, String? selectedCountry, String? selectedCity) {
    if (state.loading && state.items.isEmpty) {
      return ListView.builder(
        itemCount: 4,
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Shimmer.fromColors(
            baseColor: Colors.grey.shade300,
            highlightColor: Colors.grey.shade100,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          await ref.read(restaurantNotifierProvider.notifier).refresh(
            country: selectedCountry ?? '',
            city: selectedCity ?? '',
            q: null,
          );
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('Unable to load restaurants', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Please try again in a moment.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _searchRestaurants, child: const Text('Retry')),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {
          await ref.read(restaurantNotifierProvider.notifier).refresh(
            country: selectedCountry ?? '',
            city: selectedCity ?? '',
            q: null,
          );
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_off_rounded, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No restaurants found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text('Try another city to discover more places.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  FilledButton.tonal(onPressed: () => ref.read(selectedCityProvider.notifier).state = null, child: const Text('Try another city')),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(restaurantNotifierProvider.notifier).refresh(
          country: selectedCountry ?? '',
          city: selectedCity ?? '',
          q: null,
        );
      },
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.items.length + (state.loadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final restaurant = state.items[index];
          return RestaurantCard(
            restaurant: restaurant,
            onMap: () => _openMap(restaurant),
          );
        },
      ),
    );
  }
}
