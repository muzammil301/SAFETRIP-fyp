// lib/services/supabase_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../utils/constants.dart';

class SupabaseAuthService {
  static final SupabaseAuthService _instance = SupabaseAuthService._internal();

  factory SupabaseAuthService() => _instance;

  late final SupabaseClient _client;
  bool _initialized = false;

  SupabaseAuthService._internal();

  // ── Initialization ───────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await Supabase.initialize(
        url: AppConstants.supabaseUrl,
        anonKey: AppConstants.supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      _initialized = true;
    } catch (e) {
      throw Exception('Failed to initialize Supabase: $e');
    }
  }

  bool get isInitialized => _initialized;

  // ── Google Sign-In ──────────────────────────────────────────────────────

  Future<String> signUpWithEmail({
    required String email,
    required String password,
    Map<String, dynamic>? data,
  }) async {
    if (!_initialized) throw Exception('Supabase not initialized');

    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: data,
      );
      final accessToken = response.session?.accessToken;
      if (accessToken == null) {
        throw Exception('Supabase sign-up did not return an auth session.');
      }
      return accessToken;
    } catch (e) {
      debugPrint('Supabase sign-up failed: $e');
      throw Exception('Supabase sign-up failed: $e');
    }
  }

  Future<String> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_initialized) throw Exception('Supabase not initialized');

    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final accessToken = response.session?.accessToken;
      if (accessToken == null) {
        throw Exception('Supabase sign-in did not return an auth session.');
      }
      return accessToken;
    } catch (e) {
      debugPrint('Supabase sign-in failed: $e');
      throw Exception('Supabase sign-in failed: $e');
    }
  }

  Future<void> signInWithGoogle() async {
    if (!_initialized) throw Exception('Supabase not initialized');

    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.supabase.safetrip://login-callback',
      );
    } catch (e) {
      debugPrint('Google sign-in failed: $e');
      throw Exception('Google sign-in failed: $e');
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }

  // ── Session management ──────────────────────────────────────────────────

  Session? getCurrentSession() {
    if (!_initialized) return null;
    return _client.auth.currentSession;
  }

  User? getCurrentUser() {
    if (!_initialized) return null;
    return _client.auth.currentUser;
  }

  Stream<AuthState> get authStateChanges {
    if (!_initialized) throw Exception('Supabase not initialized');
    return _client.auth.onAuthStateChange;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    if (!_initialized) throw Exception('Supabase not initialized');

    try {
      await _client.auth.resetPasswordForEmail(email);
    } catch (e) {
      debugPrint('Password reset request failed: $e');
      throw Exception('Password reset request failed: $e');
    }
  }

  String? getAccessToken() {
    final session = getCurrentSession();
    return session?.accessToken;
  }
}
