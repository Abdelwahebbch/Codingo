import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';

import '../../helpers/fake_party_repository.dart';

const host = PartyPlayer(userId: 'host-user-id', username: 'Host', imageId: '');
const guest =
    PartyPlayer(userId: 'guest-user-id', username: 'Guest', imageId: '');

// What the backend itself does is tested in functions/test/party.test.js.
void main() {
  late FakePartyBackend backend;

  setUp(() => backend = FakePartyBackend());

  Future<PartySession> create({int maxMembers = 4}) {
    final repo = backend.as(host.userId);
    return CreateParty(repo, LoadParty(repo))(CreatePartyParams(
      host: host,
      settings: PartySettings(
        name: 'Fun',
        maxMembers: maxMembers,
        difficulty: 'beginner',
        totalRounds: 3,
        isPublic: true,
      ),
    ));
  }

  Future<JoinPartyResult> join(String code) {
    final repo = backend.as(guest.userId);
    return JoinParty(repo, LoadParty(repo))(
        JoinPartyParams(code: code, player: guest));
  }

  test('CreateParty returns the stored party with the host in it', () async {
    final session = await create();
    expect(session.party.partyName, 'Fun');
    expect(session.party.members.single.userId, host.userId);
    expect(session.self.userId, host.userId);
    // Separate objects: the own score must not leak into the list.
    expect(identical(session.self, session.party.members.single), isFalse);
  });

  group('JoinParty', () {
    test('returns the party with everyone in it', () async {
      final party = (await create()).party;
      final result = await join(party.partyCode) as PartyJoined;
      expect(result.session.party.members.map((m) => m.userId),
          [guest.userId, host.userId]);
      expect(result.session.self.userId, guest.userId);
    });

    test('reports why it failed', () async {
      expect(await join('zzzzzz'), isA<PartyNotFound>());
      final party = (await create(maxMembers: 1)).party;
      expect(await join(party.partyCode), isA<PartyFull>());
      backend.parties[party.partyId]!.isStarted = true;
      expect(await join(party.partyCode), isA<PartyAlreadyStarted>());
    });
  });

  test('LoadParty refuses a party the player is not in', () async {
    final party = (await create()).party;
    await expectLater(
        LoadParty(backend.as(guest.userId))(
            LoadPartyParams(partyId: party.partyId, userId: guest.userId)),
        throwsA(isA<NotFoundFailure>()));
    await expectLater(
        LoadParty(backend.as(host.userId))(
            LoadPartyParams(partyId: 'closed', userId: host.userId)),
        throwsA(isA<NotFoundFailure>()));
  });

  test('isPlaying ends when everyone has finished or the time is over', () {
    final start = DateTime.utc(2026);
    PartyMember member(bool isSubmit) => PartyMember(
        userId: '$isSubmit',
        username: '',
        imageId: '',
        joinedAt: start,
        isSubmit: isSubmit);
    final party = Party(
        partyId: '',
        partyCode: '',
        partyName: '',
        hostId: '',
        hostName: '',
        totalRounds: 2,
        startedAt: start,
        members: [member(true), member(false)]);
    bool after(int seconds) =>
        party.isPlaying(start.add(Duration(seconds: seconds)),
            grace: const Duration(seconds: 10));

    expect(after(5), isFalse, reason: 'not started');
    party.isStarted = true;
    expect(after(75), isTrue);
    expect(after(76), isFalse);
    party.members = [member(true)];
    expect(after(5), isFalse);
  });
}
