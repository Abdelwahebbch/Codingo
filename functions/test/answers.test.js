// Run with: firebase emulators:exec --only firestore --project demo-answers "npm --prefix functions run test:answers"
Object.assign(process.env, { CLASS_AI_STUDENT_GRADING: '6', CLASS_AI_STUDENT_TUTOR: '2' });
import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const [centres, classes, missions, answers, { updateSessionStats }, notifications] = await Promise.all([
  '../src/centres.js', '../src/classes.js', '../src/class_missions.js', '../src/class_answers.js', '../src/class_stats.js',
  '../src/class_notifications.js',
].map((path) => import(path)));

initializeApp({ projectId: 'demo-answers' });
const db = getFirestore();
const row = async (path) => (await db.doc(path).get()).data();
const all = async (table) => (await db.collection(table).get()).docs.map((doc) => ({ id: doc.id, ...doc.data() }));
const refusedFor = (reason) => (error) => {
  assert.equal(error.details?.reason, reason);
  return true;
};
const xpOf = async (uid) => (await row(`user_profiles/${uid}`)).experience;

const content = {
  title: 'T', description: 'What does range(3) give?', difficulty: 5, initialCode: '', expectedOutput: '', options: [],
  correctOptions: [], orderedItems: [], sampleSolution: '', hints: ['Think', 'Count'], explanation: 'The end is left out.',
  passage: '', wrongOptions: [],
};
const CHOICE = { ...content, type: 'singleChoice', options: ['0 to 2', '0 to 3', '1 to 3'], correctOptions: ['0 to 2'],
  wrongOptions: [{ option: '0 to 3', misconception: 'includes the end' }, { option: '1 to 3', misconception: 'starts at 1' }] };
const CODE = { ...content, type: 'debug', title: 'Code', initialCode: 'print(1', sampleSolution: 'print(1)' };

/** Plays the AI that reviews code: "good" is correct. */
let reviews;
const review = async ({ prompt }) => {
  reviews.push(prompt);
  const isCorrect = /Answer: <data>\ngood/.test(prompt);
  return { reasoning: 'r', isCorrect, reason: 'The loop runs too often', mistake: 'Includes the end' };
};

/** Tina's published missions, one per given content, for these students. */
let ids;
let classId;
let sessionId;
let code;
async function setUp(contents = [CHOICE, CODE], students = ['sam', 'sue']) {
  reviews = [];
  for (const collection of await db.listCollections()) await db.recursiveDelete(collection);
  const { centreId } = await centres.createCentre('tina', { name: 'C', city: 'Tunis', userName: 'tina' });
  await db.doc(`centres/${centreId}`).update({ status: 'approved' });
  ({ classId } = await classes.saveClass('tina', { centreId, name: 'K', language: 'Python', level: 'beginner' }));
  ({ code } = await classes.setClassCode('tina', { classId, action: 'get' }));
  ({ sessionId } = await missions.saveSession('tina', { classId, title: 'S', date: '2027-01-10' }));
  await db.doc('class_course_texts/c').set({ classId, pages: ['text'] });
  await db.doc('class_courses/c').set({ classId, status: 'ready', concepts: [{ id: 'c1', name: 'Loops', description: '' }],
    misconceptions: [{ id: 'm1', label: 'includes the end' }] });
  await missions.createClassMissions('tina', { classId, sessionId, courseId: 'c', conceptIds: ['c1'], count: 5, difficulty: 5,
    types: ['singleChoice', 'debug'], language: 'en' }, async () => ({ missions: contents }));
  ids = Object.fromEntries((await all('class_missions')).map(({ id, title }) => [title, id]));
  for (const uid of students) {
    await db.doc(`user_profiles/${uid}`).set({ experience: 500, elo: 100 });
    await classes.joinClass(uid, { code, name: uid });
  }
  await missions.publishClassMissions('tina', { classId, missionIds: Object.values(ids) });
}
beforeEach(() => setUp());

let next = 0;
const answer = (uid, title, value, attemptId = `try${next++}`) => answers.answerClassMission(
  uid, { missionId: ids[title], attemptId, answer: value, activeSeconds: 9 }, review,
);
const copyOf = (uid, title) => row(`class_assignments/${ids[title]}_${uid}`);

test('a wrong answer, then a success, with XP once', async () => {
  const wrong = await answer('sam', 'T', '0 to 3', 'a');
  assert.deepEqual(wrong, { correct: false, reason: '', xp: 0, isXpCapped: false });
  assert.deepEqual(await answer('sam', 'T', '0 to 2', 'b'),
    { correct: true, reason: '', xp: 100, isXpCapped: false, explanation: 'The end is left out.' });
  // The same answers again, as after a lost connection.
  assert.deepEqual(await answer('sam', 'T', '0 to 3', 'a'), wrong);
  assert.equal((await answer('sam', 'T', '0 to 2', 'b')).xp, 100);
  await assert.rejects(answer('sam', 'T', '0 to 2', 'c'), refusedFor('alreadySolved'));

  const copy = await copyOf('sam', 'T');
  assert.deepEqual([copy.attempts, copy.failed, copy.firstTry, copy.mistakes, copy.xpGiven], [2, 1, false, { m1: 'includes the end' }, 100]);
  assert.deepEqual(await row('user_profiles/sam'), { experience: 600, elo: 100 });
  const attempts = await all('class_attempts');
  assert.deepEqual(attempts.map(({ number, correct, aiReviewed }) => [number, correct, aiReviewed]).sort(), [[1, false, false], [2, true, false]]);
  // Nine seconds were claimed, but far less has passed.
  assert.ok(attempts.every(({ activeSeconds }) => activeSeconds < 9));
  assert.equal((await copyOf('sue', 'T')).attempts, 0);
});

test('the same answer sent many times at once counts once', async () => {
  const results = await Promise.all(Array.from({ length: 5 }, () => answer('sam', 'T', '0 to 2', 'same')));
  assert.ok(results.every(({ correct, xp }) => correct && xp === 100));
  assert.equal((await all('class_attempts')).length, 1);
  assert.equal(await xpOf('sam'), 600);
});

test('two correct answers at the same time give the XP once', async () => {
  const results = await Promise.allSettled([answer('sam', 'T', '0 to 2'), answer('sam', 'T', '0 to 2')]);
  assert.equal(results.filter(({ status }) => status === 'fulfilled').length, 1);
  assert.equal(await xpOf('sam'), 600);
});

test('an attempt id reaches neither another student nor another mission', async () => {
  await answer('sam', 'T', '0 to 3', 'x');
  await answer('sue', 'T', '0 to 2', 'x');
  await answer('sam', 'Code', 'good', 'x');
  assert.equal((await all('class_attempts')).length, 3);
  assert.equal((await copyOf('sam', 'T')).attempts, 1);
  await assert.rejects(answer('sam', 'T', '0 to 2', 'x'.repeat(41)), { code: 'invalid-argument' });
});

test('the AI reviews code, without the name of the student', async () => {
  const wrong = await answer('sam', 'Code', 'bad');
  assert.deepEqual([wrong.correct, wrong.reason], [false, 'The loop runs too often']);
  assert.ok(!reviews[0].includes('sam'));
  assert.deepEqual((await all('class_attempts'))[0].mistakes, [{ id: 'm1', label: 'includes the end' }]);
  // The starting code needs no review.
  assert.equal((await answer('sam', 'Code', ' print(1 ')).correct, false);
  assert.equal(reviews.length, 1);
  assert.equal((await answer('sam', 'Code', 'good')).correct, true);
});

test('when the AI fails, nothing is recorded and the answer can be sent again', async () => {
  const send = (generate) => answers.answerClassMission('sam', { missionId: ids.Code, attemptId: 'a', answer: 'good' }, generate);
  await assert.rejects(send(async () => { throw new Error('AI down'); }));
  await assert.rejects(send(async () => ({ reasoning: '' })));
  assert.equal((await all('class_attempts')).length, 0);
  assert.equal((await copyOf('sam', 'Code')).attempts, 0);
  assert.equal((await send(review)).correct, true);
});

test('only current students of an open class answer', async () => {
  const refused = refusedFor('notAllowed');
  await assert.rejects(answer('tina', 'T', '0 to 2'), refused);
  await assert.rejects(answer('sam', 'T', ' '), refusedFor('emptyAnswer'));
  await classes.archiveClass('tina', { classId, archived: true });
  await assert.rejects(answer('sam', 'T', '0 to 2'), refusedFor('classArchived'));
  await classes.archiveClass('tina', { classId, archived: false });
  const { centreId } = await row(`classes/${classId}`);
  await db.doc(`centres/${centreId}`).update({ status: 'suspended' });
  await assert.rejects(answer('sam', 'T', '0 to 2'), refusedFor('centreNotApproved'));
  await db.doc(`centres/${centreId}`).update({ status: 'approved' });
  // Removed while the AI is still reading the answer.
  await assert.rejects(answers.answerClassMission('sam', { missionId: ids.Code, attemptId: 'a', answer: 'good' }, async (args) => {
    await classes.removeStudent('tina', { classId, uid: 'sam' });
    return review(args);
  }), refused);
  assert.equal((await all('class_attempts')).length, 0);
  for (const call of [answers.takeClassHint, answers.giveUpClassMission, answers.startClassMission]) {
    await assert.rejects(call('sam', { missionId: ids.T, number: 1 }), refused);
  }
});

test('hints come one by one, and a hint sent twice counts once', async () => {
  const hint = (number) => answers.takeClassHint('sam', { missionId: ids.T, number });
  await assert.rejects(hint(2), { code: 'invalid-argument' });
  assert.deepEqual(await hint(1), { hints: ['Think'] });
  assert.deepEqual(await hint(1), { hints: ['Think'] });
  assert.equal((await copyOf('sam', 'T')).hintsUsed, 1);
  assert.deepEqual(await hint(2), { hints: ['Think', 'Count'] });
  await assert.rejects(hint(3), { code: 'invalid-argument' });
  assert.equal((await row(`class_missions/${ids.T}`)).started, true);
});

test('giving up shows the answer and ends the XP', async () => {
  const shown = await answers.giveUpClassMission('sam', { missionId: ids.T });
  assert.deepEqual([shown.solution, shown.explanation], ['0 to 2', 'The end is left out.']);
  assert.deepEqual([(await answer('sam', 'T', '0 to 2')).xp, await xpOf('sam')], [0, 500]);
  const copy = await copyOf('sam', 'T');
  assert.ok(copy.gaveUpAt && copy.solvedAt);
  assert.equal(copy.firstTry, false);
  // After a success it only shows the answer.
  await answer('sue', 'T', '0 to 2');
  await answers.giveUpClassMission('sue', { missionId: ids.T });
  assert.equal((await copyOf('sue', 'T')).gaveUpAt, null);
});

test('at most 300 XP a day come from classes', async () => {
  await setUp(Array.from({ length: 4 }, (_, i) => ({ ...CHOICE, title: `T${i}` })), ['sam']);
  const results = [];
  for (let i = 0; i < 4; i++) results.push(await answer('sam', `T${i}`, '0 to 2'));
  assert.deepEqual(results.map(({ xp, isXpCapped }) => [xp, isXpCapped]), [[100, false], [100, false], [100, false], [0, true]]);
  assert.equal(await xpOf('sam'), 800);
});

test('the tutor has its own limit, and its talk is not in the attempts', async () => {
  const seen = [];
  const ask = () => answers.askClassTutor('sam', { missionId: ids.T, question: 'why?', attempt: '0 to 3' },
    async ({ prompt }) => { seen.push(prompt); return { response: 'Look at the end' }; });
  assert.deepEqual(await ask(), { response: 'Look at the end' });
  await ask();
  await assert.rejects(ask(), refusedFor('aiLimit'));
  // It cannot give away what it does not know.
  assert.ok(!seen[0].includes('The end is left out'));
  assert.equal((await row(`class_conversations/${ids.T}_sam`)).messages.length, 4);
  assert.equal((await answer('sam', 'Code', 'good')).correct, true);
  await answer('sam', 'T', '0 to 3');
  const attempt = (await all('class_attempts')).find(({ missionId }) => missionId === ids.T);
  assert.equal(attempt.tutorUsed, true);
  assert.ok(!JSON.stringify(attempt).includes('why?'));
});

test('the teacher corrects a verdict of the AI', async () => {
  await answer('sam', 'Code', 'unusual', 'a');
  const attemptId = `${ids.Code}_sam_a`;
  const correct = (uid, id, value) => answers.setAttemptVerdict(uid, { attemptId: id, correct: value });
  await assert.rejects(correct('sam', attemptId, true), refusedFor('notAllowed'));
  await assert.rejects(correct('rival', attemptId, true), refusedFor('notAllowed'));
  await correct('tina', attemptId, true);
  await correct('tina', attemptId, true);
  let copy = await copyOf('sam', 'Code');
  assert.deepEqual([copy.firstTry, copy.failed, copy.mistakes, copy.xpGiven, await xpOf('sam')], [true, 0, {}, 100, 600]);
  // Back again: the XP stays, and is not given a second time.
  await correct('tina', attemptId, false);
  copy = await copyOf('sam', 'Code');
  assert.deepEqual([copy.solvedAt, copy.failed, copy.xpGiven], [null, 1, 100]);
  assert.equal((await answer('sam', 'Code', 'good')).xp, 0);
  assert.equal(await xpOf('sam'), 600);
  await answer('sam', 'T', '0 to 3', 'b');
  await assert.rejects(correct('tina', `${ids.T}_sam_b`, true), refusedFor('notAiReviewed'));
});

/** The totals worked out from the attempts alone. */
async function expected() {
  const students = {};
  for (const { missionId, uid, correct, number } of await all('class_attempts')) {
    const one = (students[missionId] ??= {})[uid] ??= { solved: false, firstTry: false };
    if (correct) one.solved = true;
    if (correct && number === 1) one.firstTry = true;
  }
  return Object.fromEntries(Object.entries(students).map(([id, list]) => [id, [
    Object.keys(list).length, Object.values(list).filter((one) => one.solved).length, Object.values(list).filter((one) => one.firstTry).length,
  ]]));
}
const totals = async () => Object.fromEntries(Object.entries((await row(`class_stats/${sessionId}`)).missions)
  .map(([id, { tried, solved, firstTry }]) => [id, [tried, solved, firstTry]]));

test('many answers and recalculations at once end in the right totals', async () => {
  const students = ['s1', 's2', 's3', 's4', 's5', 's6'];
  await setUp([CHOICE, CODE], students);
  // Like the trigger: a recalculation after each answer, some twice, and again after a failure.
  const recalculate = async () => {
    for (let i = 0; i < 5; i++) {
      try {
        return await updateSessionStats(sessionId);
      } catch (error) {
        if (error.code !== 10 || i === 4) throw error;
      }
    }
    return undefined;
  };
  await Promise.all(students.map(async (uid, i) => {
    if (i % 2) await answer(uid, 'T', '0 to 3');
    if (i % 2) await recalculate();
    await answer(uid, 'T', i === 5 ? '1 to 3' : '0 to 2');
    await Promise.all([recalculate(), i === 0 ? recalculate() : answer(uid, 'Code', i % 3 ? 'good' : 'bad')]);
    await recalculate();
  }));
  assert.deepEqual(await totals(), await expected());
  const { revision, missions: before, students: count } = await row(`class_stats/${sessionId}`);
  assert.equal(count, 6);
  assert.ok(revision >= 6);
  await updateSessionStats(sessionId);
  assert.deepEqual((await row(`class_stats/${sessionId}`)).missions, before);
});

test('a whole class opens and answers the same mission at once', async () => {
  const students = Array.from({ length: 25 }, (_, i) => `s${i}`);
  await setUp([CHOICE], students);
  await Promise.all(students.map((uid) => answers.startClassMission(uid, { missionId: ids.T })));
  const results = await Promise.all(students.map((uid, i) => answer(uid, 'T', i % 5 ? '0 to 2' : '0 to 3')));
  assert.equal(results.filter(({ correct }) => correct).length, 20);
  await updateSessionStats(sessionId);
  assert.deepEqual((await totals())[ids.T], [25, 20, 20]);
});

test('totals keep former students, and leave out withdrawn missions', async () => {
  await answer('sam', 'T', '0 to 3', 'a');
  await answer('sue', 'T', '0 to 2');
  await answer('sam', 'Code', 'good');
  await classes.leaveClass('sam', { classId });
  await updateSessionStats(sessionId);
  assert.deepEqual((await totals())[ids.T], [2, 1, 1]);
  assert.deepEqual((await row(`class_stats/${sessionId}`)).missions[ids.T].mistakes, { m1: { label: 'includes the end', students: 1 } });
  assert.ok((await all('class_attempts')).filter(({ uid }) => uid === 'sam').every(({ hidden }) => hidden));
  assert.equal((await row(`class_stats/${sessionId}_sam`)).hidden, true);
  await assert.rejects(answers.setAttemptVerdict('tina', { attemptId: `${ids.T}_sam_a`, correct: true }), refusedFor('notAllowed'));
  await classes.joinClass('sam', { code, name: 'sam' });
  assert.equal((await row(`class_stats/${sessionId}_sam`)).hidden, false);

  await missions.withdrawClassMission('tina', { missionId: ids.T });
  await updateSessionStats(sessionId);
  assert.deepEqual(Object.keys(await totals()), [ids.Code]);
  await assert.rejects(answer('sue', 'T', '0 to 2'), refusedFor('missionWithdrawn'));
});

/** Collects messages instead of sending them. */
const collector = () => {
  const sent = [];
  return { sent, send: async (uids, { title, body }) => sent.push(`${[...uids].sort()} ${title}: ${body}`) };
};

test('students hear once about new missions, only about their own', async () => {
  await setUp([CHOICE, CODE, { ...CHOICE, title: 'For Sam' }]);
  await db.doc(`class_missions/${ids['For Sam']}`).update({ targets: ['sam'] });
  await classes.leaveClass('sue', { classId });
  await classes.joinClass('zoe', { code, name: 'zoe' });
  const { sent, send } = collector();
  await notifications.notifyPublished(Object.values(ids), send);
  assert.deepEqual(sent, ['sam K: 3 new missions', 'zoe K: 2 new missions']);
  // The missions are published, whatever happens to the messages.
  await notifications.notifyPublished(Object.values(ids), async () => { throw new Error('down'); });
});

test('a reminder once, by day, for unfinished missions', async () => {
  const at = (iso) => new Date(iso);
  await Promise.all(Object.values(ids).map((id) => db.doc(`class_missions/${id}`)
    .update({ dueAt: at('2030-05-10T22:59:00Z'), publishedAt: at('2030-05-08T09:00:00Z') })));
  await answer('sam', 'T', '0 to 2');
  await answers.giveUpClassMission('sue', { missionId: ids.T });
  await answers.giveUpClassMission('sue', { missionId: ids.Code });
  const { sent, send } = collector();
  const remind = (iso) => notifications.remindDueMissions(Date.parse(iso), send);
  assert.equal(await remind('2030-05-09T20:00:00Z'), 0, 'too early');
  assert.equal(await remind('2030-05-09T23:30:00Z'), 0, 'at night');
  await db.doc(`classes/${classId}`).update({ archived: true });
  assert.equal(await remind('2030-05-10T09:00:00Z'), 0, 'archived');
  await db.doc(`classes/${classId}`).update({ archived: false });
  await Promise.all([remind('2030-05-10T09:00:00Z'), remind('2030-05-10T09:00:00Z')]);
  assert.deepEqual(sent, ['sam K: 1 mission is due in less than 24 hours']);
  assert.equal(await remind('2030-05-10T10:00:00Z'), 0, 'reminded already');
});

test('no reminder right after the publication', async () => {
  await db.doc(`class_missions/${ids.T}`)
    .update({ dueAt: new Date('2030-05-10T18:00:00Z'), publishedAt: new Date('2030-05-10T08:00:00Z') });
  const { sent, send } = collector();
  assert.equal(await notifications.remindDueMissions(Date.parse('2030-05-10T09:00:00Z'), send), 0);
  assert.equal(await notifications.remindDueMissions(Date.parse('2030-05-10T14:00:00Z'), send), 1);
  assert.equal(sent.length, 1);
});

test('a phone belongs to who uses it now, and dead phones are forgotten', async () => {
  const [phone, gone] = ['a', 'b'].map((c) => c.repeat(30));
  await notifications.registerDevice('sam', { token: phone, enabled: true });
  await notifications.registerDevice('sue', { token: phone, enabled: true });
  await notifications.registerDevice('sam', { token: phone, enabled: false });
  assert.equal((await row(`user_devices/${phone}`)).userId, 'sue');
  await assert.rejects(notifications.registerDevice('sam', { token: 'a/b', enabled: true }), { code: 'invalid-argument' });

  await notifications.registerDevice('sue', { token: gone, enabled: true });
  const calls = [];
  await notifications.sendPush(['sue', 'sam'], { title: 'K', body: 'B', classId }, {
    sendEachForMulticast: async (message) => {
      calls.push(message);
      return { responses: message.tokens.map((token) => (token === gone
        ? { error: { code: 'messaging/registration-token-not-registered' } } : { success: true })) };
    },
  });
  assert.deepEqual([calls.length, calls[0].tokens.sort(), calls[0].data], [1, [phone, gone], { classId }]);
  assert.deepEqual((await all('user_devices')).map(({ id }) => id), [phone]);
  await notifications.registerDevice('sue', { token: phone, enabled: false });
  assert.equal((await all('user_devices')).length, 0);
});
