import 'package:flutter/material.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';

/// After a successful sign-in, waits for the learner's data to load, then
/// replaces the current route with onboarding (first login) or the
/// dashboard.
Future<void> navigateAfterSignIn(BuildContext context) async {
  final progress = context.read<ProgressProvider>();
  await progress.waitUntilLoaded();
  if (!context.mounted) return;
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) => progress.isFirstLogin
          ? const OnboardingScreen()
          : const DashboardScreen(),
    ),
  );
}
