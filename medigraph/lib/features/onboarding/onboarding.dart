import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/language.dart';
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

// These screens are a local demo of the requested sign-in UI.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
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
            const SectionTitle('Welcome back'),
            const SizedBox(height: AppSpacing.small),
            Text(
              tr(context, 'Enter your email to continue.'),
              style: AppTextStyles.cardSubtitle,
            ),
            const SizedBox(height: AppSpacing.gap),
            AppInput(
              label: 'Email',
              hint: 'asha@example.com',
              controller: _email,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.gap),
            PrimaryButton(
              label: 'Continue',
              onPressed: _email.text.trim().isEmpty
                  ? null
                  : () => context.push(AppRoutes.enterCode),
            ),
          ],
        ),
      ),
      Text(
        tr(context, 'Demo sign-in uses local sample data.'),
        textAlign: TextAlign.center,
        style: AppTextStyles.cardSubtitle,
      ),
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
