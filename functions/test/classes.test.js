// Run with: firebase emulators:exec --only firestore --project demo-classes "npm --prefix functions run test:classes"
import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import * as centres from '../src/centres.js';
import * as classes from '../src/classes.js';
import { MAX_ACTIVE_CLASSES, MAX_WRONG_CODES } from '../src/class_limits.js';

initializeApp({ projectId: 'demo-classes' });
const db = getFirestore();
const DAY = 24 * 3600 * 1000;

beforeEach(async () => {
  for (const collection of await db.listCollections()) await db.recursiveDelete(collection);
});

const row = async (path) => (await db.doc(path).get()).data();
const refusedFor = (reason) => (error) => {
  assert.equal(error.details?.reason, reason);
  return true;
};
const fields = { name: ' Python  A ', language: 'Python', level: 'beginner' };

/** A centre with Boss as its admin. */
async function centre({ status = 'approved', admin = 'boss' } = {}) {
  const { centreId } = await centres.createCentre(admin, { name: 'C', city: 'Tunis', userName: admin });
  if (status !== 'pending') await db.doc(`centres/${centreId}`).update({ status });
  return centreId;
}
async function hire(centreId, uid, role) {
  const { code } = await centres.inviteTeacher('boss', { centreId, role });
  assert.equal((await centres.acceptInvite(uid, { code, name: uid })).status, 'joined');
}
/** A class of Tina, with its code. */
async function classOfTina() {
  const centreId = await centre();
  await hire(centreId, 'tina');
  const { classId } = await classes.saveClass('tina', { ...fields, centreId });
  const { code } = await classes.setClassCode('tina', { classId, action: 'get' });
  return { centreId, classId, code };
}
const join = (uid, code) => classes.joinClass(uid, { code, name: uid });
const status = async (uid, code) => (await classes.previewClass(uid, { code })).status;

/** Everything only a teacher of the class may do. */
const teacherActions = (uid, classId) => [
  () => classes.saveClass(uid, { ...fields, classId }),
  () => classes.archiveClass(uid, { classId, archived: true }),
  () => classes.setClassCode(uid, { classId, action: 'get' }),
  () => classes.removeStudent(uid, { classId, uid: 'sam' }),
];

test('a pending or suspended centre can do nothing', async () => {
  const centreId = await centre({ status: 'pending' });
  const refused = refusedFor('centreNotApproved');
  await assert.rejects(classes.saveClass('boss', { ...fields, centreId }), refused);
  await assert.rejects(centres.inviteTeacher('boss', { centreId }), refused);
  await assert.rejects(
    centres.createCentre('boss', { name: 'D', city: 'Sfax', userName: 'boss' }), refusedFor('centrePending'),
  );

  await db.doc(`centres/${centreId}`).update({ status: 'approved' });
  const { classId } = await classes.saveClass('boss', { ...fields, centreId });
  const { code } = await classes.setClassCode('boss', { classId, action: 'get' });
  await db.doc(`centres/${centreId}`).update({ status: 'suspended' });
  for (const action of teacherActions('boss', classId)) await assert.rejects(action, refused);
  assert.equal(await status('sam', code), 'closed');
});

test('an invite works once, for a week', async () => {
  const centreId = await centre();
  const { code } = await centres.inviteTeacher('boss', { centreId });
  const accept = (uid) => centres.acceptInvite(uid, { code: code.toLowerCase(), name: uid });
  assert.deepEqual(await accept('boss'), { status: 'joined', centreId }); // Already in: keeps the invite.
  assert.deepEqual(await accept('tina'), { status: 'joined', centreId });
  assert.equal((await accept('tom')).status, 'notFound');
  assert.equal((await row(`centre_members/${centreId}_tina`)).role, 'teacher');
  await assert.rejects(centres.inviteTeacher('tina', { centreId }), refusedFor('notAllowed'));

  const late = await centres.inviteTeacher('boss', { centreId });
  const expiresAt = (await row(`centre_invites/${late.code}`)).expiresAt.toMillis();
  assert.ok(Math.abs(expiresAt - Date.now() - 7 * DAY) < 60_000);
  await db.doc(`centre_invites/${late.code}`).update({ expiresAt: Timestamp.fromMillis(Date.now() - 1) });
  assert.equal((await centres.acceptInvite('tom', { code: late.code, name: 'tom' })).status, 'notFound');
  assert.equal(await centres.deleteExpiredInvites(), 1);
});

test('a class is only managed by its teacher', async () => {
  const { centreId, classId } = await classOfTina();
  assert.equal((await row(`classes/${classId}`)).name, 'Python A');
  await hire(centreId, 'tom');
  for (const uid of ['tom', 'bob', 'boss']) {
    for (const action of teacherActions(uid, classId)) await assert.rejects(action, refusedFor('notAllowed'));
  }
  await assert.rejects(classes.saveClass('bob', { ...fields, centreId }), refusedFor('notAllowed'));
  await assert.rejects(classes.saveClass('tina', { ...fields, classId, language: 'COBOL' }), { code: 'invalid-argument' });
  await classes.saveClass('tina', { ...fields, classId, name: 'B' });
  assert.equal((await row(`classes/${classId}`)).name, 'B');
});

test('removing a teacher cuts access at once and moves the classes', async () => {
  const { centreId, classId, code } = await classOfTina();
  await join('sam', code);
  await assert.rejects(centres.removeTeacher('tina', { centreId, uid: 'boss' }), refusedFor('notAllowed'));
  await assert.rejects(centres.removeTeacher('boss', { centreId, uid: 'boss' }), refusedFor('notYourself'));
  assert.deepEqual(await centres.removeTeacher('boss', { centreId, uid: 'tina' }), { transferred: 1 });

  for (const action of teacherActions('tina', classId)) await assert.rejects(action, refusedFor('notAllowed'));
  await assert.rejects(classes.saveClass('tina', { ...fields, centreId }), refusedFor('notAllowed'));
  const moved = await row(`classes/${classId}`);
  assert.deepEqual([moved.teacherId, moved.teacherName], ['boss', 'boss']);
  assert.equal(await row(`centre_members/${centreId}_tina`), undefined);
  assert.equal((await row(`class_members/${classId}_sam`)).status, 'active');
  await classes.saveClass('boss', { ...fields, classId });
});

test('being named as the teacher is not enough without the centre', async () => {
  const { centreId, classId } = await classOfTina();
  await db.doc(`centre_members/${centreId}_tina`).delete();
  for (const action of teacherActions('tina', classId)) await assert.rejects(action, refusedFor('notAllowed'));
});

test('an admin gives a class to another member', async () => {
  const { centreId, classId } = await classOfTina();
  const give = (by, uid) => centres.transferClass(by, { classId, uid });
  await assert.rejects(give('boss', 'tom'), refusedFor('notInCentre'));
  await hire(centreId, 'tom');
  await assert.rejects(give('tina', 'tom'), refusedFor('notAllowed'));
  await give('boss', 'tom');
  assert.equal((await row(`classes/${classId}`)).teacherId, 'tom');
  await assert.rejects(classes.saveClass('tina', { ...fields, classId }), refusedFor('notAllowed'));
});

test('a teacher has a limited number of active classes', async () => {
  const { centreId, classId } = await classOfTina();
  for (let i = 1; i < MAX_ACTIVE_CLASSES; i++) await classes.saveClass('tina', { ...fields, centreId });
  const refused = refusedFor('tooManyClasses');
  await assert.rejects(classes.saveClass('tina', { ...fields, centreId }), refused);
  await classes.archiveClass('tina', { classId, archived: true });
  await classes.saveClass('tina', { ...fields, centreId });
  await assert.rejects(classes.archiveClass('tina', { classId, archived: false }), refused);
  // Taking over the classes of a removed teacher always works.
  await classes.saveClass('boss', { ...fields, centreId });
  assert.equal((await centres.removeTeacher('boss', { centreId, uid: 'tina' })).transferred, MAX_ACTIVE_CLASSES + 1);
});

test('students join once, with a code typed in any way', async () => {
  const { classId, code } = await classOfTina();
  assert.match(code, /^[2-9A-HJKMNP-Z]{7}$/);
  const typed = ` ${code.slice(0, 3).toLowerCase()}-${code.slice(3)}`;
  const preview = await classes.previewClass('sam', { code: typed });
  assert.deepEqual(preview, {
    status: 'open', classId, className: 'Python A', teacherName: 'tina', centreName: 'C', language: 'Python', wasMember: false,
  });
  assert.equal(await row(`class_members/${classId}_sam`), undefined);
  assert.deepEqual(await join('sam', typed), { status: 'joined', classId });
  const first = await row(`class_members/${classId}_sam`);
  assert.deepEqual(await join('sam', code), { status: 'joined', classId });
  assert.deepEqual(await row(`class_members/${classId}_sam`), first);
  assert.equal(await status('tina', code), 'ownClass');
});

test('codes can be turned off and replaced', async () => {
  const { classId, code } = await classOfTina();
  const set = (action) => classes.setClassCode('tina', { classId, action });
  assert.deepEqual(await set('disable'), { code, active: false });
  assert.equal((await join('sam', code)).status, 'closed');
  assert.deepEqual(await set('enable'), { code, active: true });
  const next = await set('regenerate');
  assert.notEqual(next.code, code);
  assert.equal(await status('sam', code), 'notFound');
  assert.equal(await status('sam', next.code), 'open');
  await classes.archiveClass('tina', { classId, archived: true });
  assert.equal(await status('sam', next.code), 'closed');
});

test('wrong codes are limited in previewClass alone and in joinClass alone', async () => {
  const { code } = await classOfTina();
  const calls = { eve: (given) => classes.previewClass('eve', { code: given }), mal: (given) => join('mal', given) };
  for (const attempt of Object.values(calls)) {
    for (let i = 0; i < MAX_WRONG_CODES; i++) assert.equal((await attempt('WRONG22')).status, 'notFound');
    assert.equal((await attempt('WRONG22')).status, 'tooMany');
    // The right code gives nothing away either.
    assert.deepEqual(await attempt(code), { status: 'tooMany' });
  }
});

test('wrong codes are limited, for previews, joins and invites together', async () => {
  const { code } = await classOfTina();
  const guesses = [
    () => classes.previewClass('eve', { code: 'WRONG22' }),
    () => join('eve', 'WRONG33'),
    () => join('eve', '../classes'),
    () => centres.acceptInvite('eve', { code: 'WRONG44', name: 'eve' }),
  ];
  // At the same time, because parallel guesses must count too.
  const settled = await Promise.allSettled(Array.from({ length: MAX_WRONG_CODES + 4 }, (_, i) => guesses[i % 4]()));
  // Firestore may give up on a call that waited too long for the others. It
  // then answers nothing, so it needs no counting.
  const ABORTED = 10;
  settled.filter((r) => r.status === 'rejected').forEach((r) => assert.equal(r.reason.code, ABORTED));
  const answered = settled.flatMap((r) => (r.value?.status === 'notFound' ? [r] : [])).length;
  assert.ok(answered <= MAX_WRONG_CODES);
  assert.equal((await row('class_join_attempts/eve')).wrong, answered);
  for (let i = answered; i < MAX_WRONG_CODES; i++) assert.equal((await join('eve', 'WRONG55')).status, 'notFound');
  assert.equal((await join('eve', 'WRONG55')).status, 'tooMany');
  assert.equal((await join('eve', code)).status, 'tooMany');
  assert.equal((await join('sam', code)).status, 'joined');

  await db.doc('class_join_attempts/eve').update({ since: Timestamp.fromMillis(Date.now() - DAY) });
  assert.equal((await join('eve', code)).status, 'joined');
});

test('a student who left can come back, a removed one needs a new code', async () => {
  const { classId, code } = await classOfTina();
  const member = () => row(`class_members/${classId}_sam`);
  await join('sam', code);
  const before = await member();
  await classes.leaveClass('sam', { classId });
  await classes.leaveClass('sam', { classId });
  assert.equal((await member()).status, 'left');
  assert.deepEqual(await classes.previewClass('sam', { code }).then((p) => [p.status, p.wasMember]), ['open', true]);
  await join('sam', code);
  const again = await member();
  assert.deepEqual([again.status, again.endedAt], ['active', null]);
  assert.ok(again.joinedAt.toMillis() > before.joinedAt.toMillis());

  await classes.removeStudent('tina', { classId, uid: 'sam' });
  assert.equal(await status('sam', code), 'removed');
  assert.equal((await join('sam', code)).status, 'removed');
  // Leaving afterwards does not turn a removal into a free return.
  await classes.leaveClass('sam', { classId });
  assert.equal((await member()).status, 'removed');
  const next = await classes.setClassCode('tina', { classId, action: 'regenerate' });
  assert.equal((await join('sam', next.code)).status, 'joined');
});

test('the only admin chooses who follows them', async () => {
  const { centreId, classId } = await classOfTina();
  const { classId: own } = await classes.saveClass('boss', { ...fields, centreId });
  assert.deepEqual(await centres.getLeftCentres('tina'), { centres: [] });
  assert.deepEqual(await centres.getLeftCentres('boss'), {
    centres: [{ centreId, name: 'C', members: [{ uid: 'tina', name: 'tina' }] }],
  });
  await assert.rejects(centres.leaveCentres('boss', { [centreId]: 'bob' }), refusedFor('notInCentre'));
  assert.equal((await row(`centre_members/${centreId}_boss`)).role, 'admin');

  await centres.leaveCentres('boss', { [centreId]: 'tina' });
  assert.equal((await row(`centre_members/${centreId}_tina`)).role, 'admin');
  assert.equal(await row(`centre_members/${centreId}_boss`), undefined);
  assert.deepEqual([(await row(`classes/${own}`)).teacherId, (await row(`classes/${classId}`)).teacherId], ['tina', 'tina']);
});

test('nobody becomes admin without being chosen', async () => {
  const { centreId, classId } = await classOfTina();
  const { classId: own } = await classes.saveClass('boss', { ...fields, centreId });
  // A teacher cannot use their own departure to make someone admin.
  await hire(centreId, 'tom');
  await centres.leaveCentres('tom', { [centreId]: 'tina' });
  await centres.leaveCentres('boss');
  assert.equal((await row(`centre_members/${centreId}_tina`)).role, 'teacher');
  assert.deepEqual([(await row(`classes/${own}`)).teacherId, (await row(`classes/${own}`)).archived], ['', true]);
  // Her own class goes on as before.
  await classes.saveClass('tina', { ...fields, classId });
});

test('classes without a teacher are deleted after 30 days', async () => {
  const { centreId, classId, code } = await classOfTina();
  await join('sam', code);
  const { classId: kept } = await classes.saveClass('tina', { ...fields, centreId });
  // Nobody is left to take the classes over.
  await db.doc(`centre_members/${centreId}_boss`).update({ role: 'teacher' });
  await centres.leaveCentres('tina');
  const orphan = await row(`classes/${classId}`);
  assert.deepEqual([orphan.teacherId, orphan.archived], ['', true]);
  assert.equal(await classes.deleteExpiredClasses(Date.now() + 29 * DAY), 0);

  await db.doc(`centre_members/${centreId}_boss`).update({ role: 'admin' });
  await centres.transferClass('boss', { classId: kept, uid: 'boss' });
  assert.equal((await row(`classes/${kept}`)).deleteAt, null);
  assert.equal(await classes.deleteExpiredClasses(Date.now() + 31 * DAY), 1);
  assert.equal(await row(`classes/${classId}`), undefined);
  assert.equal((await db.collection('class_members').get()).size, 0);
  assert.deepEqual((await db.collection('class_codes').get()).docs.map((doc) => doc.get('classId')), [kept]);
});
