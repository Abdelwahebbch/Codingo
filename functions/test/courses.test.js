// Run with: firebase emulators:exec --only firestore,storage --project demo-courses "npm --prefix functions run test:courses"
// Few AI calls per day, so that the tests reach the limits.
Object.assign(process.env, {
  CLASS_AI_COURSES: '3', CLASS_AI_MISSIONS: '6', CLASS_AI_STUDENT_TUTOR: '2', CLASS_AI_STUDENT_GRADING: '4', CENTRE_AI: '12',
});
import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { COURSE, makePdf, makePptx } from './samples.js';

// Loaded here, after the limits above are set.
const [centres, classes, courses, missions, { countClassAi }, { PDF, PPTX }] = await Promise.all([
  '../src/centres.js', '../src/classes.js', '../src/courses.js', '../src/class_missions.js',
  '../src/class_limits.js', '../src/extract.js',
].map((path) => import(path)));

initializeApp({ projectId: 'demo-courses', storageBucket: 'demo-courses.appspot.com' });
const db = getFirestore();
const bucket = getStorage().bucket();
const DAY = 24 * 3600 * 1000;

beforeEach(async () => {
  for (const collection of await db.listCollections()) await db.recursiveDelete(collection);
  await bucket.deleteFiles({ force: true });
});

const row = async (path) => (await db.doc(path).get()).data();
const all = async (table) => (await db.collection(table).get()).docs.map((doc) => ({ id: doc.id, ...doc.data() }));
const refusedFor = (reason) => (error) => {
  assert.equal(error.details?.reason, reason);
  return true;
};

/** Plays the AI: an outline with two concepts, and single-choice missions. */
let calls;
beforeEach(() => { calls = []; });
async function generate({ prompt, schema }) {
  calls.push(prompt);
  if (schema.properties.concepts) {
    return { concepts: [
      { name: 'Loops', description: 'Repeat', pages: [1], misconceptions: ['includes the end'] },
      { name: 'Lists', description: 'Keep order', pages: [2], misconceptions: ['starts at 1'] },
    ] };
  }
  return { missions: Array.from({ length: schema.properties.missions.minItems }, (_, i) => ({
    title: `Mission ${calls.length}.${i}`, description: 'What does range(3) give?', type: 'singleChoice', difficulty: 5,
    initialCode: '', expectedOutput: '', options: ['0 to 2', '0 to 3', '1 to 3'], correctOptions: ['0 to 2'],
    orderedItems: [], sampleSolution: '', hints: ['Think', 'Count'], explanation: 'The end is left out.',
    passage: 'and never the number 3 itself',
    wrongOptions: [{ option: '0 to 3', misconception: 'Includes the end' }, { option: '1 to 3', misconception: 'counts from one' }],
  })) };
}

/** Tina's class with a session and two students. */
async function setUp() {
  const { centreId } = await centres.createCentre('tina', { name: 'C', city: 'Tunis', userName: 'tina' });
  await db.doc(`centres/${centreId}`).update({ status: 'approved' });
  const { classId } = await classes.saveClass('tina', { centreId, name: 'K', language: 'Python', level: 'beginner' });
  const { code } = await classes.setClassCode('tina', { classId, action: 'get' });
  const { sessionId } = await missions.saveSession('tina', { classId, title: 'Loops', date: '2027-01-10' });
  const join = (uid) => classes.joinClass(uid, { code, name: uid });
  await join('sam');
  await join('sue');
  return { centreId, classId, sessionId, join };
}
let files = 0;
async function upload({ centreId, classId }, bytes = makePdf(COURSE), contentType = PDF) {
  const courseId = `course${files++}`;
  await bucket.file(`courses/${centreId}/tina/${courseId}`).save(bytes, { contentType });
  return courses.addCourse('tina', { classId, courseId, title: 'Course' });
}
async function readyCourse(where) {
  const { courseId } = await upload(where);
  await courses.processCourse(courseId, generate);
  return courseId;
}
const request = ({ classId, sessionId }, courseId, changes) => ({
  classId, sessionId, courseId, conceptIds: ['c1'], count: 2, difficulty: 2, types: ['singleChoice'], language: 'en', ...changes,
});
/** A class with two drafts. */
async function withDrafts() {
  const where = await setUp();
  const courseId = await readyCourse(where);
  await missions.createClassMissions('tina', request(where, courseId), generate);
  const [first, second] = (await all('class_missions')).map(({ id }) => id);
  const publish = (missionIds, options) => missions.publishClassMissions('tina', { classId: where.classId, missionIds, ...options });
  return { ...where, courseId, first, second, publish };
}

test('a course is read once, even when the event arrives twice', async () => {
  const where = await setUp();
  const { courseId } = await upload(where);
  await Promise.all([courses.processCourse(courseId, generate), courses.processCourse(courseId, generate)]);
  await courses.processCourse(courseId, generate);
  assert.equal(calls.length, 1);
  assert.match(calls[0], /<data>\n\[Page 1\]/);
  const course = await row(`class_courses/${courseId}`);
  assert.deepEqual([course.status, course.pageCount, course.concepts.map(({ id }) => id)], ['ready', 2, ['c1', 'c2']]);

  // The same file in another class costs no AI call either.
  const { classId } = await classes.saveClass('tina', { centreId: where.centreId, name: 'K2', language: 'Python', level: 'beginner' });
  const again = await readyCourse({ ...where, classId });
  assert.equal(calls.length, 1);
  assert.deepEqual((await row(`class_courses/${again}`)).concepts, course.concepts);
});

test('wrong files are refused and deleted, unusable ones explained', async () => {
  const where = await setUp();
  const refused = refusedFor('badFile');
  await assert.rejects(upload(where, Buffer.from('<html>'), PDF), refused);
  await assert.rejects(upload(where, makePdf(COURSE), 'text/plain'), refused);
  await assert.rejects(upload(where, makePdf(COURSE), PPTX), refused);
  assert.equal((await bucket.getFiles())[0].length, 0);
  await assert.rejects(courses.addCourse('tina', { classId: where.classId, courseId: 'none', title: 'x' }), refusedFor('noFile'));

  const { courseId } = await upload(where, makePptx(['Hi']), PPTX);
  await courses.processCourse(courseId, generate);
  assert.deepEqual([(await row(`class_courses/${courseId}`)).status, (await row(`class_courses/${courseId}`)).error], ['failed', 'noText']);
  assert.equal(calls.length, 0);
});

test('a failed analysis can be tried again', async () => {
  const where = await setUp();
  const { courseId } = await upload(where);
  await courses.processCourse(courseId, async () => { throw new Error('AI down'); });
  assert.equal((await row(`class_courses/${courseId}`)).error, 'failed');
  await courses.retryCourse('tina', { courseId });
  assert.equal((await row(`class_courses/${courseId}`)).status, 'queued');
  await courses.processCourse(courseId, generate);
  assert.equal((await row(`class_courses/${courseId}`)).status, 'ready');
});

test('the teacher corrects the concepts', async () => {
  const where = await setUp();
  const courseId = await readyCourse(where);
  const save = (concepts) => courses.saveConcepts('tina', { courseId, concepts });
  await save([{ id: 'c2', name: 'Arrays', description: '' }, { name: 'New', description: 'x' }]);
  const { concepts } = await row(`class_courses/${courseId}`);
  assert.deepEqual(concepts.map(({ name, pages }) => [name, pages]), [['Arrays', [2]], ['New', []]]);
  assert.equal(concepts[0].id, 'c2');
  await assert.rejects(save([{ name: 'A' }, { name: 'a ' }]), refusedFor('sameConcept'));
  await assert.rejects(courses.saveConcepts('sam', { courseId, concepts }), refusedFor('notAllowed'));
});

test('missions arrive as drafts, with shared mistakes and hidden answers', async () => {
  const { classId, sessionId, courseId, first } = await withDrafts();
  const mission = await row(`class_missions/${first}`);
  assert.deepEqual([mission.status, mission.conceptName, mission.difficulty], ['draft', 'Loops', 2]);
  assert.ok(!JSON.stringify(mission).includes('The end is left out'));
  assert.equal((await all('class_assignments')).length, 0);
  const { keys } = await missions.getClassMissionKeys('tina', { sessionId });
  assert.deepEqual(keys[first].misconceptions.map(({ id }) => id), ['m1', 'm3']);
  assert.deepEqual((await row(`class_courses/${courseId}`)).misconceptions.map(({ label }) => label),
    ['includes the end', 'starts at 1', 'counts from one']);
  await assert.rejects(missions.getClassMissionKeys('sam', { sessionId }), refusedFor('notAllowed'));

  // One concept fails, the other one still gets its missions.
  const result = await missions.createClassMissions('tina', request({ classId, sessionId }, courseId, { conceptIds: ['c1', 'c2'] }),
    (args) => (args.prompt.includes('Lists.') ? Promise.reject(new Error('no')) : generate(args)));
  assert.deepEqual(result, { created: 2, failed: ['c2'] });
  await assert.rejects(missions.createClassMissions('sam', request({ classId, sessionId }, courseId), generate), refusedFor('notAllowed'));
});

test('publishing gives each student a copy without the answer', async () => {
  const { first, second, publish } = await withDrafts();
  assert.deepEqual(await publish([first, second], { dueAt: '2099-01-10T18:00' }), { published: 2 });
  assert.deepEqual(await publish([first, second]), { published: 0 });
  const copies = await all('class_assignments');
  assert.equal(copies.length, 4);
  const text = JSON.stringify(copies);
  for (const secret of ['The end is left out', 'includes the end', 'Includes the end', 'Think', 'solution', 'correct', 'targets']) {
    assert.ok(!text.includes(secret), secret);
  }
  assert.equal(copies[0].dueAt.toDate().toISOString(), '2099-01-10T17:00:00.000Z');
  await assert.rejects(missions.deleteClassMission('tina', { missionId: first }), refusedFor('notADraft'));
});

test('late joiners get missions for the whole class, never targeted ones', async () => {
  const { classId, first, second, publish, join } = await withDrafts();
  await publish([first]);
  await publish([second], { targets: ['sam'] });
  assert.deepEqual((await all('class_assignments')).map(({ id }) => id).sort(), [`${first}_sam`, `${first}_sue`, `${second}_sam`].sort());

  await join('lea');
  const late = await row(`class_assignments/${first}_lea`);
  assert.equal(await row(`class_assignments/${second}_lea`), undefined);
  // This is how the report knows that Lea was not there yet.
  const { joinedAt } = await row(`class_members/${classId}_lea`);
  assert.ok(late.publishedAt.toMillis() < joinedAt.toMillis());

  // Leaving hides the work, coming back shows it again and adds what is new.
  await missions.startClassMission('sam', { missionId: second });
  await classes.leaveClass('sam', { classId });
  assert.deepEqual((await all('class_assignments')).filter(({ uid }) => uid === 'sam').map(({ hidden }) => hidden), [true, true]);
  await assert.rejects(missions.startClassMission('sam', { missionId: first }), refusedFor('notAllowed'));
  const { missionId: third } = await missions.copyClassMission('tina', { missionId: first });
  await publish([third]);
  assert.equal(await row(`class_assignments/${third}_sam`), undefined);
  await join('sam');
  const own = (await all('class_assignments')).filter(({ uid }) => uid === 'sam');
  assert.deepEqual(own.map(({ hidden }) => hidden), [false, false, false]);
  assert.ok((await row(`class_assignments/${second}_sam`)).startedAt);
  await classes.leaveClass('sue', { classId });
  const { missionId: fourth } = await missions.copyClassMission('tina', { missionId: first });
  await assert.rejects(publish([fourth], { targets: ['sue'] }), refusedFor('studentLeft'));
});

test('joining and publishing at the same time leaves nobody out', async () => {
  const { first, second, publish, join } = await withDrafts();
  const students = ['a1', 'a2', 'a3', 'a4', 'a5'];
  await Promise.all([publish([first, second]), ...students.map(join)]);
  assert.equal((await all('class_assignments')).length, 2 * (students.length + 2));
});

test('a mission is locked once a student has started', async () => {
  const { first, publish } = await withDrafts();
  const { keys } = await missions.getClassMissionKeys('tina', { sessionId: (await row(`class_missions/${first}`)).sessionId });
  const edited = {
    ...await row(`class_missions/${first}`), ...keys[first], title: 'Edited', orderedItems: [],
    wrongOptions: keys[first].misconceptions.map(({ option, label }) => ({ option, misconception: label })),
  };
  const save = (changes) => missions.saveClassMission('tina', { missionId: first, fields: { ...edited, ...changes } });
  await publish([first]);
  await save({});
  assert.deepEqual((await all('class_assignments')).map(({ title }) => title), ['Edited', 'Edited']);
  await assert.rejects(save({ correctOptions: ['0 to 2', '0 to 3'] }), refusedFor('invalidMission'));

  await missions.startClassMission('sam', { missionId: first });
  const { startedAt } = await row(`class_assignments/${first}_sam`);
  await missions.startClassMission('sam', { missionId: first });
  assert.deepEqual((await row(`class_assignments/${first}_sam`)).startedAt, startedAt);
  await assert.rejects(save({ title: 'Too late' }), refusedFor('missionStarted'));
  assert.equal((await row(`class_mission_keys/${first}`)).explanation, 'The end is left out.');

  await missions.withdrawClassMission('tina', { missionId: first });
  assert.ok((await all('class_assignments')).every(({ withdrawn }) => withdrawn));
  await assert.rejects(missions.startClassMission('sue', { missionId: first }), refusedFor('missionWithdrawn'));
  const { missionId } = await missions.copyClassMission('tina', { missionId: first });
  const copy = await row(`class_missions/${missionId}`);
  assert.deepEqual([copy.status, copy.started, copy.replaces], ['draft', false, first]);
  await missions.saveClassMission('tina', { missionId, fields: { ...edited, title: 'Corrected' } });
  await publish([missionId]);
  assert.equal((await row(`class_assignments/${missionId}_sam`)).title, 'Corrected');
});

test('a start and an edit at the same time never both count', async () => {
  const { first, publish } = await withDrafts();
  await publish([first]);
  const key = await row(`class_mission_keys/${first}`);
  const fields = { ...await row(`class_missions/${first}`), ...key, title: 'Edited',
    wrongOptions: key.misconceptions.map(({ option, label }) => ({ option, misconception: label })) };
  const [start, edit] = await Promise.allSettled([
    missions.startClassMission('sam', { missionId: first }), missions.saveClassMission('tina', { missionId: first, fields }),
  ]);
  assert.equal(start.status, 'fulfilled');
  const { title } = await row(`class_assignments/${first}_sam`);
  assert.equal(title === 'Edited', edit.status === 'fulfilled');
  assert.equal((await row(`class_missions/${first}`)).title, title);
});

test('scheduled missions are published at their time', async () => {
  const { classId, first, second, publish } = await withDrafts();
  await publish([first, second], { publishAt: '2099-01-10T18:00' });
  assert.equal((await row(`class_missions/${first}`)).status, 'scheduled');
  assert.equal((await all('class_assignments')).length, 0);
  assert.equal(await missions.publishDueMissions(), 0);
  const then = Date.parse('2099-01-10T17:00:00Z');
  await classes.archiveClass('tina', { classId, archived: true });
  assert.equal(await missions.publishDueMissions(then), 0);
  await classes.archiveClass('tina', { classId, archived: false });
  await Promise.all([missions.publishDueMissions(then), missions.publishDueMissions(then)]);
  assert.equal((await all('class_assignments')).length, 4);
  const { missionId } = await missions.copyClassMission('tina', { missionId: first });
  await assert.rejects(publish([missionId], { publishAt: '2099-01-10T18:00', dueAt: '2099-01-10T17:00' }), refusedFor('dueTooEarly'));
});

test('an archived class or another teacher changes nothing', async () => {
  const { classId, sessionId, courseId, first, publish } = await withDrafts();
  const actions = (uid) => [
    () => missions.saveSession(uid, { classId, title: 'x', date: '2027-01-01' }),
    () => missions.regenerateClassMission(uid, { missionId: first }, generate),
    () => missions.saveClassMission(uid, { missionId: first, fields: {} }),
    () => missions.publishClassMissions(uid, { classId, missionIds: [first] }),
    () => missions.copyClassMission(uid, { missionId: first }),
    () => missions.deleteClassMission(uid, { missionId: first }),
    () => missions.createClassMissions(uid, request({ classId, sessionId }, courseId), generate),
    () => courses.addCourse(uid, { classId, courseId: 'x', title: 'x' }),
    () => courses.deleteCourse(uid, { courseId }),
  ];
  for (const action of actions('rival')) await assert.rejects(action, refusedFor('notAllowed'));
  await classes.archiveClass('tina', { classId, archived: true });
  for (const action of actions('tina')) await assert.rejects(action, refusedFor('classArchived'));
  await classes.archiveClass('tina', { classId, archived: false });
  const { title } = await row(`class_missions/${first}`);
  await missions.regenerateClassMission('tina', { missionId: first }, generate);
  assert.notEqual((await row(`class_missions/${first}`)).title, title);
  await publish([first]);
  await assert.rejects(missions.regenerateClassMission('tina', { missionId: first }, generate), refusedFor('notADraft'));
});

test('the tutor and the teacher can never use up the grading calls', async () => {
  const count = (kind, uid = 'sam', classId = 'k') => countClassAi(kind, { classId, centreId: 'c', uid });
  const refused = refusedFor('aiLimit');
  await Promise.all([count('tutor'), count('tutor')]);
  await assert.rejects(count('tutor'), refused); // 2 per student
  await count('grading');
  await count('tutor', 'sue');
  // Half of the 12 calls of the centre are for everything but grading.
  await countClassAi('course', { classId: 'k2', centreId: 'c' });
  await countClassAi('missions', { classId: 'k2', centreId: 'c' });
  await count('tutor', 'sue');
  await assert.rejects(count('tutor', 'lea'), refused);
  await assert.rejects(countClassAi('missions', { classId: 'k3', centreId: 'c' }), refused);
  for (let i = 0; i < 3; i++) await count('grading');
  await assert.rejects(count('grading'), refused); // 4 per student
  await count('grading', 'sue');
  await count('grading', 'sue');
  await assert.rejects(count('grading', 'lea'), refused); // 12 per centre
  await countClassAi('grading', { classId: 'k', centreId: 'other', uid: 'lea' });
  // A new day starts from zero.
  for (const { id } of await all('class_ai_usage')) await db.doc(`class_ai_usage/${id}`).update({ day: '2020-01-01' });
  await count('tutor');
  assert.equal(await row('ai_usage/sam'), undefined);
});

test('files that never became a course are deleted after a day', async () => {
  const where = await setUp();
  const courseId = await readyCourse(where);
  await bucket.file(`courses/${where.centreId}/tina/stray`).save('x');
  assert.equal(await courses.deleteStrayFiles(), 0);
  assert.equal(await courses.deleteStrayFiles(Date.now() + 2 * DAY), 1);
  assert.deepEqual((await bucket.getFiles())[0].map(({ name }) => name), [`courses/${where.centreId}/tina/${courseId}`]);

  // A deleted class takes its courses, files and missions with it.
  await missions.createClassMissions('tina', request(where, courseId), generate);
  await db.doc(`classes/${where.classId}`).update({ deleteAt: Timestamp.fromMillis(Date.now() - 1) });
  await classes.deleteExpiredClasses();
  assert.equal((await bucket.getFiles())[0].length, 0);
  for (const collection of await db.listCollections()) {
    const left = (await collection.where('classId', '==', where.classId).get()).size;
    assert.equal(left, 0, collection.id);
  }
});
