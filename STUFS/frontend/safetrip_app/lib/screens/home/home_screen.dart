// lib/screens/home/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/stat_chip.dart';
import '../../widgets/status_pill.dart';
import '../../widgets/safe_gauge.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final user = auth.valueOrNull;
    final cityName = user?.city?.trim().isNotEmpty == true ? user!.city! : 'Dubai';
    final cityEnvironment = ref.watch(cityEnvironmentProvider(cityName));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                      ),
                      child: const Icon(Icons.flight_takeoff_rounded, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Good evening', style: AppTextStyles.caption),
                          const SizedBox(height: 2),
                          Text(
                            'Welcome back${user != null ? ', ${user.displayName}' : ''}',
                            style: AppTextStyles.heading.copyWith(fontSize: 18),
                          ),
                        ],
                      ),
                    ),
                    _HeaderIcon(icon: Icons.search_rounded, onTap: () => context.push('/search')),
                    const SizedBox(width: 8),
                    _HeaderIcon(icon: Icons.notifications_none_rounded, onTap: () {}),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => context.push('/profile'),
                      borderRadius: BorderRadius.circular(999),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        backgroundImage: user?.avatarUrl?.isNotEmpty == true
                            ? NetworkImage(user!.avatarUrl!) as ImageProvider
                            : null,
                        child: user?.avatarUrl?.isNotEmpty == true
                            ? null
                            : Text(
                                user?.initials ?? 'U',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (user != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
                  child: AppCard(
                    padding: const EdgeInsets.all(18),
                    onTap: () => context.push('/profile'),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.primarySurface,
                          backgroundImage: user.avatarUrl?.isNotEmpty == true
                              ? NetworkImage(user.avatarUrl!) as ImageProvider
                              : null,
                          child: user.avatarUrl?.isNotEmpty == true
                              ? null
                              : Text(
                                  user.initials,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Your profile', style: AppTextStyles.caption),
                              const SizedBox(height: 6),
                              Text(user.displayName, style: AppTextStyles.heading.copyWith(fontSize: 18)),
                              const SizedBox(height: 6),
                              Text(
                                user.bio?.isNotEmpty == true ? user.bio! : 'Tap to manage account, trips and saved places',
                                style: AppTextStyles.body.copyWith(fontSize: 13),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppCard(
                  padding: const EdgeInsets.all(18),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 380;
                      return isNarrow
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Check city safety', style: AppTextStyles.heading.copyWith(fontSize: 18)),
                                const SizedBox(height: 8),
                                Text('Real-time AQI, weather, crime and health insights.', style: AppTextStyles.body.copyWith(fontSize: 13)),
                                const SizedBox(height: 14),
                                Row(
                                  children: const [
                                    StatusPill(label: 'AI powered', color: AppColors.primary, icon: Icons.auto_awesome_rounded),
                                    SizedBox(width: 8),
                                    StatusPill(label: 'Live', color: AppColors.warning, icon: Icons.offline_bolt_rounded),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                AppButton(label: 'Check safety', onPressed: () => context.push('/safety')),
                                const SizedBox(height: 16),
                                Center(child: SizedBox(width: 118, child: SafeGauge(value: 0.84, size: 118))),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Check city safety', style: AppTextStyles.heading.copyWith(fontSize: 18)),
                                      const SizedBox(height: 8),
                                      Text('Real-time AQI, weather, crime and health insights.', style: AppTextStyles.body.copyWith(fontSize: 13)),
                                      const SizedBox(height: 14),
                                      Row(
                                        children: const [
                                          StatusPill(label: 'AI powered', color: AppColors.primary, icon: Icons.auto_awesome_rounded),
                                          SizedBox(width: 8),
                                          StatusPill(label: 'Live', color: AppColors.warning, icon: Icons.offline_bolt_rounded),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      AppButton(label: 'Check safety', onPressed: () => context.push('/safety')),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                const SizedBox(width: 118, child: SafeGauge(value: 0.84, size: 118)),
                              ],
                            );
                    },
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        'Live conditions for $cityName',
                        style: AppTextStyles.caption.copyWith(fontSize: 12),
                      ),
                    ),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 1.05,
                      children: cityEnvironment.when(
                        data: (result) => [
                          StatChip(
                            label: 'AQI',
                            value: result.aqi.toStringAsFixed(0),
                            icon: Icons.air_rounded,
                            color: result.aqi <= 50 ? AppColors.primary : AppColors.warning,
                          ),
                          StatChip(
                            label: 'Weather',
                            value: '${result.weather.temp.toStringAsFixed(0)}°C',
                            icon: Icons.thermostat_rounded,
                            color: AppColors.primary,
                          ),
                          StatChip(
                            label: 'Crime',
                            value: result.crimeIndex.toStringAsFixed(0),
                            icon: Icons.shield_rounded,
                          ),
                          StatChip(
                            label: 'Source',
                            value: result.aqiSource.contains('live') ? 'Live' : 'Cached',
                            icon: Icons.health_and_safety_rounded,
                          ),
                        ],
                        loading: () => [
                          const StatChip(label: 'AQI', value: '—', icon: Icons.air_rounded),
                          const StatChip(label: 'Weather', value: '—', icon: Icons.thermostat_rounded),
                          const StatChip(label: 'Crime', value: 'Low', icon: Icons.shield_rounded),
                          const StatChip(label: 'Health', value: 'Checking', icon: Icons.health_and_safety_rounded),
                        ],
                        error: (_, __) => [
                          const StatChip(label: 'AQI', value: '—', icon: Icons.air_rounded),
                          const StatChip(label: 'Weather', value: '—', icon: Icons.thermostat_rounded),
                          const StatChip(label: 'Crime', value: 'Low', icon: Icons.shield_rounded),
                          const StatChip(label: 'Health', value: 'Pending', icon: Icons.health_and_safety_rounded),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(16),
                        onTap: () => context.push('/flights'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.flight_takeoff_rounded, color: AppColors.primary),
                            const SizedBox(height: 12),
                            Text('Flights', style: AppTextStyles.heading.copyWith(fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('Search tailored routes', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(16),
                        onTap: () => context.push('/restaurants'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary),
                            const SizedBox(height: 12),
                            Text('Restaurants', style: AppTextStyles.heading.copyWith(fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('Verified local picks', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 88)),
          ],
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textPrimary, size: 20),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.elevated,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 18),
            const SizedBox(width: 8),
            Text(label, style: AppTextStyles.body.copyWith(color: AppColors.textPrimary, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

