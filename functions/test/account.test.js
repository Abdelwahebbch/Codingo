// Run with: firebase emulators:exec --only auth,firestore,storage --project demo-account "npm --prefix functions run test:account"
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { deleteUserAccount } from '../src/account.js';

initializeApp({ projectId: 'demo-account', storageBucket: 'demo-account.appspot.com' });

const player = (userId) => JSON.stringify({ userId, username: userId, imageId: 'x', score: 3 });

/** One user's rows in every collection that holds user data. */
const rowsOf = (uid) => ({
  [`user_profiles/${uid}`]: { username: uid },
  [`user_goals/${uid}`]: { prompt: '{}' },
  [`user_devices/token-${uid}`]: { userId: uid },
  [`ai_usage/${uid}`]: { calls: 1 },
  [`missions/m-${uid}`]: { user_id: uid },
  [`learning_paths/${uid}`]: { language: 'Dart' },
  [`learning_path_milestones/a-${uid}`]: { learningPathId: uid },
  [`learning_path_concepts/b-${uid}`]: { learningPathId: uid },
  [`learning_path_missions/c-${uid}`]: { learningPathId: uid },
  [`feedbacks/f-${uid}`]: { userid: uid },
  [`party/p-${uid}`]: { hostId: uid },
  [`party_member/${uid}`]: { userId: uid, partyId: 'p' },
  [`class_members/k_${uid}`]: { classId: 'k', uid, status: 'left', name: uid },
  [`class_join_attempts/${uid}`]: { wrong: 1 },
  [`class_assignments/m_${uid}`]: { classId: 'k', uid },
  [`class_ai_usage/student_k_${uid}`]: { classId: 'k', uid },
  [`class_attempts/m_${uid}_1`]: { classId: 'k', uid },
  [`class_conversations/m_${uid}`]: { classId: 'k', uid },
  [`class_stats/s_${uid}`]: { classId: 'k', sessionId: 's', uid },
  [`class_xp/${uid}`]: { xp: 1 },
  [`class_course_texts/d_${uid}`]: { classId: 'k' },
  [`centre_members/c_${uid}`]: { centreId: 'c', uid, name: uid, role: 'admin', joinedAt: Timestamp.now() },
});

test('deletes everything of one user and nothing of the others', async () => {
  const db = getFirestore();
  const bucket = getStorage().bucket();
  for (const uid of ['ada', 'bob']) {
    await getAuth().createUser({ uid });
    await bucket.file(`avatars/${uid}`).save('image');
    for (const [path, row] of Object.entries(rowsOf(uid))) await db.doc(path).set(row);
  }
  const game = db.doc('party_history/g1');
  await game.set({
    hoster_id: 'ada', partyName: "Ada's quiz", membersId: ['ada', 'bob'],
    partyMembers: [player('ada'), player('bob')],
  });
  // The first class goes to Bob, the second has nobody left.
  const classes = ['shared', 'alone'].map((id) => db.doc(`classes/${id}`));
  await classes[0].set({ centreId: 'c', teacherId: 'ada', teacherName: 'ada', archived: false, deleteAt: null });
  await classes[1].set({ centreId: 'x', teacherId: 'ada', teacherName: 'ada', archived: false, deleteAt: null });
  // Courses keep their concepts, but neither the file nor its text.
  const course = db.doc('class_courses/d_ada');
  await course.set({ classId: 'k', uploadedBy: 'ada', filePath: 'courses/c/ada/d_ada', concepts: ['x'] });
  await bucket.file('courses/c/ada/d_ada').save('file');
  const targeted = db.doc('class_missions/t');
  await targeted.set({ classId: 'k', targets: ['ada', 'bob'] });
  // A generation is still running, and writes a mission before it ends.
  const lock = db.doc('generation_locks/daily_ada');
  await lock.set({});
  setTimeout(async () => {
    await db.doc('missions/late').set({ user_id: 'ada' });
    await lock.delete();
  }, 1500);

  await deleteUserAccount('ada');

  const left = [];
  for (const collection of await db.listCollections()) {
    for (const doc of (await collection.get()).docs) left.push(doc.ref.path);
  }
  assert.deepEqual(left.sort(), [...Object.keys(rowsOf('bob')), 'party_history/g1',
    'classes/shared', 'classes/alone', 'class_courses/d_ada', 'class_missions/t'].sort());
  assert.deepEqual((await course.get()).data(), { classId: 'k', uploadedBy: '', filePath: null, concepts: ['x'] });
  assert.deepEqual((await bucket.file('courses/c/ada/d_ada').exists()), [false]);
  assert.deepEqual((await targeted.get()).get('targets'), ['bob']);
  const [shared, alone] = (await db.getAll(...classes)).map((doc) => doc.data());
  assert.deepEqual([shared.teacherId, shared.archived, shared.deleteAt], ['bob', false, null]);
  assert.deepEqual([alone.teacherId, alone.teacherName, alone.archived], ['', '', true]);
  assert.ok(alone.deleteAt.toMillis() > Date.now() + 29 * 24 * 3600 * 1000);
  const { hoster_id, partyName, membersId, partyMembers } = (await game.get()).data();
  assert.deepEqual({ hoster_id, partyName, membersId }, { hoster_id: '', partyName: '', membersId: ['bob'] });
  assert.equal(JSON.parse(partyMembers[0]).username, 'Deleted user');
  assert.equal(JSON.parse(partyMembers[0]).score, 3);
  assert.ok(!partyMembers[0].includes('ada'));
  assert.equal(partyMembers[1], player('bob'));
  assert.deepEqual((await bucket.file('avatars/ada').exists()), [false]);
  assert.deepEqual((await bucket.file('avatars/bob').exists()), [true]);
  await assert.rejects(getAuth().getUser('ada'), { code: 'auth/user-not-found' });
  await getAuth().getUser('bob');

  // Starting again after a partial failure works.
  await deleteUserAccount('ada');
});
