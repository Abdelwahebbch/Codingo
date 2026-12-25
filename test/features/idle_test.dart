import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_party_repository.dart';
import '../helpers/ui_harness.dart';
import 'party/party_provider_test.dart' show providerFor, hostUser;

/// An animation that never ends makes the phone redraw the whole screen
/// every frame, which costs battery and makes everything else stutter.
void main() {
  setUpAll(registerLocalUseCases);

  Future<void> pump(WidgetTester tester, Widget home) async {
    final party = await providerFor(FakePartyBackend(), hostUser);
    final auth = party.authProvider;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeManager()),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider(create: (_) => testProgressProvider(auth)),
        ChangeNotifierProvider(create: (_) => testClassesProvider(auth)),
        ChangeNotifierProvider<PartyProvider>.value(value: party),
      ],
      child: MaterialApp(theme: AppTheme.darkTheme, home: home),
    ));
  }

  testWidgets('every dashboard tab comes to rest', (tester) async {
    await pump(tester, const DashboardScreen());
    for (final tab in ['Home', 'Party', 'Badges', 'Settings', 'Party']) {
      await tester.tap(find.text(tab).last);
      await settle(tester, seconds: 12);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: tab);
    }
  });

  testWidgets('the login screen comes to rest', (tester) async {
    await pump(tester, const LoginScreen());
    await settle(tester, seconds: 5);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
