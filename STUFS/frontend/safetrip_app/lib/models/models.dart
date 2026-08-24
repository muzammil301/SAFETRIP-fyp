// lib/models/models.dart
import 'package:flutter/material.dart';

// ── User ──────────────────────────────────────────────────────────────────────

class User {
  final int id;
  final String email;
  final String username;
  final String? fullName;
  final String? avatarUrl;
  final String? bio;
  final int? age;
  final String? city;
  final String? country;
  final double? safetyScore;
  final bool isVerified;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.email,
    required this.username,
    this.fullName,
    this.avatarUrl,
    this.bio,
    this.age,
    this.city,
    this.country,
    this.safetyScore,
    required this.isVerified,
    required this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> j) => User(
    id:               j['id'],
    email:            j['email'],
    username:         j['username'],
    fullName:         j['full_name'],
    avatarUrl:        j['avatar_url'],
    bio:              j['bio'],
    age:              j['age'] as int?,
    city:             j['city'],
    country:          j['country'],
    safetyScore:      (j['safety_score'] as num?)?.toDouble(),
    isVerified:       j['is_verified'] ?? false,
    createdAt:        DateTime.parse(j['created_at']),
  );

  String get displayName => fullName?.isNotEmpty == true ? fullName! : username;
  String get initials {
    final parts = displayName.split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return displayName.substring(0, 2).toUpperCase();
  }
}

// ── Property ─────────────────────────────────────────────────────────────────

class Property {
  final int id;
  final String? googlePlaceId;
  final String name;
  final String propertyType;
  final String? description;
  final String? address;
  final String? city;
  final String? country;
  final double? latitude;
  final double? longitude;
  final String? phone;
  final String? website;
  final int? priceLevel;
  final double? googleRating;
  final int googleReviewsCount;
  final String? mainPhotoUrl;
  final List<String> photos;
  final List<String> amenities;
  final List<String> cuisineTypes;
  final String? checkInTime;
  final String? checkOutTime;
  final double? avgRating;
  final int reviewCount;
  final bool isBookmarked;

  const Property({
    required this.id,
    this.googlePlaceId,
    required this.name,
    required this.propertyType,
    this.description,
    this.address,
    this.city,
    this.country,
    this.latitude,
    this.longitude,
    this.phone,
    this.website,
    this.priceLevel,
    this.googleRating,
    this.googleReviewsCount = 0,
    this.mainPhotoUrl,
    this.photos = const [],
    this.amenities = const [],
    this.cuisineTypes = const [],
    this.checkInTime,
    this.checkOutTime,
    this.avgRating,
    this.reviewCount = 0,
    this.isBookmarked = false,
  });

  factory Property.fromJson(Map<String, dynamic> j) => Property(
    id:                  j['id'],
    googlePlaceId:       j['google_place_id'],
    name:                j['name'],
    propertyType:        j['property_type'],
    description:         j['description'],
    address:             j['address'],
    city:                j['city'],
    country:             j['country'],
    latitude:            (j['latitude'] as num?)?.toDouble(),
    longitude:           (j['longitude'] as num?)?.toDouble(),
    phone:               j['phone'],
    website:             j['website'],
    priceLevel:          j['price_level'],
    googleRating:        (j['google_rating'] as num?)?.toDouble(),
    googleReviewsCount:  j['google_reviews_count'] ?? 0,
    mainPhotoUrl:        j['main_photo_url'],
    photos:              List<String>.from(j['photos'] ?? []),
    amenities:           List<String>.from(j['amenities'] ?? []),
    cuisineTypes:        List<String>.from(j['cuisine_types'] ?? []),
    checkInTime:         j['check_in_time'],
    checkOutTime:        j['check_out_time'],
    avgRating:           (j['avg_rating'] as num?)?.toDouble(),
    reviewCount:         j['review_count'] ?? 0,
    isBookmarked:        j['is_bookmarked'] ?? false,
  );

  String get displayRating {
    final r = avgRating ?? googleRating;
    return r != null ? r.toStringAsFixed(1) : 'N/A';
  }

  String get priceDisplay => priceLevel != null ? '\$' * priceLevel! : '';

  String get locationDisplay {
    if (city != null && country != null) return '$city, $country';
    return city ?? country ?? '';
  }
}

// ── Review ────────────────────────────────────────────────────────────────────

class Review {
  final int id;
  final int propertyId;
  final String title;
  final String body;
  final double rating;
  final List<String> photos;
  final DateTime? visitDate;
  final int helpfulCount;
  final bool isVerified;
  final DateTime createdAt;
  final User author;

  const Review({
    required this.id,
    required this.propertyId,
    required this.title,
    required this.body,
    required this.rating,
    this.photos = const [],
    this.visitDate,
    this.helpfulCount = 0,
    this.isVerified = false,
    required this.createdAt,
    required this.author,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    id:           j['id'],
    propertyId:   j['property_id'],
    title:        j['title'],
    body:         j['body'],
    rating:       (j['rating'] as num).toDouble(),
    photos:       List<String>.from(j['photos'] ?? []),
    visitDate:    j['visit_date'] != null ? DateTime.parse(j['visit_date']) : null,
    helpfulCount: j['helpful_count'] ?? 0,
    isVerified:   j['is_verified'] ?? false,
    createdAt:    DateTime.parse(j['created_at']),
    author:       User.fromJson(j['author']),
  );
}

// ── Safety Score ──────────────────────────────────────────────────────────────

class WeatherData {
  final double temp;
  final double? feelsLike;
  final double humidity;
  final double windSpeed;
  final double uvi;
  final double? clouds;
  final double? rain;

  const WeatherData({
    required this.temp,
    this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.uvi,
    this.clouds,
    this.rain,
  });

  factory WeatherData.fromJson(Map<String, dynamic> j) => WeatherData(
    temp:       (j['temp'] as num).toDouble(),
    feelsLike:  (j['feels_like'] as num?)?.toDouble(),
    humidity:   (j['humidity'] as num).toDouble(),
    windSpeed:  (j['wind_speed'] as num).toDouble(),
    uvi:        (j['uvi'] as num).toDouble(),
    clouds:     (j['clouds'] as num?)?.toDouble(),
    rain:       (j['rain'] as num?)?.toDouble(),
  );
}

class CityEnvironmentSnapshot {
  final String city;
  final WeatherData weather;
  final double aqi;
  final double crimeIndex;
  final String aqiSource;
  final double? destinationLatitude;
  final double? destinationLongitude;

  const CityEnvironmentSnapshot({
    required this.city,
    required this.weather,
    required this.aqi,
    required this.crimeIndex,
    required this.aqiSource,
    this.destinationLatitude,
    this.destinationLongitude,
  });

  factory CityEnvironmentSnapshot.fromJson(Map<String, dynamic> j) => CityEnvironmentSnapshot(
    city: j['city'],
    weather: WeatherData.fromJson(j['weather']),
    aqi: (j['aqi'] as num).toDouble(),
    crimeIndex: (j['crime_index'] as num).toDouble(),
    aqiSource: j['aqi_source'],
    destinationLatitude: (j['destination_latitude'] as num?)?.toDouble(),
    destinationLongitude: (j['destination_longitude'] as num?)?.toDouble(),
  );
}

class SafetyScoreResult {
  final String city;
  final double score;
  final int scorePercent;
  final String status;
  final double baseScore;
  final double healthPenalty;
  final List<String> risks;
  final WeatherData weather;
  final double aqi;
  final double crimeIndex;
  final String aqiSource;
  final double? destinationLatitude;
  final double? destinationLongitude;

  const SafetyScoreResult({
    required this.city,
    required this.score,
    required this.scorePercent,
    required this.status,
    required this.baseScore,
    required this.healthPenalty,
    required this.risks,
    required this.weather,
    required this.aqi,
    required this.crimeIndex,
    required this.aqiSource,
    this.destinationLatitude,
    this.destinationLongitude,
  });

  factory SafetyScoreResult.fromJson(Map<String, dynamic> j) => SafetyScoreResult(
    city:          j['city'],
    score:         (j['score'] as num).toDouble(),
    scorePercent:  j['score_percent'],
    status:        j['status'],
    baseScore:     (j['base_score'] as num).toDouble(),
    healthPenalty: (j['health_penalty'] as num).toDouble(),
    risks:         List<String>.from(j['risks'] ?? []),
    weather:       WeatherData.fromJson(j['weather']),
    aqi:           (j['aqi'] as num).toDouble(),
    crimeIndex:    (j['crime_index'] as num).toDouble(),
    aqiSource:     j['aqi_source'],
    destinationLatitude: (j['destination_latitude'] as num?)?.toDouble(),
    destinationLongitude: (j['destination_longitude'] as num?)?.toDouble(),
  );

  Color get statusColor {
    switch (status) {
      case 'Safe':     return const Color(0xFF00AA6C);
      case 'Moderate': return const Color(0xFFFFB020);
      default:         return const Color(0xFFE53935);
    }
  }

  String get aqiCategory {
    if (aqi <= 50)  return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Unhealthy for Sensitive';
    if (aqi <= 200) return 'Unhealthy';
    if (aqi <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }
}

class NearbyAlternateItem {
  final int rank;
  final String city;
  final String country;
  final double score;
  final int scorePercent;
  final String status;
  final double distanceKm;
  final double aqi;
  final double crimeIndex;
  final String aqiSource;
  final String dataMode;
  final double latitude;
  final double longitude;

  const NearbyAlternateItem({
    required this.rank,
    required this.city,
    required this.country,
    required this.score,
    required this.scorePercent,
    required this.status,
    required this.distanceKm,
    required this.aqi,
    required this.crimeIndex,
    required this.aqiSource,
    required this.dataMode,
    required this.latitude,
    required this.longitude,
  });

  factory NearbyAlternateItem.fromJson(Map<String, dynamic> j) => NearbyAlternateItem(
    rank: j['rank'],
    city: j['city'],
    country: j['country'],
    score: (j['score'] as num).toDouble(),
    scorePercent: j['score_percent'],
    status: j['status'],
    distanceKm: (j['distance_km'] as num).toDouble(),
    aqi: (j['aqi'] as num).toDouble(),
    crimeIndex: (j['crime_index'] as num).toDouble(),
    aqiSource: j['aqi_source'],
    dataMode: j['data_mode'],
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
  );
}

class DiseaseInfo {
  final String slug;
  final String label;
  bool isSelected;

  DiseaseInfo({
    required this.slug,
    required this.label,
    this.isSelected = false,
  });

  factory DiseaseInfo.fromJson(Map<String, dynamic> j) => DiseaseInfo(
    slug:  j['slug'],
    label: j['label'],
  );
}

class CityRankItem {
  final int rank;
  final String city;
  final String country;
  final double score;
  final String status;
  final double aqi;
  final double crimeIndex;

  const CityRankItem({
    required this.rank,
    required this.city,
    required this.country,
    required this.score,
    required this.status,
    required this.aqi,
    required this.crimeIndex,
  });

  factory CityRankItem.fromJson(Map<String, dynamic> j) => CityRankItem(
    rank:       j['rank'],
    city:       j['city'],
    country:    j['country'],
    score:      (j['score'] as num).toDouble(),
    status:     j['status'],
    aqi:        (j['aqi'] as num).toDouble(),
    crimeIndex: (j['crime_index'] as num).toDouble(),
  );
}

// ── Trip ─────────────────────────────────────────────────────────────────────

class Trip {
  final int id;
  final String title;
  final String? description;
  final String? destinationCity;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? coverPhotoUrl;
  final bool isPublic;
  final DateTime createdAt;

  const Trip({
    required this.id,
    required this.title,
    this.description,
    this.destinationCity,
    this.startDate,
    this.endDate,
    this.coverPhotoUrl,
    required this.isPublic,
    required this.createdAt,
  });

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
    id:              j['id'],
    title:           j['title'],
    description:     j['description'],
    destinationCity: j['destination_city'],
    startDate:       j['start_date'] != null ? DateTime.parse(j['start_date']) : null,
    endDate:         j['end_date']   != null ? DateTime.parse(j['end_date'])   : null,
    coverPhotoUrl:   j['cover_photo_url'],
    isPublic:        j['is_public'] ?? false,
    createdAt:       DateTime.parse(j['created_at']),
  );
}
