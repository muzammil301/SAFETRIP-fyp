// lib/providers/city_provider.dart
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _locationsCacheKey = 'restaurant_locations_cache_v1';
const String _countriesCacheKey = 'restaurant_countries_cache_v1';

// Fallback list of countries from RestCountries API with common names
const List<String> _fallbackCountries = [
  'Afghanistan', 'Albania', 'Algeria', 'Andorra', 'Angola', 'Argentina', 'Armenia', 'Australia', 'Austria', 'Azerbaijan',
  'Bahamas', 'Bahrain', 'Bangladesh', 'Barbados', 'Belarus', 'Belgium', 'Belize', 'Benin', 'Bhutan', 'Bolivia',
  'Bosnia and Herzegovina', 'Botswana', 'Brazil', 'Brunei', 'Bulgaria', 'Burkina Faso', 'Burundi',
  'Cambodia', 'Cameroon', 'Canada', 'Cape Verde', 'Central African Republic', 'Chad', 'Chile', 'China', 'Colombia', 'Comoros',
  'Congo', 'Costa Rica', 'Croatia', 'Cuba', 'Cyprus', 'Czech Republic',
  'Denmark', 'Djibouti', 'Dominica', 'Dominican Republic',
  'Ecuador', 'Egypt', 'El Salvador', 'Equatorial Guinea', 'Eritrea', 'Estonia', 'Eswatini', 'Ethiopia',
  'Fiji', 'Finland', 'France',
  'Gabon', 'Gambia', 'Georgia', 'Germany', 'Ghana', 'Greece', 'Grenada', 'Guatemala', 'Guinea', 'Guinea-Bissau', 'Guyana',
  'Haiti', 'Honduras', 'Hungary',
  'Iceland', 'India', 'Indonesia', 'Iran', 'Iraq', 'Ireland', 'Israel', 'Italy', 'Ivory Coast',
  'Jamaica', 'Japan', 'Jordan',
  'Kazakhstan', 'Kenya', 'Kiribati', 'Kosovo', 'Kuwait', 'Kyrgyzstan',
  'Laos', 'Latvia', 'Lebanon', 'Lesotho', 'Liberia', 'Libya', 'Liechtenstein', 'Lithuania', 'Luxembourg',
  'Madagascar', 'Malawi', 'Malaysia', 'Maldives', 'Mali', 'Malta', 'Marshall Islands', 'Mauritania', 'Mauritius', 'Mexico',
  'Micronesia', 'Moldova', 'Monaco', 'Mongolia', 'Montenegro', 'Morocco', 'Mozambique', 'Myanmar',
  'Namibia', 'Nauru', 'Nepal', 'Netherlands', 'New Zealand', 'Nicaragua', 'Niger', 'Nigeria', 'North Korea', 'North Macedonia', 'Norway',
  'Oman',
  'Pakistan', 'Palau', 'Palestine', 'Panama', 'Papua New Guinea', 'Paraguay', 'Peru', 'Philippines', 'Poland', 'Portugal',
  'Qatar',
  'Romania', 'Russia', 'Rwanda',
  'Saint Kitts and Nevis', 'Saint Lucia', 'Saint Vincent and the Grenadines', 'Samoa', 'San Marino', 'Sao Tome and Principe', 'Saudi Arabia',
  'Senegal', 'Serbia', 'Seychelles', 'Sierra Leone', 'Singapore', 'Slovakia', 'Slovenia', 'Solomon Islands', 'Somalia', 'South Africa',
  'South Korea', 'South Sudan', 'Spain', 'Sri Lanka', 'Sudan', 'Suriname', 'Sweden', 'Switzerland', 'Syria',
  'Taiwan', 'Tajikistan', 'Tanzania', 'Thailand', 'Timor-Leste', 'Togo', 'Tonga', 'Trinidad and Tobago', 'Tunisia', 'Turkey', 'Turkmenistan', 'Tuvalu',
  'Uganda', 'Ukraine', 'United Arab Emirates', 'United Kingdom', 'United States', 'Uruguay', 'Uzbekistan',
  'Vanuatu', 'Vatican City', 'Venezuela', 'Vietnam',
  'Yemen',
  'Zambia', 'Zimbabwe'
];

Future<Map<String, List<String>>> _readCachedLocations() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_locationsCacheKey);
  if (raw == null || raw.isEmpty) return {};

  try {
    final decoded = json.decode(raw) as Map<String, dynamic>;
    return decoded.map((key, value) => MapEntry(key, List<String>.from(value as List)));
  } catch (_) {
    return {};
  }
}

Future<void> _writeCachedLocations(Map<String, List<String>> locations) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_locationsCacheKey, json.encode(locations));
}

String _citiesCacheKey(String country) {
  return 'restaurant_cities_${country.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
}

Future<List<String>> _fetchCountries() async {
  final prefs = await SharedPreferences.getInstance();
  
  // Try to get cached countries first
  final cached = prefs.getStringList(_countriesCacheKey);
  if (cached != null && cached.isNotEmpty) {
    return cached;
  }

  try {
    final dio = Dio();
    dio.options.connectTimeout = const Duration(seconds: 10);
    dio.options.receiveTimeout = const Duration(seconds: 10);
    
    final response = await dio.get('https://restcountries.com/v3.1/all');
    
    if (response.statusCode == 200 && response.data is List) {
      final data = response.data as List;
      final countries = <String>{};
      
      for (final item in data) {
        if (item is Map<String, dynamic>) {
          final name = item['name'];
          if (name is Map<String, dynamic>) {
            final commonName = name['common']?.toString().trim();
            if (commonName != null && commonName.isNotEmpty) {
              countries.add(commonName);
            }
          }
        }
      }
      
      if (countries.isNotEmpty) {
        final sortedCountries = countries.toList()..sort();
        await prefs.setStringList(_countriesCacheKey, sortedCountries);
        return sortedCountries;
      }
    }
  } catch (e) {
    print('Error fetching countries from API: $e');
  }
  
  // Fallback to hardcoded list
  final sorted = _fallbackCountries.toList()..sort();
  await prefs.setStringList(_countriesCacheKey, sorted);
  return sorted;
}

Future<List<String>> _fetchCitiesForCountry(String country) async {
  final prefs = await SharedPreferences.getInstance();
  final cacheKey = _citiesCacheKey(country);
  
  // Try to get cached cities first
  final cached = prefs.getStringList(cacheKey);
  if (cached != null && cached.isNotEmpty) {
    return cached;
  }

  try {
    final dio = Dio();
    dio.options.connectTimeout = const Duration(seconds: 10);
    dio.options.receiveTimeout = const Duration(seconds: 10);
    
    final response = await dio.post(
      'https://countriesnow.space/api/v0.1/countries/cities',
      data: {'country': country},
      options: Options(headers: {'Accept': 'application/json'}),
    );

    if (response.statusCode == 200) {
      final payload = response.data as Map<String, dynamic>;
      final data = payload['data'];
      
      if (data is List) {
        final cities = data.whereType<String>().where((value) => value.trim().isNotEmpty).toList();
        cities.sort();
        
        if (cities.isNotEmpty) {
          await prefs.setStringList(cacheKey, cities);
          return cities;
        }
      }
    }
  } catch (e) {
    print('Error fetching cities for $country: $e');
  }
  
  // Return empty list if no cities found
  return [];
}

final countriesCitiesProvider = FutureProvider<Map<String, List<String>>>((ref) async {
  try {
    final cached = await _readCachedLocations();
    if (cached.isNotEmpty) {
      return cached;
    }

    final countries = await _fetchCountries();
    if (countries.isEmpty) {
      // This shouldn't happen, but return the fallback just in case
      final locations = {for (final country in _fallbackCountries) country: <String>[]};
      return locations;
    }
    
    final locations = {for (final country in countries) country: <String>[]};
    await _writeCachedLocations(locations);
    return locations;
  } catch (e) {
    print('Error in countriesCitiesProvider: $e');
    final cached = await _readCachedLocations();
    if (cached.isNotEmpty) {
      return cached;
    }
    // Return fallback countries if all else fails
    final locations = {for (final country in _fallbackCountries) country: <String>[]};
    return locations;
  }
});

final selectedCountryProvider = StateProvider<String?>((ref) => null);
final selectedCityProvider = StateProvider<String?>((ref) => null);

final countriesListProvider = Provider<List<String>>((ref) {
  final mapAsync = ref.watch(countriesCitiesProvider);
  return mapAsync.when(
    data: (map) => map.keys.toList()..sort(),
    loading: () => [],
    error: (_, __) => [],
  );
});

final citiesForCountryProvider = FutureProvider.family<List<String>, String?>((ref, country) async {
  if (country == null || country.trim().isEmpty) return [];

  final normalizedCountry = country.trim();
  final prefs = await SharedPreferences.getInstance();
  final cachedCities = prefs.getStringList(_citiesCacheKey(normalizedCountry));
  if (cachedCities != null && cachedCities.isNotEmpty) {
    return cachedCities;
  }

  try {
    final cities = await _fetchCitiesForCountry(normalizedCountry);
    await prefs.setStringList(_citiesCacheKey(normalizedCountry), cities);

    final cachedLocations = await _readCachedLocations();
    if (cachedLocations.containsKey(normalizedCountry)) {
      cachedLocations[normalizedCountry] = cities;
      await _writeCachedLocations(cachedLocations);
    }

    return cities;
  } catch (_) {
    final cachedCities = prefs.getStringList(_citiesCacheKey(normalizedCountry));
    if (cachedCities != null && cachedCities.isNotEmpty) {
      return cachedCities;
    }
    return [];
  }
});
