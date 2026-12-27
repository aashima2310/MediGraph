import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/language.dart';
import '../../core/config.dart';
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
  bool _createAccount = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _fullName.dispose();
    _phone.dispose();
    super.dispose();
  }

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
        final response = await client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          emailRedirectTo: AppConfig.authRedirectUrl,
          data: {
            'full_name': _fullName.text.trim(),
            if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
          },
        );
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
