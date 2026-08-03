// lib/providers/restaurant_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/restaurant.dart';
import '../services/restaurant_service.dart';

enum RestaurantSortOption { highestRated, nearest, mostPopular }

final restaurantServiceProvider = Provider((ref) => RestaurantService());

class RestaurantState {
  final List<Restaurant> items;
  final List<Restaurant> rawItems;
  final bool loading;
  final bool loadingMore;
  final bool refreshing;
  final bool hasMore;
  final String? error;
  final double? minRating;
  final int? maxPriceLevel;
  final bool? openNow;
  final double? maxDistanceKm;
  final String? cuisine;
  final String query;
  final RestaurantSortOption sortBy;
  final int offset;
  final int limit;

  RestaurantState({
    this.items = const [],
    this.rawItems = const [],
    this.loading = false,
    this.loadingMore = false,
    this.refreshing = false,
    this.hasMore = true,
    this.error,
    this.minRating,
    this.maxPriceLevel,
    this.openNow,
    this.maxDistanceKm,
    this.cuisine,
    this.query = '',
    this.sortBy = RestaurantSortOption.highestRated,
    this.offset = 0,
    this.limit = 20,
  });

  RestaurantState copyWith({
    List<Restaurant>? items,
    List<Restaurant>? rawItems,
    bool? loading,
    bool? loadingMore,
    bool? refreshing,
    bool? hasMore,
    String? error,
    double? minRating,
    int? maxPriceLevel,
    bool? openNow,
    double? maxDistanceKm,
    String? cuisine,
    String? query,
    RestaurantSortOption? sortBy,
    int? offset,
    int? limit,
  }) {
    return RestaurantState(
      items: items ?? this.items,
      rawItems: rawItems ?? this.rawItems,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      refreshing: refreshing ?? this.refreshing,
      hasMore: hasMore ?? this.hasMore,
      error: error ?? this.error,
      minRating: minRating ?? this.minRating,
      maxPriceLevel: maxPriceLevel ?? this.maxPriceLevel,
      openNow: openNow ?? this.openNow,
      maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
      cuisine: cuisine ?? this.cuisine,
      query: query ?? this.query,
      sortBy: sortBy ?? this.sortBy,
      offset: offset ?? this.offset,
      limit: limit ?? this.limit,
    );
  }
}

class RestaurantNotifier extends StateNotifier<RestaurantState> {
  final RestaurantService _svc;

  RestaurantNotifier(this._svc) : super(RestaurantState());

  Future<void> fetch({
    required String country,
    required String city,
    String? q,
    bool reset = true,
  }) async {
    if (reset) {
      state = state.copyWith(loading: true, error: null, offset: 0, hasMore: true);
    } else {
      state = state.copyWith(loadingMore: true, error: null);
    }

    try {
      final offset = reset ? 0 : state.offset + state.limit;
      final items = await _svc.fetchRestaurants(
        country: country,
        city: city,
        q: q,
        limit: state.limit,
        offset: offset,
      );

      final rawItems = reset ? items : [...state.rawItems, ...items];
      final filtered = _applyFilters(rawItems);
      state = state.copyWith(
        rawItems: rawItems,
        items: filtered,
        loading: false,
        loadingMore: false,
        refreshing: false,
        offset: offset,
        hasMore: items.length == state.limit,
      );
    } catch (e) {
      final errorMessage = e.toString();
      state = state.copyWith(
        loading: false,
        loadingMore: false,
        refreshing: false,
        error: errorMessage,
      );
    }
  }

  Future<void> refresh({required String country, required String city, String? q}) async {
    state = state.copyWith(refreshing: true, error: null);
    await fetch(country: country, city: city, q: q, reset: true);
  }

  Future<void> loadMore({required String country, required String city, String? q}) async {
    if (state.loadingMore || state.loading || !state.hasMore) return;
    await fetch(country: country, city: city, q: q, reset: false);
  }

  List<Restaurant> _applyFilters(List<Restaurant> items) {
    final filtered = items.where((r) {
      if (state.minRating != null && (r.rating == null || r.rating! < state.minRating!)) return false;
      if (state.maxPriceLevel != null && (r.priceLevel == null || r.priceLevel! > state.maxPriceLevel!)) return false;
      if (state.openNow == true && r.openNow != true) return false;
      if (state.maxDistanceKm != null && state.maxDistanceKm! > 0 && (r.distance == null || r.distance! / 1000 > state.maxDistanceKm!)) return false;
      if (state.cuisine != null && state.cuisine!.isNotEmpty) {
        final selected = state.cuisine!.toLowerCase();
        final itemCuisine = r.categoryText.toLowerCase();
        if (!itemCuisine.contains(selected)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (state.sortBy) {
        case RestaurantSortOption.nearest:
          final aDist = a.distance ?? double.infinity;
          final bDist = b.distance ?? double.infinity;
          if (aDist != bDist) return aDist.compareTo(bDist);
          break;
        case RestaurantSortOption.mostPopular:
          final aReviews = a.totalReviews ?? 0;
          final bReviews = b.totalReviews ?? 0;
          if (aReviews != bReviews) return bReviews.compareTo(aReviews);
          break;
        case RestaurantSortOption.highestRated:
          final aRating = a.rating ?? 0.0;
          final bRating = b.rating ?? 0.0;
          if (aRating != bRating) return bRating.compareTo(aRating);
          final aReviews = a.totalReviews ?? 0;
          final bReviews = b.totalReviews ?? 0;
          if (aReviews != bReviews) return bReviews.compareTo(aReviews);
          break;
      }
      return 0;
    });

    return filtered;
  }

  void setFilters({
    double? minRating,
    int? maxPriceLevel,
    bool? openNow,
    double? maxDistanceKm,
    String? cuisine,
    RestaurantSortOption? sortBy,
  }) {
    state = state.copyWith(
      minRating: minRating,
      maxPriceLevel: maxPriceLevel,
      openNow: openNow,
      maxDistanceKm: maxDistanceKm,
      cuisine: cuisine,
      sortBy: sortBy,
    );
    if (state.rawItems.isNotEmpty) {
      final filtered = _applyFilters(state.rawItems);
      state = state.copyWith(items: filtered);
    }
  }

  void updateQuery(String query) {
    state = state.copyWith(query: query);
  }
}

final restaurantNotifierProvider = StateNotifierProvider<RestaurantNotifier, RestaurantState>((ref) {
  final svc = ref.watch(restaurantServiceProvider);
  return RestaurantNotifier(svc);
});
