// lib/services/api_service.dart
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/constants.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl:        AppConstants.baseUrl,
      connectTimeout: AppConstants.apiTimeout,
      receiveTimeout: AppConstants.apiTimeout,
      headers: {'Content-Type': 'application/json'},
    ));

    // ── Auth interceptor ──────────────────────────────────────────────────
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: AppConstants.tokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        final msg = _extractError(error);
        handler.reject(
          DioException(
            requestOptions: error.requestOptions,
            message: msg,
            response: error.response,
            type: error.type,
          ),
        );
      },
    ));
  }

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) return data['detail'].toString();
    return e.message ?? 'Unknown error';
  }

  // ─── Token management ─────────────────────────────────────────────────────

  Future<void> saveToken(String token) =>
      _storage.write(key: AppConstants.tokenKey, value: token);

  Future<void> clearToken() =>
      _storage.delete(key: AppConstants.tokenKey);

  Future<bool> hasToken() async =>
      (await _storage.read(key: AppConstants.tokenKey)) != null;

  // ─── Auth ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> register({
    required String email,
    required String username,
    required String password,
    String? fullName,
    int? age,
    String? city,
    String? country,
  }) async {
    final r = await _dio.post('/auth/register', data: {
      'email': email, 'username': username,
      'password': password, 'full_name': fullName,
      if (age != null) 'age': age,
      if (city != null) 'city': city,
      if (country != null) 'country': country,
    });
    return r.data;
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final r = await _dio.post('/auth/login', data: {
      'email': email, 'password': password,
    });
    return r.data;
  }

  Future<User> getMe() async {
    final r = await _dio.get('/auth/me');
    return User.fromJson(r.data);
  }

  Future<User> updateProfile(Map<String, dynamic> data) async {
    final r = await _dio.patch('/auth/me', data: data);
    return User.fromJson(r.data);
  }

  Future<Map<String, dynamic>> supabaseLogin({
    required String supabaseToken,
  }) async {
    final r = await _dio.post('/auth/supabase-login', data: {
      'supabase_token': supabaseToken,
    });
    return r.data;
  }

  // ─── Properties ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getProperties({
    String? type,
    String? city,
    String? country,
    String? q,
    double? minRating,
    int? priceLevel,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final r = await _dio.get('/properties/', queryParameters: {
        if (type != null)       'type': type,
        if (city != null)       'city': city,
        if (country != null)    'country': country,
        if (q != null)          'q': q,
        if (minRating != null)  'min_rating': minRating,
        if (priceLevel != null) 'price_level': priceLevel,
        'page':     page,
        'per_page': perPage,
      });
      return r.data;
    } catch (e) {
      // Fallback: if backend DB is empty or /properties/ errors, try Foursquare live search
      try {
        final searchQ = q ?? (type ?? 'hotel');
        final fr = await _dio.get('/properties/foursquare/search', queryParameters: {
          'q': searchQ,
          if (city != null) 'city': city,
          'limit': perPage,
        });
        final items = (fr.data as List).cast<Map<String, dynamic>>();
        return {
          'items': items,
          'total': items.length,
          'page': page,
          'per_page': perPage,
          'pages': 1,
        };
      } catch (_) {
        rethrow;
      }
    }
  }

  Future<List<Property>> searchProperties(String q, {int limit = 10}) async {
    final r = await _dio.get('/properties/search', queryParameters: {'q': q, 'limit': limit});
    return (r.data as List).map((e) => Property.fromJson(e)).toList();
  }

  Future<Property> getProperty(int id) async {
    final r = await _dio.get('/properties/$id');
    return Property.fromJson(r.data);
  }

  Future<List<Property>> getNearby({
    required double lat,
    required double lon,
    String? type,
    double radiusKm = 5,
  }) async {
    final r = await _dio.get('/properties/nearby/list', queryParameters: {
      'lat': lat, 'lon': lon,
      if (type != null) 'type': type,
      'radius_km': radiusKm,
    });
    return (r.data as List).map((e) => Property.fromJson(e)).toList();
  }

  // ─── Reviews ──────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getReviews(int propertyId, {int page = 1}) async {
    final r = await _dio.get('/properties/$propertyId/reviews',
        queryParameters: {'page': page, 'per_page': 10});
    return r.data;
  }

  Future<Review> createReview(
    int propertyId, {
    required String title,
    required String body,
    required double rating,
  }) async {
    final r = await _dio.post('/properties/$propertyId/reviews', data: {
      'title': title, 'body': body, 'rating': rating,
    });
    return Review.fromJson(r.data);
  }

  Future<void> deleteReview(int reviewId) =>
      _dio.delete('/reviews/$reviewId');

  Future<void> markHelpful(int reviewId) =>
      _dio.post('/reviews/$reviewId/helpful');

  // ─── Bookmarks ────────────────────────────────────────────────────────────

  Future<List<Property>> getBookmarks() async {
    final r = await _dio.get('/bookmarks');
    return (r.data as List)
        .map((e) => Property.fromJson(e['property']))
        .toList();
  }

  Future<void> addBookmark(int propertyId) =>
      _dio.post('/bookmarks/$propertyId');

  Future<void> removeBookmark(int propertyId) =>
      _dio.delete('/bookmarks/$propertyId');

  // ─── Trips ────────────────────────────────────────────────────────────────

  Future<List<Trip>> getTrips() async {
    final r = await _dio.get('/trips');
    return (r.data as List).map((e) => Trip.fromJson(e)).toList();
  }

  Future<Trip> createTrip({
    required String title,
    String? description,
    String? destinationCity,
  }) async {
    final r = await _dio.post('/trips', data: {
      'title': title,
      if (description != null)     'description': description,
      if (destinationCity != null) 'destination_city': destinationCity,
    });
    return Trip.fromJson(r.data);
  }

  Future<void> deleteTrip(int tripId) => _dio.delete('/trips/$tripId');

  // ─── Safety ───────────────────────────────────────────────────────────────

  Future<List<DiseaseInfo>> getDiseases() async {
    final r = await _dio.get('/safety/diseases');
    return (r.data as List).map((e) => DiseaseInfo.fromJson(e)).toList();
  }

  Future<List<String>> getCities({String? q}) async {
    final r = await _dio.get('/safety/cities',
        queryParameters: q != null ? {'q': q} : <String, dynamic>{});
    return List<String>.from(r.data);
  }

  Future<CityEnvironmentSnapshot> getCityEnvironment({
    required String cityName,
  }) async {
    final r = await _dio.post('/safety/live', data: {
      'city_name': cityName,
    });
    return CityEnvironmentSnapshot.fromJson(r.data);
  }

  Future<SafetyScoreResult> getSafetyScore({
    required String cityName,
    required List<String> diseases,
  }) async {
    final r = await _dio.post('/safety/score', data: {
      'city_name': cityName,
      'diseases':  diseases,
    });
    return SafetyScoreResult.fromJson(r.data);
  }

  Future<List<NearbyAlternateItem>> getNearbyAlternates({
    required String cityName,
    required List<String> diseases,
    int topN = 5,
    double radiusKm = 800,
  }) async {
    final r = await _dio.get('/safety/nearby', queryParameters: {
      'city_name': cityName,
      'diseases': diseases.join(','),
      'top_n': topN,
      'radius_km': radiusKm,
    });
    return (r.data['results'] as List)
        .map((e) => NearbyAlternateItem.fromJson(e))
        .toList();
  }

  Future<List<CityRankItem>> rankCities({
    List<String> diseases = const [],
    int topN = 50,
  }) async {
    final r = await _dio.get('/safety/rank', queryParameters: {
      'diseases': diseases.join(','),
      'top_n':    topN,
    });
    return (r.data['results'] as List)
        .map((e) => CityRankItem.fromJson(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getSafetyHistory() async {
    final r = await _dio.get('/safety/history');
    return List<Map<String, dynamic>>.from(r.data);
  }
}
