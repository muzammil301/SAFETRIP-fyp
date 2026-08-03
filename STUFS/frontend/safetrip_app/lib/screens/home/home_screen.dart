// lib/screens/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/property_card.dart';
import '../../widgets/shimmer_loader.dart';
import '../../widgets/safe_gauge.dart';
import '../../widgets/horizontal_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ────────────────────────────────────────────────────
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: AppColors.surface,
            elevation: 0,
            centerTitle: false,
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2AF598), Color(0xFF00C6A7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x332AF598),
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.flight_takeoff_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                const Text('SafeTrip',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        fontFamily: 'Poppins')),
              ],
            ),
            actions: [
              _DarkIconButton(
                icon: Icons.search_rounded,
                onTap: () => context.push('/search'),
              ),
              _DarkIconButton(
                icon: Icons.notifications_outlined,
                onTap: () {},
              ),
            ],
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Greeting + header ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1E8FFF), Color(0xFF6A68FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 12)),
                          ],
                        ),
                        child: const Icon(Icons.person, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Good evening,', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontFamily: 'Poppins')),
                            SizedBox(height: 4),
                            Text('User Name', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                          ],
                        ),
                      ),
                      _DarkIconButton(
                        icon: Icons.notifications_outlined,
                        onTap: () => context.push('/notifications'),
                      ),
                      _DarkIconButton(
                        icon: Icons.search_rounded,
                        onTap: () => context.push('/search'),
                      ),
                    ],
                  ),
                ),

                // ── AI SafeScore Hero ─────────────────────────────────
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.surface.withOpacity(0.95), AppColors.surface.withOpacity(0.76)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 22, offset: Offset(0, 14))],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Check City Safety Score', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                            const SizedBox(height: 8),
                            const Text('Real-time AQI, weather & crime analysis', style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontFamily: 'Poppins')),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00C853).withOpacity(0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.check_circle, color: Color(0xFF00C853), size: 16),
                                  SizedBox(width: 8),
                                  Text('AI Powered', style: TextStyle(color: Color(0xFF00C853), fontSize: 12, fontFamily: 'Poppins')),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      const SizedBox(
                        width: 130,
                        child: SafeGauge(value: 0.84, size: 130),
                      ),
                    ],
                  ),
                ),

                // ── Key safety points ─────────────────────────────────
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SmallMetric(icon: Icons.cloud, label: 'AQI', value: '8.4'),
                      _SmallMetric(icon: Icons.thermostat, label: 'Weather', value: '32°F'),
                      _SmallMetric(icon: Icons.shield, label: 'Crime', value: 'Low'),
                      _SmallMetric(icon: Icons.health_and_safety, label: 'Health', value: 'No Risk'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Recommended Flights ───────────────────────────────
                const _SectionHeader(title: 'Recommended Safe Flights', actionLabel: 'See all', onActionRoute: '/flights'),
                SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    separatorBuilder: (_,__) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => HorizontalCard(
                      title: 'JFK → LAX',
                      subtitle: 'Safe Score: High  •  Dep 08:30',
                      imageUrl: 'https://picsum.photos/400/200?image=10',
                      onTap: () => context.push('/flights'),
                    ),
                    itemCount: 4,
                  ),
                ),

                const SizedBox(height: 14),
                const _SectionHeader(title: 'Verified Restaurants', actionLabel: 'See all', onActionRoute: '/restaurants'),
                SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    separatorBuilder: (_,__) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => HorizontalCard(
                      title: 'Green Sprout Bistro',
                      subtitle: 'Safe Score: 8.9',
                      imageUrl: 'https://picsum.photos/400/200?image=30',
                      onTap: () => context.push('/restaurants'),
                    ),
                    itemCount: 6,
                  ),
                ),

                const SizedBox(height: 14),
                const _SectionHeader(title: 'Popular Destinations'),
                SizedBox(
                  height: 170,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    separatorBuilder: (_,__) => const SizedBox(width: 14),
                    itemBuilder: (_, i) => HorizontalCard(
                      title: ['Dubai','London','New York','Tokyo'][i % 4],
                      subtitle: 'Safe Score: ${8 + i / 10}',
                      imageUrl: 'https://picsum.photos/400/200?image=${40+i}',
                      onTap: () => context.push('/explore'),
                    ),
                    itemCount: 4,
                  ),
                ),

                const SizedBox(height: 16),
                // ── Quick actions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _QuickAction(icon: Icons.hotel, label: 'Hotels', onTap: () => context.push('/explore')),
                      _QuickAction(icon: Icons.flight, label: 'Flights', onTap: () => context.push('/flights')),
                      _QuickAction(icon: Icons.restaurant, label: 'Restaurants', onTap: () => context.push('/restaurants')),
                      _QuickAction(icon: Icons.place, label: 'Attractions', onTap: () => context.push('/explore')),
                      _QuickAction(icon: Icons.shield, label: 'SafeScore', onTap: () => context.push('/safety')),
                    ],
                  ),
                ),

                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _DarkIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: AppColors.surface.withOpacity(0.16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

// ── Hero Search Bar ───────────────────────────────────────────────────────────

class _HeroSearchBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/search'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Where do you want to go?',
                    style: TextStyle(
                      color: AppColors.textHint,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.tune_rounded, color: AppColors.primary, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _SmallMetric({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(height: 8),
            Text(value,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _QuickAction({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4A3AFF), Color(0xFF1ECDFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(color: Color(0x2200C6A7), blurRadius: 20, offset: Offset(0, 12)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontFamily: 'Poppins')),
        ],
      ),
    );
  }
}

// ── Category Row ─────────────────────────────────────────────────────────────

class _CategoryRow extends StatelessWidget {
  const _CategoryRow();

  static const _categories = [
    {'icon': Icons.hotel_rounded,       'label': 'Hotels',       'color': 0xFF00AA6C, 'type': 'hotel'},
    {'icon': Icons.restaurant_rounded,  'label': 'Restaurants',  'color': 0xFFFF6B35, 'type': 'restaurant'},
    {'icon': Icons.attractions_rounded, 'label': 'Attractions',  'color': 0xFF7C4DFF, 'type': 'attraction'},
    {'icon': Icons.shield_rounded,      'label': 'SafeScore',    'color': 0xFF00BCD4, 'type': 'safety'},
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemCount: _categories.length,
        itemBuilder: (context, i) {
          final cat = _categories[i];
          final color = Color(cat['color'] as int);
          return GestureDetector(
            onTap: () {
              if (cat['type'] == 'safety') {
                context.go('/safety');
              } else {
                context.go('/explore');
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(cat['icon'] as IconData, color: color, size: 26),
                ),
                const SizedBox(height: 6),
                Text(
                  cat['label'] as String,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final String? onActionRoute;

  const _SectionHeader({
    required this.title,
    this.actionLabel,
    this.onActionRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          if (actionLabel != null)
            GestureDetector(
              onTap: () => context.go(onActionRoute!),
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Property Horizontal Row ───────────────────────────────────────────────────

class _PropertyRow extends ConsumerWidget {
  final String type;
  const _PropertyRow({required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final props = ref.watch(
      propertiesProvider(PropertyQueryParams(type: type, page: 1)),
    );

    return SizedBox(
      height: 230,
      child: props.when(
        loading: () => ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => const ShimmerCard(width: 190, height: 230),
        ),
        error: (_, __) => const Center(
          child: Text('Failed to load', style: TextStyle(color: AppColors.textSecondary)),
        ),
        data: (data) {
          final list = (data['items'] as List)
              .map((e) => e as Map<String, dynamic>)
              .toList();
          if (list.isEmpty) return const SizedBox();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => PropertyCard(data: list[i]),
          );
        },
      ),
    );
  }
}

// ── SafeScore Promo Banner ─────────────────────────────────────────────────────

class _SafeScorePromo extends StatelessWidget {
  const _SafeScorePromo();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/safety'),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00AA6C), Color(0xFF007A4D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '✨ AI-Powered',
                      style: TextStyle(
                          color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check City\nSafety Score',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Real-time AQI, weather &\ncrime analysis',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Check Now →',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.shield_rounded, color: Colors.white, size: 80),
          ],
        ),
      ),
    );
  }
}
