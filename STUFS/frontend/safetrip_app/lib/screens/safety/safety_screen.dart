// lib/screens/safety/safety_screen.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../theme/app_theme.dart';
import '../../models/models.dart';

class SafetyScreen extends ConsumerStatefulWidget {
  const SafetyScreen({super.key});

  @override
  ConsumerState<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends ConsumerState<SafetyScreen> {
  final _cityCtrl = TextEditingController();
  final _focusNode = FocusNode();

  List<String> _allCities = [];
  String _selectedCity = '';
  bool _citiesLoading = true;
  bool _citiesLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    try {
      final cities = await ref.read(apiServiceProvider).getCities();
      if (!mounted) return;
      setState(() {
        _allCities = cities;
        _citiesLoadFailed = false;
        _citiesLoading = false;
      });
      return;
    } catch (_) {
      // Fall through to try local asset fallback
    }

    try {
      final raw = await rootBundle.loadString('assets/data/cities.json');
      final decoded = jsonDecode(raw);
      final cleaned = decoded is List
          ? decoded
              .whereType<String>()
              .map((city) => city.trim())
              .where((city) => city.isNotEmpty)
              .toList()
          : <String>[];
      if (!mounted) return;
      setState(() {
        _allCities = cleaned;
        _citiesLoadFailed = false;
        _citiesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _citiesLoadFailed = true;
        _citiesLoading = false;
      });
    }
  }

  String _resolveCityName(String input) {
    final typed = input.trim();
    if (typed.isEmpty) {
      return _selectedCity.trim();
    }

    final exactMatch =
        _allCities.where((city) => city.toLowerCase() == typed.toLowerCase());
    if (exactMatch.isNotEmpty) {
      return exactMatch.first;
    }

    final fuzzyMatch = _allCities
        .where((city) => city.toLowerCase().contains(typed.toLowerCase()));
    if (fuzzyMatch.isNotEmpty) {
      return fuzzyMatch.first;
    }

    return typed;
  }

  Future<void> _predict() async {
    final cityName = _resolveCityName(_cityCtrl.text);

    if (cityName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a city')),
      );
      return;
    }

    final diseases =
        ref.read(diseasesProvider).whenOrNull(data: (list) => list) ?? [];
    final selected =
        diseases.where((d) => d.isSelected).map((d) => d.slug).toList();

    setState(() {
      _selectedCity = cityName;
      _cityCtrl.text = cityName;
    });
    await ref.read(safetyProvider.notifier).predict(cityName, selected);
    if (mounted) context.push('/safety/result');
  }

  @override
  Widget build(BuildContext context) {
    final diseasesAsync = ref.watch(diseasesProvider);
    final safetyState = ref.watch(safetyProvider);
    final isLoading = safetyState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: AppColors.surface,
            title: const Text('SafeScore'),
            actions: [
              TextButton.icon(
                onPressed: () => context.push('/safety/rank'),
                icon: const Icon(Icons.leaderboard_rounded, size: 18),
                label: const Text('Rankings'),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header card ──────────────────────────────────────
                  _HeaderCard(),
                  const SizedBox(height: 24),

                  // ── Step 1: City ────────────────────────────────────
                  const _StepLabel(number: 1, label: 'Choose your destination'),
                  const SizedBox(height: 10),
                  _CitySearchField(
                    controller: _cityCtrl,
                    focusNode: _focusNode,
                    cities: _allCities,
                    isLoading: _citiesLoading,
                    selectedCity: _selectedCity,
                    onSelected: (city) {
                      setState(() {
                        _selectedCity = city;
                        _cityCtrl.text = city;
                      });
                      _focusNode.unfocus();
                    },
                  ),
                  if (_citiesLoadFailed) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'City suggestions could not be loaded. You can still type a city name manually.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // ── Step 2: Health conditions ────────────────────────
                  const _StepLabel(
                      number: 2, label: 'Any health conditions? (optional)'),
                  const SizedBox(height: 6),
                  const Text(
                    'Select conditions to get personalized risk analysis',
                    style:
                        TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),

                  diseasesAsync.when(
                    loading: () => const Center(
                        child: Padding(
                      padding: EdgeInsets.all(20),
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    )),
                    error: (_, __) => const Text('Failed to load conditions'),
                    data: (diseases) => _DiseaseSelector(diseases: diseases),
                  ),

                  const SizedBox(height: 32),

                  // ── Submit ───────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : _predict,
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.shield_rounded, size: 20),
                      label: Text(isLoading ? 'Analyzing...' : 'Get SafeScore'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Header Card ───────────────────────────────────────────────────────────────

class _HeaderCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black,
        border: Border.all(color: Colors.white, width: 1.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Safety Analysis',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Live AQI, weather & crime data\nML model with 64 features',
                  style:
                      TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black,
                  border: Border.all(color: Colors.white, width: 1.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_rounded,
                    color: Colors.white, size: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Step Label ────────────────────────────────────────────────────────────────

class _StepLabel extends StatelessWidget {
  final int number;
  final String label;
  const _StepLabel({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

// ── City Search Field ─────────────────────────────────────────────────────────

class _CitySearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> cities;
  final bool isLoading;
  final String selectedCity;
  final ValueChanged<String> onSelected;

  const _CitySearchField({
    required this.controller,
    required this.focusNode,
    required this.cities,
    required this.isLoading,
    required this.selectedCity,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      displayStringForOption: (option) => option,
      optionsBuilder: (textValue) {
        final query = textValue.text.trim().toLowerCase();
        if (query.isEmpty || cities.isEmpty) {
          return const Iterable<String>.empty();
        }

        final prefixMatches =
            cities.where((city) => city.toLowerCase().startsWith(query));
        final fuzzyMatches = cities.where((city) =>
            !city.toLowerCase().startsWith(query) &&
            city.toLowerCase().contains(query));

        return <String>[
          ...prefixMatches,
          ...fuzzyMatches,
        ].take(8);
      },
      onSelected: onSelected,
      fieldViewBuilder:
          (context, fieldController, fieldFocusNode, onFieldSubmitted) {
        return TextFormField(
          controller: fieldController,
          focusNode: fieldFocusNode,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            hintText: 'e.g. Dubai, London, Tokyo...',
            prefixIcon:
                const Icon(Icons.location_on_rounded, color: AppColors.primary),
            suffixIcon: selectedCity.isNotEmpty
                ? const Icon(Icons.check_circle_rounded, color: AppColors.safe)
                : isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ))
                    : null,
          ),
          onFieldSubmitted: (_) => onFieldSubmitted(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        final optionsList = options.toList();

        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: Colors.black,
            elevation: 10,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: optionsList.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No matching cities',
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: optionsList.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: Colors.white24,
                      ),
                      itemBuilder: (_, i) {
                        final city = optionsList[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_city_rounded,
                              color: AppColors.primary, size: 18),
                          title: Text(
                            city,
                            style: const TextStyle(
                                fontSize: 14, color: Colors.white),
                          ),
                          onTap: () => onSelected(city),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}

// ── Disease Selector ──────────────────────────────────────────────────────────

class _DiseaseSelector extends ConsumerStatefulWidget {
  final List<DiseaseInfo> diseases;
  const _DiseaseSelector({required this.diseases});

  @override
  ConsumerState<_DiseaseSelector> createState() => _DiseaseSelectorState();
}

class _DiseaseSelectorState extends ConsumerState<_DiseaseSelector> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final visibleList =
        _expanded ? widget.diseases : widget.diseases.take(12).toList();
    final selectedCount = widget.diseases.where((d) => d.isSelected).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedCount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '$selectedCount condition${selectedCount > 1 ? 's' : ''} selected',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: visibleList
              .map((d) => FilterChip(
                    label: Text(d.label, style: const TextStyle(fontSize: 12)),
                    selected: d.isSelected,
                    onSelected: (val) => setState(() => d.isSelected = val),
                    backgroundColor: Colors.black,
                    selectedColor: Colors.black,
                    checkmarkColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 1),
                    labelStyle: TextStyle(
                      color: Colors.white,
                      fontWeight:
                          d.isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ))
              .toList(),
        ),
        if (widget.diseases.length > 12) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                size: 18),
            label: Text(
              _expanded
                  ? 'Show less'
                  : 'Show all ${widget.diseases.length} conditions',
            ),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          ),
        ],
      ],
    );
  }
}
