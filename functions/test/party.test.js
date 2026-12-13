// Run with: firebase emulators:exec --only firestore --project demo-party "npm --prefix functions run test:party"
import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import * as party from '../src/party.js';

initializeApp({ projectId: 'demo-party' });
const db = getFirestore();

beforeEach(async () => {
  for (const collection of await db.listCollections()) await db.recursiveDelete(collection);
});

const row = async (path) => (await db.doc(path).get()).data();
const player = (name) => ({ username: name, imageId: '' });

async function create(host, options = {}) {
  const { partyId } = await party.createParty(host, {
    ...player(host), name: ' Quiz night ', maxMembers: 4, totalRounds: 3,
    difficulty: 'beginner', isPublic: true, ...options,
  });
  return { partyId, code: (await row(`party/${partyId}`)).partyCode };
}

const join = (user, code) => party.joinParty(user, { ...player(user), code });
const ready = (user) => db.doc(`party_member/${user}`).update({ isReady: true });
const questions = (correct) => correct.map((correctIndex, i) => ({
  question: `Q${i}`, options: ['a', 'b', 'c', 'd'], correctIndex, category: 'c',
}));

/** Ada and Bob play a game with the answers 0, 1, 2. Returns its ids. */
async function start(correct = [0, 1, 2]) {
  const { partyId, code } = await create('ada');
  await join('bob', code);
  await Promise.all(['ada', 'bob'].map(ready));
  await party.startGame('ada', partyId, async () => questions(correct));
  return { partyId, code, gameId: (await row(`party/${partyId}`)).gameId };
}

test('create stores the party and the host as its first player', async () => {
  const { partyId, code } = await create('ada', { maxMembers: 99, totalRounds: 'x', difficulty: '?' });
  const stored = await row(`party/${partyId}`);
  assert.match(code, /^[2-9a-hjkmnp-z]{6}$/);
  assert.equal(stored.partyName, 'Quiz night');
  assert.equal(stored.memberCount, 1);
  assert.equal(stored.maxMembers, 8);
  assert.equal(stored.totalRounds, 3);
  assert.equal(stored.difficulty, 'intermediate');
  assert.equal((await row('party_member/ada')).partyId, partyId);
  await assert.rejects(create('bob', { name: '  ' }), { code: 'invalid-argument' });
});

test('join counts players and reports why it failed', async () => {
  const { partyId, code } = await create('ada', { maxMembers: 2 });
  assert.deepEqual(await join('bob', 'zzzzzz'), { status: 'notFound' });
  assert.deepEqual(await join('bob', ` ${code.toUpperCase()} `), { status: 'joined', partyId });
  assert.equal((await row(`party/${partyId}`)).memberCount, 2);
  assert.deepEqual(await join('bob', code), { status: 'joined', partyId });
  assert.deepEqual(await join('eve', code), { status: 'full' });
  assert.equal(await row('party_member/eve'), undefined);
});

test('players joining at the same time cannot exceed the limit', async () => {
  const { partyId, code } = await create('ada', { maxMembers: 3 });
  const results = await Promise.all(['b', 'c', 'd', 'e'].map((user) => join(user, code)));
  assert.equal(results.filter((r) => r.status === 'joined').length, 2);
  const members = await db.collection('party_member').where('partyId', '==', partyId).get();
  assert.equal(members.size, 3);
  assert.equal((await row(`party/${partyId}`)).memberCount, 3);
});

test('joining another party closes the one the user hosted', async () => {
  const mine = await create('ada');
  const other = await create('bob');
  // A failed join changes nothing.
  await join('ada', 'zzzzzz');
  assert.ok(await row(`party/${mine.partyId}`));
  await join('ada', other.code);
  assert.equal(await row(`party/${mine.partyId}`), undefined);
  assert.equal((await row('party_member/ada')).partyId, other.partyId);
});

test('a guest leaving updates the count; the host leaving the lobby closes it', async () => {
  const { partyId, code } = await create('ada');
  await join('bob', code);
  await party.leaveParty('bob');
  assert.equal((await row(`party/${partyId}`)).memberCount, 1);
  await party.leaveParty('ada');
  assert.equal(await row(`party/${partyId}`), undefined);
  await party.leaveParty('ada'); // Nothing left to leave.
});

test('a host leaving a started game hands the party over', async () => {
  const { partyId } = await start();
  await party.leaveParty('ada');
  const stored = await row(`party/${partyId}`);
  assert.equal(stored.hostId, 'bob');
  assert.equal(stored.hostName, 'bob');
  assert.equal(stored.memberCount, 1);
  await party.leaveParty('bob');
  assert.equal(await row(`party/${partyId}`), undefined);
});

test('only the host kicks, and not themselves', async () => {
  const { partyId, code } = await create('ada');
  await join('bob', code);
  await assert.rejects(party.kickPlayer('bob', { playerId: 'ada' }), { code: 'permission-denied' });
  await assert.rejects(party.kickPlayer('ada', { playerId: 'ada' }), { code: 'permission-denied' });
  await party.kickPlayer('ada', { playerId: 'bob' });
  assert.equal(await row('party_member/bob'), undefined);
  assert.equal((await row(`party/${partyId}`)).memberCount, 1);
  await party.kickPlayer('ada', { playerId: 'bob' });
});

test('a game starts when the host asks and everyone is ready', async () => {
  const { partyId, code } = await create('ada');
  const write = async () => questions([0]);
  const refused = (user) => assert.rejects(party.startGame(user, partyId, write));
  await ready('ada');
  await refused('ada'); // Alone.
  await join('bob', code);
  await refused('ada'); // Bob is not ready.
  await ready('bob');
  await refused('bob'); // Not the host.
  await party.startGame('ada', partyId, write);
  await refused('ada'); // Already started.
  assert.deepEqual(await join('eve', code), { status: 'started' });
});

test('no row the players can read contains the correct answers', async () => {
  const { partyId } = await start();
  const quizzes = await db.collection('quizzes').where('partyId', '==', partyId).get();
  assert.equal(quizzes.size, 3);
  for (const doc of quizzes.docs) {
    assert.deepEqual(
      Object.keys(doc.data()).sort(),
      ['category', 'createdAt', 'options', 'partyId', 'question'],
    );
  }
});

test('answers are locked in, and scored by the server', async () => {
  const { gameId } = await start();
  const answer = (round, value) => party.answerQuestion('bob', { gameId, round, answer: value });
  assert.deepEqual(await answer(1, 0), { correct: 0 });
  assert.deepEqual(await answer(2, 3), { correct: 1 });
  await answer(2, 1); // Too late to change it.
  await assert.rejects(answer(4, 0), { code: 'invalid-argument' });
  assert.equal((await row('party_member/bob')).score, 0, 'hidden until the end');

  // The third answer did not arrive, the second one cannot be changed here.
  const result = await party.finishGame('bob', { gameId, answers: [0, 1, 2], score: 999 });
  assert.deepEqual(result, { score: 20, correctAnswers: 2, totalAnswers: 3 });
  const stored = await row('party_member/bob');
  assert.equal(stored.score, 20);
  assert.equal(stored.isSubmit, true);
  // Sending it again changes nothing.
  assert.deepEqual(await party.finishGame('bob', { gameId, answers: [0, 1, 2] }), result);
});

test('unanswered questions count as wrong, and cannot be answered later', async () => {
  const { gameId } = await start();
  const empty = { score: 0, correctAnswers: 0, totalAnswers: 3 };
  assert.deepEqual(await party.finishGame('bob', { gameId }), empty);
  assert.deepEqual(await party.finishGame('bob', { gameId, answers: [0, 1, 2] }), empty);
});

test('a new game starts from zero and ignores the previous one', async () => {
  const { partyId, gameId } = await start();
  await party.finishGame('bob', { gameId, answers: [0, 1, 2] });
  await db.doc(`party/${partyId}`).update({ isStarted: false });
  await party.startGame('ada', partyId, async () => questions([3]));

  const stored = await row('party_member/bob');
  assert.equal(stored.score, 0);
  assert.equal(stored.isSubmit, false);
  const quizzes = await db.collection('quizzes').where('partyId', '==', partyId).get();
  assert.equal(quizzes.size, 1);
  await assert.rejects(party.finishGame('bob', { gameId, answers: [] }), { code: 'failed-precondition' });
  const next = (await row(`party/${partyId}`)).gameId;
  assert.deepEqual(
    await party.finishGame('bob', { gameId: next, answers: [3] }),
    { score: 10, correctAnswers: 1, totalAnswers: 1 },
  );
});

test('cleaning up removes a closed party but not its players\' next one', async () => {
  const { partyId, gameId } = await start();
  await party.finishGame('bob', { gameId, answers: [] });
  const other = await create('eve');
  await join('bob', other.code);
  await db.doc(`party/${partyId}`).delete();
  await party.cleanUpParty(partyId);
  for (const table of ['quizzes', 'party_answers', 'party_member']) {
    const left = await db.collection(table).where('partyId', '==', partyId).get();
    assert.equal(left.size, 0, table);
  }
  assert.equal(await row(`party_games/${partyId}`), undefined);
  assert.equal((await row('party_member/bob')).partyId, other.partyId);
});

test('idle parties are closed, including those of older app versions', async () => {
  const hours = (n) => Timestamp.fromMillis(Date.now() - n * 3600 * 1000);
  await db.doc('party/new').set({ createdAt: hours(1), lastActiveAt: hours(1) });
  await db.doc('party/busy').set({ createdAt: hours(9), lastActiveAt: hours(1) });
  await db.doc('party/idle').set({ createdAt: hours(9), lastActiveAt: hours(3) });
  await db.doc('party/legacy').set({ createdAt: hours(9) });
  assert.equal(await party.closeIdleParties(), 2);
  const left = (await db.collection('party').get()).docs.map((doc) => doc.id);
  assert.deepEqual(left, ['busy', 'new']);
});
