import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/party/presentation/screens/party_join_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_lobby_screen.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_party_repository.dart';
import 'party_provider_test.dart' show providerFor;

void main() {
  late FakePartyBackend backend;
  late PartyProvider provider;

  final listed = Party(
    partyId: 'p1',
    partyCode: 'abc123',
    partyName: 'Open party',
    hostId: 'someone-else',
    hostName: 'Other',
    isPublic: true,
  );

  setUp(() async {
    backend = FakePartyBackend();
    provider = await providerFor(
        backend, const AppUser(id: 'me-user-id', email: '', name: 'Me'));
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: provider,
      child: const MaterialApp(home: PartyJoinScreen()),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('shows public parties and keeps realtime updates in sync',
      (tester) async {
    backend.parties[listed.partyId] = listed;
    await pumpScreen(tester);
    expect(find.text('Open party'), findsOneWidget);

    // Duplicate create event: still listed once.
    backend.partyEvents.add(EntityChange(ChangeType.create, listed));
    await tester.pump();
    expect(find.text('Open party'), findsOneWidget);

    // Made private: removed from the list.
    backend.partyEvents.add(EntityChange(
        ChangeType.update,
        Party(
            partyId: 'p1',
            partyCode: 'abc123',
            partyName: 'Open party',
            hostId: 'someone-else',
            hostName: 'Other')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400)); // fade-out
    expect(find.text('Open party'), findsNothing);
    expect(find.text('No parties available right now'), findsOneWidget);
  });

  testWidgets('joining a party that no longer exists shows an error',
      (tester) async {
    backend.parties[listed.partyId] = listed;
    await pumpScreen(tester);
    backend.parties.clear(); // host closed it before we tapped Join

    await tester.ensureVisible(find.text('Join'));
    await tester.tap(find.text('Join'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Party not found'), findsOneWidget);
    expect(find.byType(PartyLobbyScreen), findsNothing);
    expect(provider.hasParty, isFalse);
  });
}
