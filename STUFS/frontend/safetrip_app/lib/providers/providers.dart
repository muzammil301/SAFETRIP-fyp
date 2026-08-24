// lib/providers/providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../services/supabase_service.dart';
import '../models/models.dart';

// ── API Service ───────────────────────────────────────────────────────────────
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
final supabaseAuthServiceProvider = Provider<SupabaseAuthService>((ref) => SupabaseAuthService());

// ── Auth ──────────────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AsyncValue<User?>> {
  AuthNotifier(this._api, this._supabase) : super(const AsyncValue.loading()) {
    _checkAuth();
  }

  final ApiService _api;
  final SupabaseAuthService _supabase;
  int _authEpoch = 0;

  Future<void> _checkAuth() async {
    final epoch = _authEpoch;
    try {
      if (await _api.hasToken()) {
        final user = await _api.getMe();
        if (epoch != _authEpoch) return;
        state = AsyncValue.data(user);
      } else {
        if (epoch != _authEpoch) return;
        state = const AsyncValue.data(null);
      }
    } catch (_) {
      if (epoch != _authEpoch) return;
      state = const AsyncValue.data(null);
    }
  }

  Future<void> refreshUser() async {
    try {
      if (!(await _api.hasToken())) {
        state = const AsyncValue.data(null);
        return;
      }
      state = AsyncValue.data(await _api.getMe());
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  Future<User> updateProfile(Map<String, dynamic> data) async {
    final updatedUser = await _api.updateProfile(data);
    state = AsyncValue.data(updatedUser);
    return updatedUser;
  }

  Future<void> login(String email, String password) async {
    _authEpoch++;
    state = const AsyncValue.loading();
    try {
      final supabaseToken = await _supabase.signInWithEmail(
        email: email,
        password: password,
      );
      final data = await _api.supabaseLogin(supabaseToken: supabaseToken);
      await _api.saveToken(data['access_token']);
      state = AsyncValue.data(User.fromJson(data['user']));
    } catch (e, s) {
      // Fallback to backend auth if Supabase auth is unavailable.
      try {
        final data = await _api.login(email: email, password: password);
        await _api.saveToken(data['access_token']);
        state = AsyncValue.data(User.fromJson(data['user']));
        return;
      } catch (_) {
        // continue to surface original error
      }
      state = AsyncValue.error(e, s);
      rethrow;
    }
  }

  Future<void> register(String email, String username, String password,
      {String? fullName,
      int? age,
      String? city,
      String? country}) async {
    _authEpoch++;
    state = const AsyncValue.loading();
    try {
      final supabaseToken = await _supabase.signUpWithEmail(
        email: email,
        password: password,
        data: {
          if (username.isNotEmpty) 'username': username,
          if (fullName != null) 'full_name': fullName,
          if (age != null) 'age': age.toString(),
          if (city != null) 'city': city,
          if (country != null) 'country': country,
        },
      );
      final data = await _api.supabaseLogin(supabaseToken: supabaseToken);
      await _api.saveToken(data['access_token']);
      state = AsyncValue.data(User.fromJson(data['user']));
    } catch (e, s) {
      // Fallback to backend auth if Supabase auth is unavailable.
      try {
        final data = await _api.register(
          email: email,
          username: username,
          password: password,
          fullName: fullName,
          age: age,
          city: city,
          country: country,
        );
        await _api.saveToken(data['access_token']);
        state = AsyncValue.data(User.fromJson(data['user']));
        return;
      } catch (_) {
        // continue to surface original error
      }
      state = AsyncValue.error(e, s);
      rethrow;
    }
  }

  Future<void> logout() async {
    _authEpoch++;
    await _api.clearToken();
    state = const AsyncValue.data(null);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<User?>>(
  (ref) => AuthNotifier(
    ref.watch(apiServiceProvider),
    ref.watch(supabaseAuthServiceProvider),
  ),
);

final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authProvider);
  return authState.whenOrNull(data: (u) => u != null) ?? false;
});

// ── Properties ────────────────────────────────────────────────────────────────

class PropertyQueryParams {
  final String? type;
  final String? city;
  final String? country;
  final String? q;
  final int page;

  const PropertyQueryParams({
    this.type,
    this.city,
    this.country,
    this.q,
    this.page = 1,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PropertyQueryParams &&
            runtimeType == other.runtimeType &&
            type == other.type &&
            city == other.city &&
            country == other.country &&
            q == other.q &&
            page == other.page;
  }

  @override
  int get hashCode => Object.hash(type, city, country, q, page);
}

final propertiesProvider =
    FutureProvider.family<Map<String, dynamic>, PropertyQueryParams>(
  (ref, params) => ref.watch(apiServiceProvider).getProperties(
        type: params.type,
        city: params.city,
        country: params.country,
        q: params.q,
        page: params.page,
      ),
);

final propertyDetailProvider = FutureProvider.family<Property, int>(
  (ref, id) => ref.watch(apiServiceProvider).getProperty(id),
);

final searchProvider = FutureProvider.family<List<Property>, String>(
  (ref, q) => ref.watch(apiServiceProvider).searchProperties(q),
);

// ── Safety ────────────────────────────────────────────────────────────────────

final diseasesProvider = FutureProvider<List<DiseaseInfo>>((ref) async {
  final diseases = await ref.watch(apiServiceProvider).getDiseases();
  return diseases;
});

class SafetyNotifier extends StateNotifier<AsyncValue<SafetyScoreResult?>> {
  SafetyNotifier(this._api) : super(const AsyncValue.data(null));

  final ApiService _api;
  String? lastCity;
  List<String> lastDiseases = [];

  Future<void> predict(String city, List<String> diseases) async {
    lastCity = city;
    lastDiseases = diseases;
    state = const AsyncValue.loading();
    try {
      final result = await _api.getSafetyScore(
        cityName: city,
        diseases: diseases,
      );
      state = AsyncValue.data(result);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  void clear() => state = const AsyncValue.data(null);
}

final safetyProvider =
    StateNotifierProvider<SafetyNotifier, AsyncValue<SafetyScoreResult?>>(
  (ref) => SafetyNotifier(ref.watch(apiServiceProvider)),
);

final cityEnvironmentProvider = FutureProvider.family<CityEnvironmentSnapshot, String>(
  (ref, city) async {
    final normalized = city.trim();
    if (normalized.isEmpty) {
      throw StateError('City is empty');
    }
    return ref.watch(apiServiceProvider).getCityEnvironment(
      cityName: normalized,
    );
  },
);

class NearbyAlternatesNotifier extends StateNotifier<AsyncValue<List<NearbyAlternateItem>?>> {
  NearbyAlternatesNotifier(this._api) : super(const AsyncValue.data(null));

  final ApiService _api;

  Future<void> load({
    required String cityName,
    required List<String> diseases,
    int topN = 5,
    double radiusKm = 800,
  }) async {
    state = const AsyncValue.loading();
    try {
      final results = await _api.getNearbyAlternates(
        cityName: cityName,
        diseases: diseases,
        topN: topN,
        radiusKm: radiusKm,
      );
      state = AsyncValue.data(results);
    } catch (e, s) {
      state = AsyncValue.error(e, s);
    }
  }

  void clear() => state = const AsyncValue.data(null);
}

final nearbyAlternatesProvider =
    StateNotifierProvider<NearbyAlternatesNotifier, AsyncValue<List<NearbyAlternateItem>?>>(
  (ref) => NearbyAlternatesNotifier(ref.watch(apiServiceProvider)),
);

final cityRankProvider =
    FutureProvider.family<List<CityRankItem>, List<String>>(
  (ref, diseases) =>
      ref.watch(apiServiceProvider).rankCities(diseases: diseases),
);

// ── Bookmarks ─────────────────────────────────────────────────────────────────

class BookmarkNotifier extends StateNotifier<List<Property>> {
  BookmarkNotifier(this._api) : super([]) {
    load();
  }

  final ApiService _api;

  Future<void> load() async {
    try {
      state = await _api.getBookmarks();
    } catch (_) {}
  }

  Future<void> toggle(Property property) async {
    final isBookmarked = state.any((p) => p.id == property.id);
    if (isBookmarked) {
      state = state.where((p) => p.id != property.id).toList();
      await _api.removeBookmark(property.id);
    } else {
      state = [...state, property];
      await _api.addBookmark(property.id);
    }
  }

  bool isBookmarked(int propertyId) => state.any((p) => p.id == propertyId);
}

final bookmarkProvider =
    StateNotifierProvider<BookmarkNotifier, List<Property>>(
  (ref) => BookmarkNotifier(ref.watch(apiServiceProvider)),
);

// ── Trips ─────────────────────────────────────────────────────────────────────

final tripsProvider = FutureProvider<List<Trip>>((ref) {
  return ref.watch(apiServiceProvider).getTrips();
});
