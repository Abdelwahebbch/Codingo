import { randomInt } from 'node:crypto';
import { getFirestore, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { textArg } from './limits.js';

/*
 * party/{id}           the party, readable by its players (or all, if public)
 * party_member/{uid}   the party a player is in, and their last result
 * quizzes/{id}         the questions of the current game, without the answers
 * party_games/{id}     the correct answers, only read here
 * party_answers/{uid}  what a player answered so far, only read here
 */

const POINTS = 10;
const DIFFICULTIES = ['beginner', 'intermediate', 'advanced'];

// No characters that look alike (0/o, 1/i/l). Lower case, like the app expects.
const CODE_CHARS = '23456789abcdefghjkmnpqrstuvwxyz';
const newCode = () => Array.from({ length: 6 }, () => CODE_CHARS[randomInt(CODE_CHARS.length)]).join('');

const partyDoc = (db, id) => db.doc(`party/${id}`);
const memberDoc = (db, userId) => db.doc(`party_member/${userId}`);
const membersOf = (db, partyId) => db.collection('party_member').where('partyId', '==', partyId);

const clamp = (value, min, max) => {
  const number = Math.round(Number(value));
  return Number.isFinite(number) ? Math.min(max, Math.max(min, number)) : min;
};

const refuse = (message) => new HttpsError('failed-precondition', message);

function newMember(partyId, userId, args) {
  return {
    partyId,
    userId,
    username: textArg(args.username, 'username', 100),
    imageId: textArg(args.imageId, 'imageId', 500),
    score: 0,
    correctAnswers: 0,
    totalAnswers: 0,
    isReady: false,
    isSubmit: false,
    createdAt: FieldValue.serverTimestamp(),
  };
}

/**
 * Reads what is needed to take the user out of their party, and returns the
 * function that writes it (a transaction must read before it writes).
 *
 * A host leaving the lobby closes the party. Once a game has started, the
 * player who joined first takes over, so the others keep their game.
 */
async function planLeaving(t, db, userId) {
  const [own, hosted] = await Promise.all([
    t.get(memberDoc(db, userId)),
    t.get(db.collection('party').where('hostId', '==', userId)),
  ]);
  const ids = new Set(hosted.docs.map((doc) => doc.id));
  if (own.exists) ids.add(own.get('partyId'));
  const parties = await Promise.all([...ids].map(async (id) => {
    const [party, members] = await Promise.all([
      t.get(partyDoc(db, id)), t.get(membersOf(db, id)),
    ]);
    const others = members.docs.filter((doc) => doc.id !== userId)
      .sort((a, b) => a.createTime.toMillis() - b.createTime.toMillis());
    return { party, others };
  }));

  return () => {
    for (const { party, others } of parties) {
      if (!party.exists) continue;
      const wasHost = party.get('hostId') === userId;
      if (others.length === 0 || (wasHost && !party.get('isStarted'))) {
        t.delete(party.ref); // cleanUpParty removes the rest.
      } else {
        t.update(party.ref, {
          memberCount: others.length,
          ...(wasHost && { hostId: others[0].id, hostName: others[0].get('username') }),
        });
      }
    }
    t.delete(own.ref);
  };
}

/** Creates a party hosted by the user, who leaves any other party. */
export async function createParty(userId, args) {
  const db = getFirestore();
  const partyName = textArg(args.name, 'name', 60).trim();
  if (!partyName) throw new HttpsError('invalid-argument', 'The party needs a name');
  const ref = db.collection('party').doc();
  const member = newMember(ref.id, userId, args);

  await db.runTransaction(async (t) => {
    let partyCode;
    do {
      partyCode = newCode();
    } while (!(await t.get(db.collection('party').where('partyCode', '==', partyCode))).empty);
    const leave = await planLeaving(t, db, userId);
    leave();
    t.set(ref, {
      partyCode,
      partyName,
      hostId: userId,
      hostName: member.username,
      maxMembers: clamp(args.maxMembers, 2, 8),
      totalRounds: clamp(args.totalRounds, 3, 10),
      difficulty: DIFFICULTIES.includes(args.difficulty) ? args.difficulty : DIFFICULTIES[1],
      isPublic: args.isPublic === true,
      isStarted: false,
      memberCount: 1,
      createdAt: FieldValue.serverTimestamp(),
      lastActiveAt: FieldValue.serverTimestamp(),
    });
    t.set(memberDoc(db, userId), member);
  });
  return { partyId: ref.id };
}

/**
 * Adds the user to the party with this code, leaving any other party. They
 * stay where they are when the [status] is not "joined".
 */
export async function joinParty(userId, args) {
  const db = getFirestore();
  const code = textArg(args.code, 'code', 20).replaceAll(' ', '').toLowerCase();
  return db.runTransaction(async (t) => {
    const found = await t.get(db.collection('party').where('partyCode', '==', code).limit(1));
    if (found.empty) return { status: 'notFound' };
    const [party] = found.docs;
    const partyId = party.id;
    const members = await t.get(membersOf(db, partyId));
    if (members.docs.some((doc) => doc.id === userId)) return { status: 'joined', partyId };
    if (party.get('isStarted')) return { status: 'started' };
    if (members.size >= party.get('maxMembers')) return { status: 'full' };
    // Only possible for parties made by older versions of the app.
    if (party.get('hostId') === userId) return { status: 'notFound' };

    const leave = await planLeaving(t, db, userId);
    leave();
    t.set(memberDoc(db, userId), newMember(partyId, userId, args));
    t.update(party.ref, {
      memberCount: members.size + 1, lastActiveAt: FieldValue.serverTimestamp(),
    });
    return { status: 'joined', partyId };
  });
}

/** Takes the user out of the party they are in or host, if any. */
export async function leaveParty(userId) {
  const db = getFirestore();
  await db.runTransaction(async (t) => {
    const leave = await planLeaving(t, db, userId);
    leave();
  });
}

/** Lets a host remove another player. */
export async function kickPlayer(userId, args) {
  const db = getFirestore();
  const playerId = textArg(args.playerId, 'playerId', 128);
  if (!playerId || playerId.includes('/')) {
    throw new HttpsError('invalid-argument', 'Bad playerId');
  }
  await db.runTransaction(async (t) => {
    const player = await t.get(memberDoc(db, playerId));
    if (!player.exists) return; // Already gone.
    const partyId = player.get('partyId');
    const [party, members] = await Promise.all([
      t.get(partyDoc(db, partyId)), t.get(membersOf(db, partyId)),
    ]);
    if (party.get('hostId') !== userId || playerId === userId) {
      throw new HttpsError('permission-denied', 'Only the host can remove players');
    }
    t.delete(player.ref);
    t.update(party.ref, { memberCount: members.size - 1 });
  });
}

/** The party, when [userId] hosts it and everyone in it is ready to play. */
async function startableParty(userId, partyId, get) {
  const db = getFirestore();
  const [party, members] = await Promise.all([
    get(partyDoc(db, partyId)), get(membersOf(db, partyId)),
  ]);
  if (party.get('hostId') !== userId) {
    throw new HttpsError('permission-denied', 'Only the host can start the game');
  }
  if (party.get('isStarted')) throw refuse('The game has already started');
  if (members.size < 2) throw refuse('A game needs two players');
  return { party, members };
}

/**
 * Starts a game with the questions [writeQuestions] returns for the party.
 * Questions, scores and the start are written together, so players never see
 * a started game without questions or with the scores of the previous one.
 */
export async function startGame(userId, partyId, writeQuestions) {
  const db = getFirestore();
  const { party, members } = await startableParty(userId, partyId, (ref) => ref.get());
  if (!members.docs.every((doc) => doc.get('isReady'))) throw refuse('Not everyone is ready');
  const questions = await writeQuestions(party.data());

  await db.runTransaction(async (t) => {
    // Players may have left while the questions were written.
    const now = await startableParty(userId, partyId, (ref) => t.get(ref));
    const previous = await t.get(db.collection('quizzes').where('partyId', '==', partyId));
    previous.forEach((doc) => t.delete(doc.ref));
    questions.forEach(({ question, options, category }, i) => {
      // Row ids keep the same question order for every player.
      t.set(db.doc(`quizzes/${partyId}_${String(i + 1).padStart(2, '0')}`), {
        partyId, question, options, category, createdAt: FieldValue.serverTimestamp(),
      });
    });
    const gameId = db.collection('party_games').doc().id;
    t.set(db.doc(`party_games/${partyId}`), {
      gameId, correct: questions.map((q) => q.correctIndex),
    });
    now.members.forEach((doc) => t.update(doc.ref, {
      score: 0, correctAnswers: 0, totalAnswers: 0, isSubmit: false,
    }));
    t.update(now.party.ref, {
      isStarted: true,
      gameId,
      startedAt: FieldValue.serverTimestamp(),
      lastActiveAt: FieldValue.serverTimestamp(),
    });
  });
  return { questions: questions.length };
}

/** What a player has answered in the game [gameId] they are playing. */
async function readGame(t, db, userId, gameId) {
  const member = await t.get(memberDoc(db, userId));
  if (!member.exists) throw refuse('You are not in a party');
  const partyId = member.get('partyId');
  const [game, saved] = await Promise.all([
    t.get(db.doc(`party_games/${partyId}`)), t.get(db.doc(`party_answers/${userId}`)),
  ]);
  if (!game.exists || game.get('gameId') !== gameId) throw refuse('This game is over');
  const correct = game.get('correct');
  const answers = saved.get('gameId') === gameId
    ? saved.get('answers') : correct.map(() => null);
  const save = () => t.set(saved.ref, { partyId, gameId, answers });
  return { member, correct, answers, save };
}

/** An option index, or -1 for a question the player did not answer. */
const toAnswer = (value) => (Number.isInteger(value) && value >= 0 && value < 4 ? value : -1);

/**
 * Locks in the user's answer to a question, then tells them the correct one.
 * Only the first answer counts.
 */
export async function answerQuestion(userId, { gameId, round, answer }) {
  const db = getFirestore();
  return db.runTransaction(async (t) => {
    const { correct, answers, save } = await readGame(t, db, userId, gameId);
    if (!Number.isInteger(round) || round < 1 || round > correct.length) {
      throw new HttpsError('invalid-argument', 'Bad round');
    }
    if (answers[round - 1] === null) {
      answers[round - 1] = toAnswer(answer);
      save();
    }
    return { correct: correct[round - 1] };
  });
}

/**
 * Ends the game for the user and publishes their score. [given] holds all
 * their answers, for the questions whose answer did not arrive before.
 */
export async function finishGame(userId, { gameId, answers: given }) {
  const db = getFirestore();
  return db.runTransaction(async (t) => {
    const { member, correct, answers, save } = await readGame(t, db, userId, gameId);
    correct.forEach((_, i) => { answers[i] ??= toAnswer(given?.[i]); });
    const correctAnswers = correct.filter((index, i) => answers[i] === index).length;
    const result = {
      score: correctAnswers * POINTS, correctAnswers, totalAnswers: correct.length,
    };
    save();
    t.update(member.ref, { ...result, isSubmit: true });
    return result;
  });
}

/** Removes what is left of a closed party. */
export async function cleanUpParty(partyId) {
  const db = getFirestore();
  const rows = (await Promise.all(['quizzes', 'party_answers', 'party_member'].map(
    (table) => db.collection(table).where('partyId', '==', partyId).get(),
  ))).flatMap((found) => found.docs);
  await Promise.all([
    db.doc(`party_games/${partyId}`).delete(),
    // A player may be joining another party right now: keep changed rows.
    ...rows.map((doc) => doc.ref.delete({ lastUpdateTime: doc.updateTime }).catch((error) => {
      const [notFound, failedPrecondition] = [5, 9];
      if (![notFound, failedPrecondition].includes(error.code)) throw error;
    })),
  ]);
}

const IDLE_HOURS = 2;

/** Closes parties nobody joined or started for a while, e.g. after a crash. */
export async function closeIdleParties(now = Date.now()) {
  const db = getFirestore();
  const before = now - IDLE_HOURS * 3600 * 1000;
  const old = await db.collection('party')
    .where('createdAt', '<', Timestamp.fromMillis(before)).get();
  const idle = old.docs.filter((doc) => !(doc.get('lastActiveAt')?.toMillis() >= before));
  await Promise.all(idle.map((doc) => doc.ref.delete()));
  return idle.length;
}
