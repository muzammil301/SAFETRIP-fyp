// lib/screens/explore/explore_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/property_card.dart';
import '../../widgets/shimmer_loader.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _tabs = const ['All', 'Hotels', 'Restaurants', 'Attractions'];
  final _types = [null, 'hotel', 'restaurant', 'attraction'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Explore'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () => context.push('/search'),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: _types.map((type) => _PropertyGrid(type: type)).toList(),
      ),
    );
  }
}

class _PropertyGrid extends ConsumerWidget {
  final String? type;
  const _PropertyGrid({this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = PropertyQueryParams(type: type, page: 1);
    final propsAsync = ref.watch(propertiesProvider(params));

    return propsAsync.when(
      loading: () => GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, childAspectRatio: 0.72, crossAxisSpacing: 12, mainAxisSpacing: 12,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => const ShimmerCard(width: double.infinity, height: 220),
      ),
      error: (_, __) => const Center(
          child: Text('Failed to load', style: TextStyle(color: AppColors.textSecondary))),
      data: (data) {
        final list = (data['items'] as List).cast<Map<String, dynamic>>();
        if (list.isEmpty) return const Center(child: Text('No properties found'));
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, childAspectRatio: 0.72,
            crossAxisSpacing: 12, mainAxisSpacing: 12,
          ),
          itemCount: list.length,
          itemBuilder: (_, i) => PropertyCard(data: list[i]),
        );
      },
    );
  }
}
