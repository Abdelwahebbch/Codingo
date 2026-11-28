import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';

import '../../helpers/fake_party_repository.dart';

const host = PartyPlayer(userId: 'host-user-id', username: 'Host', imageId: '');
<<<<<<< HEAD
const guest =
    PartyPlayer(userId: 'guest-user-id', username: 'Guest', imageId: '');
=======
const guest = PartyPlayer(userId: 'guest-user-id', username: 'Guest', imageId: '');
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

void main() {
  late FakePartyRepository repo;

  setUp(() => repo = FakePartyRepository());

  Future<PartySession> create({int maxMembers = 4, bool isPublic = true}) {
    return CreateParty(repo)(CreatePartyParams(
      host: host,
      name: 'Fun',
      maxMembers: maxMembers,
      difficulty: 'beginner',
      gameMode: 'quiz',
      totalRounds: 3,
      isPublic: isPublic,
    ));
  }

  group('CreateParty', () {
    test('stores the party and the host membership', () async {
      final session = await create();
      final party = session.party;

      expect(repo.parties.keys, [party.partyId]);
      expect(repo.memberRows.keys, [host.userId]);
      expect(party.members.single.userId, host.userId);
      expect(session.self.userId, host.userId);
      // Separate objects: quiz scoring on `self` must not leak into the list.
      expect(identical(session.self, party.members.single), isFalse);
    });

    test('join code is 3 chars of the host id + 3 of the party id', () {
      expect(CreateParty.joinCode('abcdefg', '01234567890123456789'), 'bcd789');
    });
  });

  group('JoinParty', () {
    Future<JoinPartyResult> join(String code, [PartyPlayer p = guest]) =>
        JoinParty(repo)(JoinPartyParams(code: code, player: p));

    test('unknown code', () async {
      expect(await join('zzzzzz'), isA<PartyNotFound>());
    });

    test('accepts the code in any case and with spaces', () async {
      final code = (await create()).party.partyCode;
      final result = await join(' ${code.substring(0, 3).toUpperCase()} '
          '${code.substring(3)}');
      expect(result, isA<PartyJoined>());
    });

    test('started party', () async {
      final party = (await create()).party;
      repo.parties[party.partyId]!.isStarted = true;
      expect(await join(party.partyCode), isA<PartyAlreadyStarted>());
      expect(repo.memberRows.containsKey(guest.userId), isFalse);
    });

    test('full party', () async {
      final party = (await create(maxMembers: 1)).party;
      expect(await join(party.partyCode), isA<PartyFull>());
    });

    test('joined: membership stored and local list includes everyone',
        () async {
      final party = (await create()).party;
      final result = await join(party.partyCode) as PartyJoined;

      expect(repo.memberRows[guest.userId]!.partyId, party.partyId);
      expect(result.session.party.members.map((m) => m.userId),
          unorderedEquals([host.userId, guest.userId]));
      expect(result.session.self.userId, guest.userId);
    });
  });

  group('LeaveParty', () {
    late Party party;

    setUp(() async {
      party = (await create()).party;
      await JoinParty(repo)(
          JoinPartyParams(code: party.partyCode, player: guest));
    });

    LeaveParty leave() => LeaveParty(repo, RemoveAllMembers(repo));

    test('a guest leaving only removes their membership', () async {
      await leave()(LeavePartyParams(userId: guest.userId, party: party));
      expect(repo.parties, contains(party.partyId));
      expect(repo.memberRows.keys, [host.userId]);
    });

    test('the host leaving closes the party for everyone', () async {
      await leave()(LeavePartyParams(userId: host.userId, party: party));
      expect(repo.parties, isEmpty);
      expect(repo.memberRows, isEmpty);
    });

    test('removes members missing from the local list', () async {
      // Joined on another device moments ago; not in `party.members` yet.
<<<<<<< HEAD
      repo.seedMember(
          party.partyId,
          PartyMember(
              userId: 'late',
              username: 'Late',
              imageId: '',
              joinedAt: DateTime(2026)));
=======
      repo.seedMember(party.partyId,
          PartyMember(userId: 'late', username: 'Late', imageId: '', joinedAt: DateTime(2026)));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      await leave()(LeavePartyParams(userId: host.userId, party: party));
      expect(repo.memberRows, isEmpty);
    });

    test('closing a previously hosted party by id', () async {
<<<<<<< HEAD
      await leave()(
          LeavePartyParams(userId: host.userId, partyId: party.partyId));
=======
      await leave()(LeavePartyParams(userId: host.userId, partyId: party.partyId));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      expect(repo.parties, isEmpty);
      expect(repo.memberRows.containsKey(host.userId), isFalse);
    });
  });

  group('LeaveCurrentMembership', () {
    test('removes a stale membership and ignores a missing one', () async {
      await create();
      await LeaveCurrentMembership(repo)(host.userId);
      expect(repo.memberRows, isEmpty);
      await LeaveCurrentMembership(repo)(host.userId); // no throw
    });
  });

  group('LoadParty', () {
<<<<<<< HEAD
    test('returns the party with its members and the own membership', () async {
=======
    test('returns the party with its members and the own membership',
        () async {
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      final created = (await create()).party;
      final session = await LoadParty(repo)(
          LoadPartyParams(partyId: created.partyId, userId: host.userId));
      expect(session.party.partyCode, created.partyCode);
      expect(session.party.members.single.userId, host.userId);
      expect(session.self.userId, host.userId);
    });
  });
}
