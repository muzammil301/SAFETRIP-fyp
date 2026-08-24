// lib/screens/auth/login_screen.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../../theme/app_theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String redirectTo;
  final bool startOnSignUp;

  const LoginScreen({
    super.key,
    this.redirectTo = '/profile',
    this.startOnSignUp = false,
  });

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _signInFormKey = GlobalKey<FormState>();
  final _signUpFormKey = GlobalKey<FormState>();
  final _signInEmailCtrl = TextEditingController();
  final _signInPassCtrl = TextEditingController();
  final _signUpNameCtrl = TextEditingController();
  final _signUpUsernameCtrl = TextEditingController();
  final _signUpEmailCtrl = TextEditingController();
  final _signUpPassCtrl = TextEditingController();
  final _signUpAgeCtrl = TextEditingController();
  final _signUpCityCtrl = TextEditingController();
  final _signUpCountryCtrl = TextEditingController();
  bool _signInLoading = false;
  bool _signUpLoading = false;
  bool _obscureSignIn = true;
  bool _obscureSignUp = true;
  bool _rememberMe = true;
  String? _signInError;
  String? _signUpError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.startOnSignUp) {
      _tabController.index = 1;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _signInEmailCtrl.dispose();
    _signInPassCtrl.dispose();
    _signUpNameCtrl.dispose();
    _signUpUsernameCtrl.dispose();
    _signUpEmailCtrl.dispose();
    _signUpPassCtrl.dispose();
    _signUpAgeCtrl.dispose();
    _signUpCityCtrl.dispose();
    _signUpCountryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitSignIn() async {
    if (!_signInFormKey.currentState!.validate()) return;
    setState(() {
      _signInLoading = true;
      _signInError = null;
    });

    try {
      await ref.read(authProvider.notifier).login(
            _signInEmailCtrl.text.trim(),
            _signInPassCtrl.text,
          );
      if (!mounted) return;
      context.go(widget.redirectTo);
    } catch (e) {
      if (!mounted) return;
      setState(() => _signInError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _signInLoading = false);
      }
    }
  }

  Future<void> _submitSignUp() async {
    if (!_signUpFormKey.currentState!.validate()) return;
    setState(() {
      _signUpLoading = true;
      _signUpError = null;
    });

    try {
      await ref.read(authProvider.notifier).register(
            _signUpEmailCtrl.text.trim(),
            _signUpUsernameCtrl.text.trim(),
            _signUpPassCtrl.text,
            fullName: _signUpNameCtrl.text.trim(),
            age: int.tryParse(_signUpAgeCtrl.text.trim()),
            city: _signUpCityCtrl.text.trim().isEmpty ? null : _signUpCityCtrl.text.trim(),
            country: _signUpCountryCtrl.text.trim().isEmpty ? null : _signUpCountryCtrl.text.trim(),
          );
      if (!mounted) return;
      context.go(widget.redirectTo);
    } catch (e) {
      if (!mounted) return;
      setState(() => _signUpError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _signUpLoading = false);
      }
    }
  }

  Future<void> _showForgotPasswordSheet() async {
    final emailCtrl = TextEditingController(text: _signInEmailCtrl.text.trim());
    final formKey = GlobalKey<FormState>();
    bool sending = false;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00C853), Color(0xFF0E5F39)],
                              ),
                            ),
                            child: const Icon(Icons.lock_reset_rounded, color: Colors.white),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Text(
                              'Reset password',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'We will email a secure password reset link to your inbox.',
                        style: TextStyle(color: AppColors.textSecondary, height: 1.5),
                      ),
                      const SizedBox(height: 18),
                      AuthField(
                        controller: emailCtrl,
                        label: 'Email address',
                        hintText: 'you@example.com',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                        validator: (value) => value != null && value.contains('@') ? null : 'Enter a valid email',
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(error!, style: const TextStyle(color: AppColors.unsafe)),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: sending
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setSheetState(() {
                                    sending = true;
                                    error = null;
                                  });
                                  try {
                                    await ref
                                        .read(supabaseAuthServiceProvider)
                                        .sendPasswordResetEmail(emailCtrl.text.trim());
                                    if (!sheetContext.mounted) return;
                                    Navigator.pop(sheetContext);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Password reset email sent')),
                                      );
                                    }
                                  } catch (e) {
                                    setSheetState(() {
                                      error = e.toString().replaceFirst('Exception: ', '');
                                    });
                                  } finally {
                                    if (sheetContext.mounted) {
                                      setSheetState(() => sending = false);
                                    }
                                  }
                                },
                          child: sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Send reset link'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    emailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF05080B), Color(0xFF0B1116), Color(0xFF0F1B14)],
              ),
            ),
          ),
          Positioned(
            top: -90,
            right: -60,
            child: _GlowOrb(color: AppColors.primary.withOpacity(0.32), size: 220),
          ),
          Positioned(
            bottom: -80,
            left: -70,
            child: _GlowOrb(color: const Color(0xFF0E5F39).withOpacity(0.28), size: 200),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00C853), Color(0xFF0E5F39)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withOpacity(0.28),
                                  blurRadius: 30,
                                  offset: const Offset(0, 16),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.shield_rounded, color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SafeTrip',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Premium travel security in one tap.',
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                            ),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: TabBar(
                                    controller: _tabController,
                                    indicatorSize: TabBarIndicatorSize.tab,
                                    indicator: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF00C853), Color(0xFF14A14A)],
                                      ),
                                    ),
                                    labelColor: Colors.white,
                                    unselectedLabelColor: AppColors.textSecondary,
                                    dividerColor: Colors.transparent,
                                    tabs: const [
                                      Tab(text: 'Sign In'),
                                      Tab(text: 'Sign Up'),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 450,
                                  child: TabBarView(
                                    controller: _tabController,
                                    children: [
                                      _SignInForm(
                                        formKey: _signInFormKey,
                                        emailCtrl: _signInEmailCtrl,
                                        passCtrl: _signInPassCtrl,
                                        obscureText: _obscureSignIn,
                                        loading: _signInLoading,
                                        error: _signInError,
                                        rememberMe: _rememberMe,
                                        onRememberMeChanged: (value) => setState(() => _rememberMe = value),
                                        onToggleObscure: () => setState(() => _obscureSignIn = !_obscureSignIn),
                                        onSubmit: _submitSignIn,
                                        onForgotPassword: _showForgotPasswordSheet,
                                      ),
                                      _SignUpForm(
                                        formKey: _signUpFormKey,
                                        fullNameCtrl: _signUpNameCtrl,
                                        usernameCtrl: _signUpUsernameCtrl,
                                        ageCtrl: _signUpAgeCtrl,
                                        cityCtrl: _signUpCityCtrl,
                                        countryCtrl: _signUpCountryCtrl,
                                        emailCtrl: _signUpEmailCtrl,
                                        passCtrl: _signUpPassCtrl,
                                        obscureText: _obscureSignUp,
                                        loading: _signUpLoading,
                                        error: _signUpError,
                                        rememberMe: _rememberMe,
                                        onRememberMeChanged: (value) => setState(() => _rememberMe = value),
                                        onToggleObscure: () => setState(() => _obscureSignUp = !_obscureSignUp),
                                        onSubmit: _submitSignUp,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Session persistence is handled by Supabase and the SafeTrip backend token exchange.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignInForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passCtrl;
  final bool obscureText;
  final bool loading;
  final String? error;
  final bool rememberMe;
  final ValueChanged<bool> onRememberMeChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final VoidCallback onForgotPassword;

  const _SignInForm({
    required this.formKey,
    required this.emailCtrl,
    required this.passCtrl,
    required this.obscureText,
    required this.loading,
    required this.error,
    required this.rememberMe,
    required this.onRememberMeChanged,
    required this.onToggleObscure,
    required this.onSubmit,
    required this.onForgotPassword,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthField(
              controller: emailCtrl,
              label: 'Email address',
              hintText: 'your@email.com',
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.email_outlined,
              validator: (value) => value != null && value.contains('@') ? null : 'Enter a valid email',
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: passCtrl,
              label: 'Password',
              hintText: 'Enter your password',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: obscureText,
              validator: (value) => value != null && value.length >= 6 ? null : 'Password must be at least 6 characters',
              suffix: IconButton(
                icon: Icon(obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.textSecondary),
                onPressed: onToggleObscure,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: rememberMe,
                  onChanged: (value) => onRememberMeChanged(value ?? true),
                  activeColor: AppColors.primary,
                  side: BorderSide(color: Colors.white.withOpacity(0.2)),
                ),
                const Text('Remember me', style: TextStyle(color: Colors.white)),
                const Spacer(),
                TextButton(
                  onPressed: onForgotPassword,
                  child: const Text('Forgot password?'),
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              _ErrorBanner(message: error!),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: loading ? null : onSubmit,
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Sign in'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignUpForm extends ConsumerWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController fullNameCtrl;
  final TextEditingController usernameCtrl;
  final TextEditingController ageCtrl;
  final TextEditingController cityCtrl;
  final TextEditingController countryCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passCtrl;
  final bool obscureText;
  final bool loading;
  final String? error;
  final bool rememberMe;
  final ValueChanged<bool> onRememberMeChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  const _SignUpForm({
    required this.formKey,
    required this.fullNameCtrl,
    required this.usernameCtrl,
    required this.ageCtrl,
    required this.cityCtrl,
    required this.countryCtrl,
    required this.emailCtrl,
    required this.passCtrl,
    required this.obscureText,
    required this.loading,
    required this.error,
    required this.rememberMe,
    required this.onRememberMeChanged,
    required this.onToggleObscure,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthField(
              controller: fullNameCtrl,
              label: 'Full name',
              hintText: 'Jane Doe',
              prefixIcon: Icons.person_outline_rounded,
              validator: (value) => value != null && value.trim().isNotEmpty ? null : 'Enter your name',
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: usernameCtrl,
              label: 'Username',
              hintText: 'janetravels',
              prefixIcon: Icons.alternate_email_rounded,
              validator: (value) => value != null && value.trim().length >= 3 ? null : 'Username must be at least 3 characters',
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: ageCtrl,
              label: 'Age',
              hintText: 'e.g. 30',
              keyboardType: TextInputType.number,
              prefixIcon: Icons.cake_outlined,
              validator: (value) => value == null || value.trim().isEmpty || int.tryParse(value) != null ? null : 'Enter a valid age',
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: cityCtrl,
              label: 'City',
              hintText: 'e.g. London',
              prefixIcon: Icons.location_city_outlined,
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: countryCtrl,
              label: 'Country',
              hintText: 'e.g. United Kingdom',
              prefixIcon: Icons.public_outlined,
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: emailCtrl,
              label: 'Email address',
              hintText: 'you@example.com',
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.email_outlined,
              validator: (value) => value != null && value.contains('@') ? null : 'Enter a valid email',
            ),
            const SizedBox(height: 12),
            AuthField(
              controller: passCtrl,
              label: 'Password',
              hintText: 'At least 6 characters',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: obscureText,
              validator: (value) => value != null && value.length >= 6 ? null : 'Password must be at least 6 characters',
              suffix: IconButton(
                icon: Icon(obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: AppColors.textSecondary),
                onPressed: onToggleObscure,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: rememberMe,
                  onChanged: (value) => onRememberMeChanged(value ?? true),
                  activeColor: AppColors.primary,
                  side: BorderSide(color: Colors.white.withOpacity(0.2)),
                ),
                const Expanded(
                  child: Text(
                    'Remember me on this device',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 10),
              _ErrorBanner(message: error!),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: loading ? null : onSubmit,
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Create account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final TextInputType? keyboardType;
  final IconData prefixIcon;
  final bool obscureText;
  final Widget? suffix;
  final String? Function(String?)? validator;

  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.hintText,
    required this.prefixIcon,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          style: const TextStyle(
            color: AppColors.textPrimaryLight,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(prefixIcon, color: AppColors.primary),
            suffixIcon: suffix,
            hintStyle: const TextStyle(color: AppColors.textHintLight),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.unsafe.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.unsafe.withOpacity(0.35)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.white, height: 1.4),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;

  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withOpacity(0.0)],
        ),
      ),
    );
  }
}
