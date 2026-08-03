// lib/utils/constants.dart
import 'package:flutter/foundation.dart';

class AppConstants {
  // ── API ──────────────────────────────────────────────────────────────────
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8000/api/v1';
    }

    const androidEmulatorHost = 'http://10.0.2.2:8000/api/v1';

    return androidEmulatorHost;
  }
  // static const String baseUrl    = 'http://localhost:8000/api/v1'; // iOS simulator
  // static const String baseUrl    = 'https://your-production.api.com/api/v1';

  static const Duration apiTimeout = Duration(seconds: 30);

  // ── Storage keys ─────────────────────────────────────────────────────────
  static const String tokenKey = 'auth_token';
  static const String userKey = 'cached_user';

  // ── Pagination ───────────────────────────────────────────────────────────
  static const int pageSize = 20;

  // ── SafeScore thresholds ─────────────────────────────────────────────────
  static const double safeThreshold = 0.70;
  static const double moderateThreshold = 0.40;

  // ── App info ─────────────────────────────────────────────────────────────
  static const String appName = 'SafeTrip';
  static const String appTagline = 'Travel smarter. Travel safer.';

  // ── Supabase (Google OAuth) ──────────────────────────────────────────────
  // Get from https://supabase.com — Project Settings > API
  static const String supabaseUrl = 'https://your-project.supabase.co';
  static const String supabaseAnonKey = 'your-anon-key';
}
