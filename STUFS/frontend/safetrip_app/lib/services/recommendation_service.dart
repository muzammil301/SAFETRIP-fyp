// lib/services/recommendation_service.dart
import 'package:dio/dio.dart';
import '../utils/constants.dart';

class RecommendationService {
  final String base = AppConstants.baseUrl;

  Future<List<Map<String, dynamic>>> fetchRestaurants({String? q, double? lat, double? lng, int k = 10}) async {
    final params = <String, dynamic>{
      if (q != null) 'q': q,
      if (lat != null) 'lat': lat.toString(),
      if (lng != null) 'lng': lng.toString(),
      'k': k.toString(),
    };

    final dio = Dio();
    final uri = '$base/recs/restaurants';
    final resp = await dio.get(uri, queryParameters: params).timeout(AppConstants.apiTimeout);
    if (resp.statusCode != 200) {
      throw Exception('Failed to fetch recommendations: ${resp.statusCode}');
    }
    final List data = resp.data as List;
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
