// lib/screens/safety/city_rank_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../models/models.dart';

class CityRankScreen extends ConsumerStatefulWidget {
  const CityRankScreen({super.key});

  @override
  ConsumerState<CityRankScreen> createState() => _CityRankScreenState();
}

class _CityRankScreenState extends ConsumerState<CityRankScreen> {
  List<String> _selectedDiseases = [];

  @override
  Widget build(BuildContext context) {
    final rankAsync = ref.watch(cityRankProvider(_selectedDiseases));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Safest Cities'),
        backgroundColor: AppColors.surface,
        actions: [
          TextButton.icon(
            onPressed: _showDiseaseFilter,
            icon: Badge(
              isLabelVisible: _selectedDiseases.isNotEmpty,
              label: Text('${_selectedDiseases.length}'),
              child: const Icon(Icons.filter_list_rounded),
            ),
            label: const Text('Filter'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Header summary
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00AA6C), Color(0xFF007A4D)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded,
                    color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Top Safest Cities',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16),
                      ),
                      Text(
                        _selectedDiseases.isEmpty
                            ? 'General safety ranking'
                            : 'Personalized for ${_selectedDiseases.length} condition(s)',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: rankAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (e, _) => Center(
                child: Text('Error: $e',
                    style: const TextStyle(color: AppColors.textSecondary)),
              ),
              data: (cities) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                itemCount: cities.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _CityRankTile(item: cities[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDiseaseFilter() async {
    final diseases = await ref.read(apiServiceProvider).getDiseases();
    final selected = Set<String>.from(_selectedDiseases);

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.95,
          builder: (_, ctrl) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Filter by Condition',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    controller: ctrl,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: diseases
                          .map((d) => FilterChip(
                                label: Text(d.label),
                                selected: selected.contains(d.slug),
                                onSelected: (val) => setLocal(() {
                                  if (val) {
                                    selected.add(d.slug);
                                  } else {
                                    selected.remove(d.slug);
                                  }
                                }),
                                selectedColor: AppColors.primarySurface,
                                checkmarkColor: AppColors.primary,
                              ))
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _selectedDiseases = selected.toList());
                      Navigator.pop(ctx);
                    },
                    child: const Text('Apply Filter'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CityRankTile extends StatelessWidget {
  final CityRankItem item;
  const _CityRankTile({required this.item});

  Color get _statusColor {
    switch (item.status) {
      case 'Safe':
        return AppColors.safe;
      case 'Moderate':
        return AppColors.moderate;
      default:
        return AppColors.unsafe;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTop3 = item.rank <= 3;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: isTop3
            ? Border.all(color: AppColors.moderate.withOpacity(0.5))
            : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
        ],
      ),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isTop3 ? AppColors.moderate : AppColors.background,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '#${item.rank}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: isTop3 ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // City info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.city,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary)),
                Text(item.country,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),

          // Metrics
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(item.score * 100).toInt()}',
                  style: TextStyle(
                    color: _statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'AQI ${item.aqi.toInt()}',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
