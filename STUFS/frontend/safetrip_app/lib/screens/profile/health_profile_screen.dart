// lib/screens/profile/health_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';

class HealthProfileScreen extends ConsumerStatefulWidget {
  const HealthProfileScreen({super.key});

  @override
  ConsumerState<HealthProfileScreen> createState() => _HealthProfileScreenState();
}

class _HealthProfileScreenState extends ConsumerState<HealthProfileScreen> {
  late final TextEditingController _ageController;
  late final TextEditingController _cityController;
  late final TextEditingController _countryController;
  late final TextEditingController _healthConditionsController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).valueOrNull;
    _ageController = TextEditingController(text: user?.age?.toString() ?? '');
    _cityController = TextEditingController(text: user?.city ?? '');
    _countryController = TextEditingController(text: user?.country ?? '');
    _healthConditionsController = TextEditingController(
      text: user?.healthConditions.join(', ') ?? '',
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _healthConditionsController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    final age = int.tryParse(_ageController.text.trim());
    final healthConditions = _healthConditionsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final update = {
      if (age != null) 'age': age,
      'city': _cityController.text.trim().isEmpty ? null : _cityController.text.trim(),
      'country': _countryController.text.trim().isEmpty ? null : _countryController.text.trim(),
      'health_conditions': healthConditions,
    };

    try {
      await ref.read(authProvider.notifier).updateProfile(update);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Health profile saved')),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Health Profile')),
      backgroundColor: AppColors.background,
      body: auth.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(error.toString(), style: const TextStyle(color: AppColors.unsafe)),
          ),
        ),
        data: (user) {
          if (user == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_off_outlined, size: 56, color: AppColors.textHint),
                    const SizedBox(height: 12),
                    const Text('Sign in to edit your health profile', style: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Back'),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Personal information', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _buildField(label: 'Age', controller: _ageController, keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                _buildField(label: 'City', controller: _cityController),
                const SizedBox(height: 12),
                _buildField(label: 'Country', controller: _countryController),
                const SizedBox(height: 24),
                const Text('Health conditions', style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(
                  controller: _healthConditionsController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.surface,
                    labelText: 'Health conditions',
                    hintText: 'Asthma, Diabetes, Allergies',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                const Text('Use commas to separate multiple conditions.', style: TextStyle(color: AppColors.textSecondary)),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: const TextStyle(color: AppColors.unsafe)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _saveProfile,
                    child: _saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Save Health Profile'),
                  ),
                ),
                const SizedBox(height: 18),
                if (user.safetyScore != null) ...[
                  const Divider(color: AppColors.divider),
                  const SizedBox(height: 18),
                  Text('Current safety score', style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Text('${(user.safetyScore! * 100).round()}%', style: const TextStyle(color: AppColors.primary, fontSize: 28, fontWeight: FontWeight.w700)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.surface,
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
      style: const TextStyle(color: Colors.white),
    );
  }
}
