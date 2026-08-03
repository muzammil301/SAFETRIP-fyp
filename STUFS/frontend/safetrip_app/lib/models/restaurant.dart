// lib/models/restaurant.dart

class Restaurant {
  final String id;
  final String name;
  final String? photo;
  final String? image;
  final List<String>? photos;
  final double? rating;
  final int? totalReviews;
  final List<String>? categories;
  final String? cuisine;
  final String? address;
  final double? distance;
  final double? latitude;
  final double? longitude;
  final String? phone;
  final String? website;
  final int? priceLevel;
  final bool? openNow;
  final List<String>? hours;

  Restaurant({
    required this.id,
    required this.name,
    this.photo,
    this.image,
    this.photos,
    this.rating,
    this.totalReviews,
    this.categories,
    this.cuisine,
    this.address,
    this.distance,
    this.latitude,
    this.longitude,
    this.phone,
    this.website,
    this.priceLevel,
    this.openNow,
    this.hours,
  });

  String? get displayImage => photo ?? image ?? (photos != null && photos!.isNotEmpty ? photos!.first : null);

  String get categoryText {
    if (categories != null && categories!.isNotEmpty) {
      return categories!.join(', ');
    }
    if (cuisine != null && cuisine!.isNotEmpty) {
      return cuisine!;
    }
    return 'Restaurant';
  }

  String get priceText {
    if (priceLevel == null || priceLevel == 0) return 'N/A';
    return List.generate(priceLevel!, (_) => '\$').join();
  }

  String get openStatusLabel {
    if (openNow == true) return 'Open now';
    if (openNow == false) return 'Closed';
    return 'Hours unknown';
  }

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) {
      if (v == null) return null;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is String) return double.tryParse(v);
      return null;
    }

    int? toInt(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      if (v is double) return v.toInt();
      if (v is String) return int.tryParse(v);
      return null;
    }

    List<String>? parseCategories(dynamic value) {
      if (value == null) return null;
      if (value is List) {
        return value.whereType<String>().toList();
      }
      if (value is String) {
        return value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      }
      return null;
    }

    List<String>? parsePhotos(dynamic value) {
      if (value == null) return null;
      if (value is List) {
        final urls = <String>[];
        for (final item in value) {
          if (item is String) {
            urls.add(item);
          } else if (item is Map<String, dynamic>) {
            final url = item['url'] as String? ?? item['photo_url'] as String? ?? item['image'] as String?;
            if (url != null && url.isNotEmpty) {
              urls.add(url);
            }
          }
        }
        return urls.isNotEmpty ? urls : null;
      }
      return null;
    }

    final photoUrl = json['photo'] as String? ?? json['image'] as String? ?? json['main_photo_url'] as String? ?? json['cover_photo_url'] as String?;

    return Restaurant(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown',
      photo: photoUrl,
      image: photoUrl,
      photos: parsePhotos(json['photos']),
      rating: toDouble(json['rating']),
      totalReviews: toInt(json['total_reviews']),
      categories: parseCategories(json['categories']),
      cuisine: json['cuisine']?.toString(),
      address: json['address']?.toString(),
      distance: toDouble(json['distance']),
      latitude: toDouble(json['latitude']),
      longitude: toDouble(json['longitude']),
      phone: json['phone']?.toString(),
      website: json['website']?.toString(),
      priceLevel: toInt(json['price']) ?? toInt(json['price_level']),
      openNow: json['open_now'] is bool ? json['open_now'] : null,
      hours: json['hours'] is List ? List<String>.from(json['hours']) : null,
    );
  }
}
