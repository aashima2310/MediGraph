import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/language.dart';
import '../../core/config.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/controls.dart';
import '../../widgets/hero_illustration.dart';
import '../../widgets/language_selector.dart';
import '../../widgets/screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.welcomeGradient),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const Text(
                    'MediGraph',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 346),
                      child: const HeroIllustration(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    tr(context, 'Your family’s health story, in one place'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(context, 'Add reports. Ask questions. See the proof.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  const SizedBox(height: 26),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.violet,
                      minimumSize: const Size(0, 54),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => context.push(AppRoutes.signIn),
                    child: Text(tr(context, 'Get started')),
                  ),
                  const SizedBox(height: 16),
                  const OnboardingLanguageSelector(),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _age = TextEditingController();
  final _heightCm = TextEditingController();
  final _weightKg = TextEditingController();
  final _allergies = TextEditingController();
  final _conditions = TextEditingController();
  String _gender = '';
  String _bloodGroup = '';
  bool _createAccount = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _fullName,
      _phone,
      _age,
      _heightCm,
      _weightKg,
      _allergies,
      _conditions,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  ProfileDetails _healthDetailsFromForm() => ProfileDetails(
    age: int.tryParse(_age.text.trim()),
    gender: _gender,
    heightCm: double.tryParse(_heightCm.text.trim()),
    weightKg: double.tryParse(_weightKg.text.trim()),
    bloodGroup: _bloodGroup,
    allergies: _allergies.text.trim(),
    conditions: _conditions.text.trim(),
  );

  Future<void> _submit() async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      if (AppConfig.useMock) {
        context.go(AppRoutes.home);
      } else {
        setState(() => _error = 'Supabase is not configured for this build.');
      }
      return;
    }
    if (_email.text.trim().isEmpty ||
        _password.text.length < 8 ||
        (_createAccount && _fullName.text.trim().isEmpty)) {
      setState(
        () => _error = _createAccount
            ? 'Enter your full name, email, and a password with at least 8 characters.'
            : 'Enter your email and a password with at least 8 characters.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_createAccount) {
        final age = int.tryParse(_age.text.trim());
        final height = double.tryParse(_heightCm.text.trim());
        final weight = double.tryParse(_weightKg.text.trim());
        if (_age.text.trim().isNotEmpty &&
            (age == null || age < 0 || age > 130)) {
          setState(() => _error = 'Enter a valid age (0–130).');
          return;
        }
        if (_heightCm.text.trim().isNotEmpty &&
            (height == null || height <= 0 || height > 300)) {
          setState(() => _error = 'Enter a valid height in cm.');
          return;
        }
        if (_weightKg.text.trim().isNotEmpty &&
            (weight == null || weight <= 0 || weight > 500)) {
          setState(() => _error = 'Enter a valid weight in kg.');
          return;
        }
        final health = _healthDetailsFromForm();
        final response = await client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          emailRedirectTo: AppConfig.authRedirectUrl,
          data: {
            'full_name': _fullName.text.trim(),
            if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
            if (health.age != null) 'age': health.age,
            if (health.gender.isNotEmpty) 'gender': health.gender,
            if (health.heightCm != null) 'height_cm': health.heightCm,
            if (health.weightKg != null) 'weight_kg': health.weightKg,
            if (health.bloodGroup.isNotEmpty) 'blood_group': health.bloodGroup,
            if (health.allergies.isNotEmpty) 'allergies': health.allergies,
            if (health.conditions.isNotEmpty) 'conditions': health.conditions,
          },
        );
        if (response.session != null && health.hasHealthBasics) {
          final db = ref.read(databaseRepositoryProvider);
          if (db != null) {
            final list = await db.profiles();
            if (list.isNotEmpty) {
              await db.saveProfileDetails(list.first.id, health);
            }
          }
        }
        if (response.session == null && mounted) {
          setState(
            () => _error =
                'Check your email to confirm your account, then sign in.',
          );
        } else if (mounted) {
          context.go(AppRoutes.home);
        }
      } else {
        await client.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (mounted) context.go(AppRoutes.home);
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not connect. Check your project URL and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    final client = ref.read(supabaseClientProvider);
    if (client == null) {
      setState(() => _error = 'Configure Supabase to use Google sign-in.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.authRedirectUrl,
      );
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Google sign-in could not start. Check Google provider settings in Supabase.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final client = ref.read(supabaseClientProvider);
    if (client == null || _email.text.trim().isEmpty) {
      setState(() => _error = 'Enter your email first.');
      return;
    }
    try {
      await client.auth.resetPasswordForEmail(
        _email.text.trim(),
        redirectTo: AppConfig.authRedirectUrl,
      );
      if (mounted) setState(() => _error = 'Password reset email sent.');
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'Sign in',
    subtitle: 'Open your family’s records',
    icon: Icons.person_outline,
    back: true,
    showNavigation: false,
    children: [
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              _createAccount ? 'Create your account' : 'Welcome back',
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              tr(
                context,
                _createAccount
                    ? 'Create an account to save your records.'
                    : 'Sign in to open your family records.',
              ),
              style: AppTextStyles.cardSubtitle,
            ),
            const SizedBox(height: AppSpacing.gap),
            if (_createAccount) ...[
              AppInput(
                label: 'Full name',
                controller: _fullName,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.gap),
              AppInput(
                label: 'Phone number (optional)',
                controller: _phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSpacing.gap),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppRadii.input),
                  border: Border.all(color: AppColors.lilac),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr(context, 'Basic health details (optional)'),
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(
                        context,
                        'Helps personalize reference ranges and doctor visit summaries.',
                      ),
                      style: AppTextStyles.cardSubtitle,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppInput(
                            label: 'Age',
                            controller: _age,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _gender.isEmpty ? null : _gender,
                            decoration: InputDecoration(
                              labelText: tr(context, 'Gender'),
                            ),
                            items: [
                              for (final g in const [
                                'Female',
                                'Male',
                                'Other',
                                'Prefer not to say',
                              ])
                                DropdownMenuItem(
                                  value: g,
                                  child: Text(tr(context, g)),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _gender = v ?? ''),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppInput(
                            label: 'Height (cm)',
                            controller: _heightCm,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppInput(
                            label: 'Weight (kg)',
                            controller: _weightKg,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    if (_healthDetailsFromForm().bmi case final bmi?) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            'BMI: $bmi (${_healthDetailsFromForm().bmiLabel})',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _bloodGroup.isEmpty ? null : _bloodGroup,
                      decoration: InputDecoration(
                        labelText: tr(context, 'Blood group'),
                      ),
                      items: [
                        for (final bg in const [
                          'A+',
                          'A-',
                          'B+',
                          'B-',
                          'AB+',
                          'AB-',
                          'O+',
                          'O-',
                        ])
                          DropdownMenuItem(value: bg, child: Text(bg)),
                      ],
                      onChanged: (v) => setState(() => _bloodGroup = v ?? ''),
                    ),
                    const SizedBox(height: 10),
                    AppInput(
                      label: 'Allergies (optional)',
                      hint: 'e.g. Penicillin, Dust',
                      controller: _allergies,
                    ),
                    const SizedBox(height: 10),
                    AppInput(
                      label: 'Existing conditions (optional)',
                      hint: 'e.g. Diabetes, Thyroid, BP',
                      controller: _conditions,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.gap),
            ],
            AppInput(
              label: 'Email',
              hint: 'you@example.com',
              controller: _email,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.gap),
            AppInput(
              label: 'Password',
              controller: _password,
              obscureText: !_showPassword,
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  _showPassword ? Icons.visibility_off : Icons.visibility,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.gap),
            PrimaryButton(
              label: _busy
                  ? 'Please wait…'
                  : _createAccount
                  ? 'Sign up'
                  : 'Sign in',
              onPressed: _busy ? null : _submit,
            ),
            if (!_createAccount)
              TextButton(
                onPressed: _busy ? null : _resetPassword,
                child: const Text('Forgot password?'),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _google,
              icon: const Icon(Icons.account_circle_outlined),
              label: const Text('Continue with Google'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _createAccount = !_createAccount;
                      _error = null;
                    }),
              child: Text(
                _createAccount
                    ? 'Already have an account? Sign in'
                    : 'New to MediGraph? Create account',
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ],
        ),
      ),
      if (!AppConfig.supabaseEnabled)
        Text(
          'Supabase is not configured. Demo access is available below.',
          textAlign: TextAlign.center,
          style: AppTextStyles.cardSubtitle,
        ),
      if (!AppConfig.supabaseEnabled)
        OutlineButton(
          label: 'Explore demo',
          onPressed: () => context.go(AppRoutes.home),
        ),
    ],
  );
}

class EnterCodeScreen extends StatefulWidget {
  const EnterCodeScreen({super.key});
  @override
  State<EnterCodeScreen> createState() => _EnterCodeScreenState();
}

class _EnterCodeScreenState extends State<EnterCodeScreen> {
  final _code = TextEditingController();
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'Enter code',
    subtitle: 'Continue to the demo',
    icon: Icons.pin_outlined,
    back: true,
    children: [
      AppInput(
        label: 'Code',
        controller: _code,
        onChanged: (_) => setState(() {}),
      ),
      PrimaryButton(
        label: 'Continue',
        onPressed: _code.text.trim().isEmpty
            ? null
            : () => context.go(AppRoutes.home),
      ),
      Text(
        tr(
          context,
          'This is a demo entry screen. No code is sent or verified.',
        ),
      ),
    ],
  );
}
