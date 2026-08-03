// lib/services/restaurant_service.dart
import 'package:dio/dio.dart';
import '../utils/constants.dart';
import '../models/restaurant.dart';

class RestaurantService {
  final Dio _dio = Dio();
  final String base = AppConstants.baseUrl;

  Future<List<Restaurant>> fetchRestaurants({
    required String country,
    required String city,
    String? q,
    int limit = 20,
    int offset = 0,
  }) async {
    final params = <String, dynamic>{
      'country': country,
      'city': city,
      if (q != null && q.isNotEmpty) 'q': q,
      'limit': limit.toString(),
      'offset': offset.toString(),
    };

    final uri = '$base/restaurants';
    try {
      final resp = await _dio.get(uri, queryParameters: params).timeout(AppConstants.apiTimeout);
      if (resp.statusCode != 200) {
        throw Exception('Failed to fetch restaurants: ${resp.statusCode}');
      }
      final responseData = resp.data;
      if (responseData is Map && responseData.containsKey('restaurants')) {
        final List data = responseData['restaurants'] as List;
        return data.map((e) => Restaurant.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
      if (responseData is List) {
        return responseData.map((e) => Restaurant.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
      return [];
    } on DioException catch (error) {
      throw Exception('Restaurant API request failed: ${error.message}');
    }
  }
}
