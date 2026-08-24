// lib/router/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/main_shell.dart';
import '../screens/property/property_detail_screen.dart';
import '../screens/safety/safety_screen.dart';
import '../screens/safety/safety_score_screen.dart';
import '../screens/safety/safety_result_screen.dart';
import '../screens/safety/city_rank_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/bookmarks_screen.dart';
import '../screens/profile/trips_screen.dart';
import '../screens/flights/flight_recommendation_screen.dart';
import '../screens/restaurants/restaurant_recommendation_screen.dart';
import '../screens/restaurants/restaurant_detail_screen.dart';
import '../models/restaurant.dart';
import '../screens/review/write_review_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/profile/health_profile_screen.dart';
import '../screens/alerts/safety_alerts_screen.dart';

final _rootKey    = GlobalKey<NavigatorState>();
final _shellKey   = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    redirect: (context, state) {
      final authState = ref.watch(authProvider);
      final isAuthenticated = authState.whenOrNull(data: (user) => user != null) ?? false;
      final loc = state.matchedLocation;

      if (state.uri.toString() == '/') return '/splash';
      if (!isAuthenticated && loc == '/home') {
        final redirectTo = Uri.encodeComponent(state.uri.toString());
        return '/login?redirect=$redirectTo';
      }
      if (isAuthenticated && loc == '/login') {
        return state.uri.queryParameters['redirect'] ?? '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (_, __) => '/splash',
      ),
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, state) => LoginScreen(
          startOnSignUp: state.uri.queryParameters['tab'] == 'signup',
          redirectTo: state.uri.queryParameters['redirect'] ?? '/home',
        ),
      ),
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home',    builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/safety',  builder: (_, __) => const SafetyScreen()),
          GoRoute(path: '/safety/score', builder: (_, __) => const SafetyScoreScreen()),
          GoRoute(path: '/flights', builder: (_, __) => const FlightRecommendationScreen()),
          GoRoute(path: '/restaurants', builder: (_, __) => const RestaurantRecommendationScreen()),
          GoRoute(path: '/restaurants/:restaurantId', builder: (_, state) {
            final extra = state.extra;
            if (extra is! Restaurant) {
              return const Scaffold(
                body: Center(child: Text('Restaurant details are unavailable.')),
              );
            }
            return RestaurantDetailScreen(restaurant: extra);
          }),
          GoRoute(path: '/alerts', builder: (_, __) => const SafetyAlertsScreen()),
          GoRoute(path: '/profile/health', builder: (_, __) => const HealthProfileScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
      GoRoute(
        path: '/property/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) {
          final id = state.pathParameters['id'];
          if (id == null) {
            return const SplashScreen(); // Fallback if ID is missing
          }
          return PropertyDetailScreen(propertyId: int.tryParse(id) ?? 0);
        },
      ),
      GoRoute(
        path: '/safety/result',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => const SafetyResultScreen(),
      ),
      GoRoute(
        path: '/safety/rank',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const CityRankScreen(),
      ),
      GoRoute(
        path: '/search',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const SearchScreen(),
      ),
      GoRoute(
        path: '/bookmarks',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const BookmarksScreen(),
      ),
      GoRoute(
        path: '/trips',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const TripsScreen(),
      ),
      GoRoute(
        path: '/review/write/:propertyId',
        parentNavigatorKey: _rootKey,
        builder: (_, state) {
          final propertyId = state.pathParameters['propertyId'];
          if (propertyId == null) {
            return const SplashScreen(); // Fallback if propertyId is missing
          }
          return WriteReviewScreen(propertyId: int.tryParse(propertyId) ?? 0);
        },
      ),
    ],
  );
});
