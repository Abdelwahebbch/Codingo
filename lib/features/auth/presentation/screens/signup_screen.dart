import 'package:flutter/material.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/utils/post_sign_in_navigation.dart';
import 'package:pfe_test/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:provider/provider.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _handleSignup() async {
    FocusScope.of(context).unfocus();
    if (_nameController.text.isEmpty) return _snack('Name is required.');
    if (_emailController.text.isEmpty) return _snack('Email is required.');
    if (_passwordController.text.isEmpty) {
      return _snack('Password is required.');
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      return _snack('Passwords do not match');
    }
    try {
      await context.read<AuthProvider>().signUp(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
            name: _nameController.text.trim(),
          );
      if (!mounted) return;
      await navigateAfterSignIn(context);
    } on ConflictFailure {
      _showErrorDialog('This email is already registered.');
    } catch (e) {
      _showErrorDialog('Please check your information and try again.');
    }
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: AppTheme.errorColor),
        title: const Text('Sign-up failed'),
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

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    final textTheme = context.theme.textTheme;
    var i = 0;
    Widget step(Widget child) =>
        FadeSlideIn.staggered(index: i++, child: child);

    return AuthScaffold(
      showBack: true,
      children: [
        step(const Hero(
          tag: 'app-logo',
          child: Image(
            height: 96,
            width: 96,
            image: AssetImage('assets/icon/logo.png'),
          ),
        )),
        const SizedBox(height: 20),
        step(Text('Create account',
            textAlign: TextAlign.center, style: textTheme.headlineMedium)),
        const SizedBox(height: 6),
        step(Text('Start learning with your AI tutor today',
            textAlign: TextAlign.center, style: textTheme.bodyMedium)),
        const SizedBox(height: 28),
        step(AuthTextField(
          controller: _nameController,
          hint: 'Full name',
          icon: Icons.person_outline_rounded,
          autofillHints: const [AutofillHints.name],
        )),
        const SizedBox(height: 14),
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
          autofillHints: const [AutofillHints.newPassword],
        )),
        const SizedBox(height: 14),
        step(AuthTextField(
          controller: _confirmPasswordController,
          hint: 'Confirm password',
          icon: Icons.lock_reset_rounded,
          obscure: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _handleSignup(),
        )),
        const SizedBox(height: 28),
        step(GradientButton(
          label: 'SIGN UP',
          icon: Icons.rocket_launch_rounded,
          isLoading: isLoading,
          onPressed: _handleSignup,
        )),
        const SizedBox(height: 16),
        step(Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Already have an account?', style: textTheme.bodyMedium),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Log in'),
            ),
          ],
        )),
      ],
    );
  }
}
