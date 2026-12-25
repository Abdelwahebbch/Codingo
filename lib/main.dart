import 'dart:ui';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:pfe_test/core/ads/ad_service.dart';
import 'package:pfe_test/core/network/firebase_setup.dart';
import 'package:pfe_test/core/services/notifications.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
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

  // Both start with what opened the app, if anything did.
  AppLinks().uriLinkStream.listen(sl<ClassesProvider>().openLink,
      onError: (Object e) => debugPrint('Links do not work: $e'));
  sl<Notifications>().openedClasses.listen(sl<ClassesProvider>().openClass,
      onError: (Object e) => debugPrint('Notifications do not work: $e'));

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
        // Not lazy: unsent answers go out as soon as the app starts.
        ChangeNotifierProvider<ClassesProvider>(
            lazy: false, create: (_) => sl<ClassesProvider>()),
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
