// lib/screens/home/main_shell.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _selectedIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith('/home'))    return 0;
    if (loc.startsWith('/explore')) return 1;
    if (loc.startsWith('/safety'))  return 2;
    if (loc.startsWith('/restaurants')) return 3;
    if (loc.startsWith('/trips'))   return 4;
    if (loc.startsWith('/profile')) return 5;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _selectedIndex(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface.withOpacity(0.62),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white24, width: 1.2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 28, offset: Offset(0, 12)),
                  ],
                ),
                child: Row(
                  children: [
                    _GlassNavItem(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      selected: idx == 0,
                      onTap: () => context.go('/home'),
                    ),
                    _GlassNavItem(
                      icon: Icons.explore_rounded,
                      label: 'Explore',
                      selected: idx == 1,
                      onTap: () => context.go('/explore'),
                    ),
                    _GlassNavItem(
                      icon: Icons.shield_rounded,
                      label: 'SafeScore',
                      selected: idx == 2,
                      onTap: () => context.go('/safety'),
                    ),
                    _GlassNavItem(
                      icon: Icons.restaurant_menu_rounded,
                      label: 'Restaurants',
                      selected: idx == 3,
                      onTap: () => context.go('/restaurants'),
                    ),
                    _GlassNavItem(
                      icon: Icons.flight_takeoff_rounded,
                      label: 'Trips',
                      selected: idx == 4,
                      onTap: () => context.go('/trips'),
                    ),
                    _GlassNavItem(
                      icon: Icons.person_rounded,
                      label: 'Profile',
                      selected: idx == 5,
                      onTap: () => context.go('/profile'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GlassNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              width: selected ? 60 : 48,
              height: selected ? 60 : 48,
              decoration: BoxDecoration(
                color: selected ? Colors.white.withOpacity(0.14) : Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(16),
                gradient: selected
                    ? const LinearGradient(
                        colors: [Color(0xFF1AFFD5), Color(0xFF00C6A7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF00C6A7).withOpacity(0.28),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset(0, 6),
                        ),
                      ],
              ),
              child: Icon(icon,
                  color: selected ? AppColors.primary : AppColors.textSecondary, size: 24),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
