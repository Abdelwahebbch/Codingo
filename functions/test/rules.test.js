// Run with: firebase emulators:exec --only firestore,storage "npm --prefix functions run test:rules"
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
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
    'generation_locks/x', 'party/p2', 'party_member/new', 'party_games/p1', 'party_answers/bob']) {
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

test('avatars: own path, images only', async () => {
  const storage = (user) => env.authenticatedContext(user).storage();
  const image = new Uint8Array([1, 2, 3]);
  const upload = (user, path, contentType) => uploadBytes(ref(storage(user), path), image, { contentType });
  await assertSucceeds(upload('ada', 'avatars/ada', 'image/png'));
  await assertSucceeds(getBytes(ref(storage('bob'), 'avatars/ada')));
  await assertFails(upload('bob', 'avatars/ada', 'image/png'));
  await assertFails(upload('ada', 'avatars/ada', 'text/html'));
});
