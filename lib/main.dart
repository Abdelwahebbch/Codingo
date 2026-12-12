import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:pfe_test/core/ads/ad_service.dart';
import 'package:pfe_test/core/network/firebase_setup.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/settings/presentation/providers/feedback_provider.dart';
import 'package:pfe_test/features/splash/presentation/screens/splash_screen.dart';
import 'package:pfe_test/injection_container.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  initDependencies();

  runApp(const CodingoApp());

  // After runApp so the consent form has an activity to show on, and after
  // the splash animation because starting the ads SDK makes it stutter.
  Future.delayed(
      AnimatedCodingoSplashScreen.introDuration, sl<AdService>().initialize);
}

/// The app with its providers. Needs [initDependencies] first.
class CodingoApp extends StatelessWidget {
  const CodingoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeManager()),
        // Not lazy: the session loads while the splash animation plays,
        // instead of after it.
        ChangeNotifierProvider<AuthProvider>(
            lazy: false, create: (_) => sl<AuthProvider>()..init()),
        ChangeNotifierProvider<ProgressProvider>(
            lazy: false, create: (_) => sl<ProgressProvider>()),
        ChangeNotifierProvider<PartyProvider>(
            create: (_) => sl<PartyProvider>()),
        ChangeNotifierProvider<FeedbackProvider>(
            create: (_) => sl<FeedbackProvider>()),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context, listen: true);

    return MaterialApp(
      scrollBehavior: const MaterialScrollBehavior()
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      title: 'Codingo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeManager.themeMode,
      themeAnimationDuration: const Duration(milliseconds: 200),
      themeAnimationCurve: Curves.easeInOutCubic,
      home: const AnimatedCodingoSplashScreen(),
    );
  }
}
