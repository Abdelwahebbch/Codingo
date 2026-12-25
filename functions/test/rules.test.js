// Run with: firebase emulators:exec --only firestore,storage --project demo-rules "npm --prefix functions run test:rules"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getCountFromServer, getDoc, getDocs, query, setDoc, updateDoc, where,
} from 'firebase/firestore';
import { getBytes, ref, uploadBytes } from 'firebase/storage';

const rules = (name) => readFileSync(new URL(`../../${name}`, import.meta.url), 'utf8');
let env;
let ada;
let bob;
let guest;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-rules',
    firestore: { rules: rules('firestore.rules') },
    storage: { rules: rules('storage.rules') },
  });
  ada = env.authenticatedContext('ada').firestore();
  bob = env.authenticatedContext('bob').firestore();
  guest = env.unauthenticatedContext().firestore();
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const rows = {
      'user_profiles/ada': { experience: 10 },
      'user_goals/ada': { prompt: '{}' },
      'missions/m1': { user_id: 'ada', title: 'T' },
      'learning_paths/ada': { currentLevel: 'Beginner' },
      'learning_path_concepts/c1': { learningPathId: 'ada' },
      'party/p1': { hostId: 'ada', isPublic: true, isStarted: true },
      'party/private': { hostId: 'ada', isPublic: false, partyCode: 'abc234' },
      'party_member/eve': { userId: 'eve', partyId: 'private' },
      'party_member/ada': { userId: 'ada', partyId: 'p1' },
      'party_member/bob': { userId: 'bob', partyId: 'p1' },
      'party_member/orphan': { userId: 'orphan', partyId: 'closed' },
      'quizzes/q1': { partyId: 'p1' },
    };
    for (const [path, data] of Object.entries(rows)) await setDoc(doc(db, path), data);
  });
});

test('guests can read nothing', async () => {
  for (const path of ['user_profiles/ada', 'missions/m1', 'party/p1', 'mission_templates/x']) {
    await assertFails(getDoc(doc(guest, path)));
  }
});

test('profiles: everyone can rank, only the owner can write', async () => {
  const above = query(collection(bob, 'user_profiles'), where('experience', '>', 5));
  await assertSucceeds(getCountFromServer(above));
  await assertSucceeds(updateDoc(doc(ada, 'user_profiles/ada'), { bio: 'hi' }));
  await assertFails(updateDoc(doc(bob, 'user_profiles/ada'), { bio: 'hi' }));
  await assertFails(deleteDoc(doc(ada, 'user_profiles/ada')));
});

test('private rows are only for their owner', async () => {
  for (const path of ['user_goals/ada', 'missions/m1', 'learning_paths/ada', 'learning_path_concepts/c1']) {
    await assertSucceeds(getDoc(doc(ada, path)));
    await assertFails(getDoc(doc(bob, path)));
    await assertFails(updateDoc(doc(bob, path), { x: 1 }));
    await assertSucceeds(updateDoc(doc(ada, path), { x: 1 }));
  }
  // Rows that do not exist yet read as missing, not as forbidden.
  await assertSucceeds(getDoc(doc(bob, 'learning_paths/bob')));
  await assertSucceeds(getDoc(doc(bob, 'user_goals/bob')));
});

test('missions are listed and created per user', async () => {
  const of = (db, user) => getDocs(query(collection(db, 'missions'), where('user_id', '==', user)));
  await assertSucceeds(of(ada, 'ada'));
  await assertFails(of(bob, 'ada'));
  await assertFails(setDoc(doc(bob, 'missions/m2'), { user_id: 'ada' }));
  await assertFails(updateDoc(doc(ada, 'missions/m1'), { user_id: 'bob' }));
});

test('server-written rows cannot be created by clients', async () => {
  for (const path of ['learning_paths/bob', 'quizzes/q2', 'mission_templates/t', 'ai_usage/bob',
    'generation_locks/x', 'centres/c9', 'centre_members/ok_bob', 'classes/k9', 'class_members/k1_bob',
    'class_codes/ABCDEFG', 'centre_invites/ABCDEFG', 'class_join_attempts/bob',
    'class_sessions/x', 'class_courses/x', 'class_course_texts/x', 'class_missions/x', 'class_mission_keys/x',
    'class_assignments/x_bob', 'class_ai_usage/x', 'class_attempts/x_bob_1', 'class_conversations/x_bob',
    'class_stats/x', 'class_xp/bob', 'party/p2', 'party_member/new', 'party_games/p1', 'party_answers/bob']) {
    await assertFails(setDoc(doc(bob, path), { partyId: 'p1' }));
  }
});

test('party: the host restarts it, players get ready, functions do the rest', async () => {
  await assertFails(updateDoc(doc(bob, 'party/p1'), { isStarted: false }));
  await assertSucceeds(updateDoc(doc(ada, 'party/p1'), { isStarted: false }));
  await assertFails(updateDoc(doc(ada, 'party/p1'), { isStarted: true }));
  await assertFails(updateDoc(doc(ada, 'party/p1'), { isStarted: false, maxMembers: 99 }));
  await assertFails(setDoc(doc(bob, 'party/p2'), { hostId: 'bob' }));
  await assertFails(deleteDoc(doc(ada, 'party/p1')));

  await assertSucceeds(updateDoc(doc(bob, 'party_member/bob'), { isReady: true }));
  await assertFails(updateDoc(doc(bob, 'party_member/bob'), { isReady: 'yes' }));
  await assertFails(updateDoc(doc(bob, 'party_member/bob'), { isReady: false, score: 100 }));
  await assertFails(updateDoc(doc(ada, 'party_member/bob'), { isReady: true }));
  await assertFails(deleteDoc(doc(bob, 'party_member/bob')));
});

test('private parties are only for their players', async () => {
  const eve = env.authenticatedContext('eve').firestore();
  const parties = (db, field, value) => getDocs(query(collection(db, 'party'), where(field, '==', value)));
  await assertSucceeds(getDoc(doc(ada, 'party/private'))); // host
  await assertSucceeds(getDoc(doc(eve, 'party/private'))); // player
  await assertFails(getDoc(doc(bob, 'party/private')));
  await assertSucceeds(getDoc(doc(bob, 'party/p1')));
  await assertSucceeds(getDoc(doc(bob, 'party/closed')));

  await assertSucceeds(parties(bob, 'isPublic', true));
  await assertSucceeds(parties(ada, 'hostId', 'ada'));
  await assertFails(parties(bob, 'isPublic', false));
  await assertFails(parties(bob, 'hostId', 'ada'));
  await assertFails(parties(bob, 'partyCode', 'abc234'));
});

test('correct answers are hidden from players', async () => {
  for (const path of ['party_games/p1', 'party_answers/bob', 'party_answers/ada']) {
    await assertFails(getDoc(doc(bob, path)));
  }
});

describe('training centres', () => {
  const db = (user) => env.authenticatedContext(user).firestore();
  const list = (user, table, ...filters) => getDocs(query(
    collection(db(user), table), ...filters.map(([field, value]) => where(field, '==', value)),
  ));
  const read = (user, path) => getDoc(doc(db(user), path));
  const change = (path, data) => env.withSecurityRulesDisabled(
    (context) => (data ? updateDoc(doc(context.firestore(), path), data) : deleteDoc(doc(context.firestore(), path))),
  );

  beforeEach(() => env.withSecurityRulesDisabled(async (context) => {
    const member = (centreId, uid, role) => ({ centreId, uid, role, name: uid });
    const student = (classId, uid, status) => ({ classId, uid, status, name: uid });
    const rows = {
      'centres/ok': { status: 'approved' },
      'centres/other': { status: 'approved' },
      'centres/new': { status: 'pending' },
      'centre_members/ok_boss': member('ok', 'boss', 'admin'),
      'centre_members/ok_tina': member('ok', 'tina', 'teacher'),
      'centre_members/ok_tom': member('ok', 'tom', 'teacher'),
      'centre_members/other_rival': member('other', 'rival', 'admin'),
      'centre_members/new_pia': member('new', 'pia', 'admin'),
      'classes/k1': { centreId: 'ok', teacherId: 'tina', archived: false },
      'classes/k2': { centreId: 'new', teacherId: 'pia', archived: false },
      'class_members/k1_sam': student('k1', 'sam', 'active'),
      'class_members/k1_sue': student('k1', 'sue', 'active'),
      'class_members/k1_gone': student('k1', 'gone', 'removed'),
      'class_members/k2_sam': student('k2', 'sam', 'active'),
      'class_codes/ABCDEFG': { classId: 'k1', active: true },
      'centre_invites/HJKMNPQ': { centreId: 'ok' },
      'class_join_attempts/sam': { wrong: 1 },
      'class_sessions/s1': { classId: 'k1' },
      'class_courses/d1': { classId: 'k1' },
      'class_course_texts/d1': { classId: 'k1' },
      'class_missions/draft': { classId: 'k1', sessionId: 's1', status: 'draft' },
      'class_missions/open': { classId: 'k1', sessionId: 's1', status: 'published' },
      'class_mission_keys/open': { classId: 'k1', solution: 'x' },
      'class_assignments/open_sam': { classId: 'k1', uid: 'sam', hidden: false },
      'class_assignments/open_sue': { classId: 'k1', uid: 'sue', hidden: false },
      'class_assignments/open_gone': { classId: 'k1', uid: 'gone', hidden: true },
      'class_attempts/open_sam_1': { classId: 'k1', sessionId: 's1', uid: 'sam', hidden: false },
      'class_attempts/open_sue_1': { classId: 'k1', sessionId: 's1', uid: 'sue', hidden: false },
      'class_attempts/open_gone_1': { classId: 'k1', sessionId: 's1', uid: 'gone', hidden: true },
      'class_conversations/open_sam': { classId: 'k1', uid: 'sam' },
      'class_stats/s1': { classId: 'k1', sessionId: 's1', uid: null, hidden: false },
      'class_stats/s1_sam': { classId: 'k1', sessionId: 's1', uid: 'sam', hidden: false },
      'class_stats/s1_gone': { classId: 'k1', sessionId: 's1', uid: 'gone', hidden: true },
      'class_xp/sam': { xp: 1 },
    };
    for (const [path, data] of Object.entries(rows)) await setDoc(doc(context.firestore(), path), data);
  }));

  const canManage = async (user, assertion) => {
    await assertion(read(user, 'classes/k1'));
    await assertion(read(user, 'class_members/k1_sam'));
    await assertion(list(user, 'class_members', ['classId', 'k1'], ['status', 'active']));
  };

  test('a class is for its teacher and the admins of its centre', async () => {
    await canManage('tina', assertSucceeds);
    await canManage('boss', assertSucceeds);
    await canManage('tom', assertFails); // another teacher
    await canManage('rival', assertFails); // another centre
    await canManage('bob', assertFails);
    await assertSucceeds(list('tina', 'classes', ['centreId', 'ok'], ['teacherId', 'tina']));
    await assertSucceeds(list('boss', 'classes', ['centreId', 'ok']));
    await assertFails(list('tina', 'classes', ['centreId', 'ok']));
    await assertFails(list('tom', 'classes', ['centreId', 'ok'], ['teacherId', 'tina']));
    await assertFails(list('rival', 'classes', ['centreId', 'ok']));
  });

  test('a teacher who left the centre loses access at once', async () => {
    await change('centre_members/ok_tina');
    await canManage('tina', assertFails);
    await assertFails(list('tina', 'classes', ['centreId', 'ok'], ['teacherId', 'tina']));
    await assertFails(read('tina', 'centres/ok'));
  });

  test('a centre that is not approved gives no access to classes', async () => {
    await assertSucceeds(read('pia', 'centres/new'));
    await assertFails(read('pia', 'classes/k2'));
    await assertFails(list('pia', 'classes', ['centreId', 'new']));
    await assertFails(list('pia', 'class_members', ['classId', 'k2'], ['status', 'active']));
    await change('centres/ok', { status: 'suspended' });
    await canManage('tina', assertFails);
    await canManage('boss', assertFails);
  });

  test('students read their class and their own membership only', async () => {
    await assertSucceeds(read('sam', 'classes/k1'));
    await assertSucceeds(read('sam', 'class_members/k1_sam'));
    await assertSucceeds(list('sam', 'class_members', ['uid', 'sam']));
    await assertFails(read('sam', 'class_members/k1_sue'));
    await assertFails(list('sam', 'class_members', ['classId', 'k1'], ['status', 'active']));
    await assertFails(list('sam', 'classes', ['centreId', 'ok']));
    await assertFails(read('sam', 'centres/ok'));
    await assertFails(read('sam', 'centre_members/ok_tina'));
  });

  test('a removed student and the teacher no longer see each other', async () => {
    await assertFails(read('gone', 'classes/k1'));
    await assertSucceeds(read('gone', 'class_members/k1_gone'));
    await assertFails(read('tina', 'class_members/k1_gone'));
    await assertFails(list('tina', 'class_members', ['classId', 'k1']));
  });

  test('only members see who is in a centre', async () => {
    await assertSucceeds(list('tina', 'centre_members', ['centreId', 'ok']));
    await assertSucceeds(list('bob', 'centre_members', ['uid', 'bob']));
    await assertFails(list('rival', 'centre_members', ['centreId', 'ok']));
    await assertFails(read('bob', 'centre_members/ok_tina'));
  });

  test('students get their own missions, never a draft, a key or the work of others', async () => {
    await assertSucceeds(list('sam', 'class_assignments', ['classId', 'k1'], ['uid', 'sam']));
    await assertSucceeds(read('sam', 'class_sessions/s1'));
    for (const path of ['class_missions/draft', 'class_missions/open', 'class_mission_keys/open', 'class_courses/d1',
      'class_course_texts/d1', 'class_assignments/open_sue']) await assertFails(read('sam', path));
    await assertFails(list('sam', 'class_assignments', ['classId', 'k1']));
    await assertFails(list('sam', 'class_missions', ['classId', 'k1'], ['status', 'published']));
    await assertFails(updateDoc(doc(db('sam'), 'class_assignments/open_sam'), { solvedAt: 1 }));
    // After a removal, not even the own copy.
    await assertFails(read('gone', 'class_assignments/open_gone'));
    await assertFails(read('gone', 'class_sessions/s1'));
  });

  test('teachers read the missions and work of their class, except keys and former students', async () => {
    const reads = (user, assertion) => Promise.all([
      assertion(list(user, 'class_missions', ['classId', 'k1'], ['sessionId', 's1'])),
      assertion(list(user, 'class_courses', ['classId', 'k1'])),
      assertion(list(user, 'class_sessions', ['classId', 'k1'])),
      assertion(list(user, 'class_assignments', ['classId', 'k1'], ['hidden', false])),
    ]);
    await reads('tina', assertSucceeds);
    await reads('boss', assertSucceeds);
    for (const user of ['tom', 'rival', 'bob']) await reads(user, assertFails);
    for (const path of ['class_mission_keys/open', 'class_course_texts/d1', 'class_assignments/open_gone']) {
      await assertFails(read('tina', path));
    }
    await assertFails(updateDoc(doc(db('tina'), 'class_missions/draft'), { status: 'published' }));
    await change('centre_members/ok_tina');
    await reads('tina', assertFails);
  });

  test('attempts and statistics: the student\'s own attempts, and those of the class for its teacher', async () => {
    await assertSucceeds(list('sam', 'class_attempts', ['classId', 'k1'], ['uid', 'sam']));
    await assertSucceeds(read('sam', 'class_conversations/open_sam'));
    for (const path of ['class_attempts/open_sue_1', 'class_stats/s1', 'class_stats/s1_sam', 'class_xp/sam']) {
      await assertFails(read('sam', path));
    }
    await assertFails(read('gone', 'class_attempts/open_gone_1'));
    const session = [['classId', 'k1'], ['sessionId', 's1']];
    for (const user of ['tina', 'boss']) {
      await assertSucceeds(list(user, 'class_attempts', ...session, ['hidden', false]));
      await assertSucceeds(list(user, 'class_stats', ...session, ['hidden', false]));
      for (const path of ['class_conversations/open_sam', 'class_attempts/open_gone_1', 'class_stats/s1_gone']) {
        await assertFails(read(user, path));
      }
      await assertFails(list(user, 'class_attempts', ...session));
      await assertFails(list(user, 'class_stats', ...session));
    }
    for (const user of ['tom', 'rival', 'bob', 'sue']) {
      await assertFails(list(user, 'class_attempts', ...session, ['hidden', false]));
      await assertFails(list(user, 'class_stats', ...session, ['hidden', false]));
    }
    await assertFails(setDoc(doc(db('sam'), 'class_attempts/open_sam_2'), { classId: 'k1', uid: 'sam', correct: true }));
    await assertFails(updateDoc(doc(db('sam'), 'class_attempts/open_sam_1'), { correct: true }));
    await assertFails(updateDoc(doc(db('tina'), 'class_attempts/open_sam_1'), { teacherVerdict: true }));
    await assertFails(updateDoc(doc(db('tina'), 'class_stats/s1'), { missions: {} }));
  });

  test('only teachers of an approved centre upload courses, in their own folder', async () => {
    const PDF = 'application/pdf';
    const upload = (user, path, contentType = PDF, size = 3) => uploadBytes(
      ref(env.authenticatedContext(user).storage(), path), new Uint8Array(size), { contentType },
    );
    await assertSucceeds(upload('tina', 'courses/ok/tina/d1'));
    await assertSucceeds(upload('tina', 'courses/ok/tina/d2', 'application/vnd.openxmlformats-officedocument.presentationml.presentation'));
    await assertFails(upload('tina', 'courses/ok/tina/d1')); // Nothing is replaced.
    await assertFails(upload('tina', 'courses/ok/tom/d3'));
    await assertFails(upload('tina', 'courses/other/tina/d3'));
    await assertFails(upload('sam', 'courses/ok/sam/d3')); // A student.
    await assertFails(upload('pia', 'courses/new/pia/d3')); // Not approved yet.
    await assertFails(upload('tina', 'courses/ok/tina/d3', 'application/msword'));
    await assertFails(upload('tina', 'courses/ok/tina/d3', PDF, 15 * 1024 * 1024));
    await assertFails(getBytes(ref(env.authenticatedContext('tina').storage(), 'courses/ok/tina/d1')));
    await change('centre_members/ok_tina');
    await assertFails(upload('tina', 'courses/ok/tina/d4'));
  });

  test('nobody gives themselves a role, a class or a membership', async () => {
    await assertFails(setDoc(doc(db('tina'), 'centre_members/ok_bob'), { centreId: 'ok', uid: 'bob', role: 'admin' }));
    await assertFails(setDoc(doc(db('bob'), 'centre_members/ok_bob'), { centreId: 'ok', uid: 'bob', role: 'admin' }));
    await assertFails(updateDoc(doc(db('tina'), 'centre_members/ok_tina'), { role: 'admin' }));
    await assertFails(updateDoc(doc(db('pia'), 'centres/new'), { status: 'approved' }));
    await assertFails(updateDoc(doc(db('tina'), 'classes/k1'), { name: 'x' }));
    await assertFails(updateDoc(doc(db('tom'), 'classes/k1'), { teacherId: 'tom' }));
    await assertFails(updateDoc(doc(db('gone'), 'class_members/k1_gone'), { status: 'active' }));
    await assertFails(deleteDoc(doc(db('sam'), 'class_members/k1_sam')));
  });

  test('codes, invites and counters are hidden from everyone', async () => {
    for (const user of ['sam', 'tina', 'boss']) {
      for (const path of ['class_codes/ABCDEFG', 'centre_invites/HJKMNPQ', 'class_join_attempts/sam']) {
        await assertFails(read(user, path));
      }
    }
  });
});

test('avatars: own path, images only', async () => {
  const storage = (user) => env.authenticatedContext(user).storage();
  const image = new Uint8Array([1, 2, 3]);
  const upload = (user, path, contentType) => uploadBytes(ref(storage(user), path), image, { contentType });
  await assertSucceeds(upload('ada', 'avatars/ada', 'image/png'));
  await assertSucceeds(getBytes(ref(storage('bob'), 'avatars/ada')));
  await assertFails(upload('bob', 'avatars/ada', 'image/png'));
  await assertFails(upload('ada', 'avatars/ada', 'text/html'));
});
