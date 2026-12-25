import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/utils/post_sign_in_navigation.dart';
import 'package:pfe_test/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/auth/presentation/widgets/forgot_password_dialog.dart';
import 'package:pfe_test/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:provider/provider.dart';

import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: AppTheme.errorColor),
        title: const Text('Sign-in failed'),
        content: Text(message),
        actions: [
          TextButton(
            child: const Text('Okay'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (_emailController.text.isEmpty) return _snack('Email is required.');
    if (_passwordController.text.isEmpty) {
      return _snack('Password is required.');
    }
    setState(() => _isSubmitting = true);
    try {
      await context.read<AuthProvider>().signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      await navigateAfterSignIn(context);
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
            'Invalid credentials. Please check the email and password.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) =>
          ForgotPasswordDialog(initialEmail: _emailController.text.trim()),
    );
    if (email == null || !mounted) return;
    _emailController.text = email;
    _snack('If $email has an account, a link to choose a new password is on '
        'its way. Check your spam folder too.');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    var i = 0;
    Widget step(Widget child) =>
        FadeSlideIn.staggered(index: i++, child: child);

    return AuthScaffold(
      children: [
        const SizedBox(height: 24),
        step(const Hero(
          tag: 'app-logo',
          child: Image(
            height: 120,
            width: 120,
            image: AssetImage('assets/icon/logo.png'),
          ),
        )),
        const SizedBox(height: 28),
        step(Text('Welcome back',
            textAlign: TextAlign.center, style: textTheme.headlineMedium)),
        const SizedBox(height: 6),
        step(Text(
            context.select<ClassesProvider, bool>((c) => c.isJoiningByLink)
                ? 'Sign in or sign up to join your class'
                : 'Sign in to continue your coding journey',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium)),
        const SizedBox(height: 32),
        step(AuthTextField(
          controller: _emailController,
          hint: 'Email',
          icon: Icons.alternate_email_rounded,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
        )),
        const SizedBox(height: 14),
        step(AuthTextField(
          controller: _passwordController,
          hint: 'Password',
          icon: Icons.lock_outline_rounded,
          obscure: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _login(),
          autofillHints: const [AutofillHints.password],
        )),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _forgotPassword,
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: 8),
        step(GradientButton(
          label: 'LOG IN',
          icon: Icons.login_rounded,
          isLoading: _isSubmitting,
          onPressed: _login,
        )),
        const SizedBox(height: 24),
        step(const OrDivider()),
        const SizedBox(height: 24),
        step(const GoogleSignInButton()),
        const SizedBox(height: 20),
        step(Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text("Don't have an account?", style: textTheme.bodyMedium),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignupScreen()),
              ),
              child: const Text('Sign up'),
            ),
          ],
        )),
      ],
    );
  }
}
