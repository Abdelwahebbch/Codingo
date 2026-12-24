// Adds a training centre with a teacher and a class of 20 students to the
// emulators. `npm run seed` in Codingo-Web starts it.
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { createCentre } from '../src/centres.js';
import { joinClass, saveClass, setClassCode } from '../src/classes.js';

const PROJECT = 'demo-codingo';
const PASSWORD = 'codingo123';

const isLocal = (host) => /^(127\.0\.0\.1|localhost):\d+$/.test(host ?? '');
if (!isLocal(process.env.FIRESTORE_EMULATOR_HOST) || !isLocal(process.env.FIREBASE_AUTH_EMULATOR_HOST)) {
  console.error('This only runs on the emulators. Set FIRESTORE_EMULATOR_HOST and FIREBASE_AUTH_EMULATOR_HOST.');
  process.exit(1);
}

initializeApp({ projectId: PROJECT });
const db = getFirestore();

const STUDENTS = ['Amine', 'Sarra', 'Youssef', 'Mariem', 'Khalil', 'Ines', 'Omar', 'Nour', 'Skander', 'Rania',
  'Hamza', 'Salma', 'Bilel', 'Emna', 'Aziz', 'Farah', 'Malek', 'Yasmine', 'Rayen', 'Dorra'];

const account = async (name) => (await getAuth().createUser({
  email: `${name.toLowerCase()}@example.com`, password: PASSWORD, displayName: name,
})).uid;

const teacher = await account('Teacher');
const { centreId } = await createCentre(teacher, {
  name: 'Centre Ibn Khaldoun', city: 'Tunis', userName: 'Leila Trabelsi',
});
await db.doc(`centres/${centreId}`).update({ status: 'approved' });
const { classId } = await saveClass(teacher, {
  centreId, name: 'Python du samedi', language: 'Python', level: 'beginner',
});
const { code } = await setClassCode(teacher, { classId, action: 'get' });

await Promise.all(STUDENTS.map(async (name, i) => {
  const uid = await account(name);
  const createdAt = FieldValue.serverTimestamp();
  await db.doc(`user_profiles/${uid}`).set({
    username: name, progLanguage: 'Python', experience: 500 + i * 90, elo: i * 20, earnedBadges: [], totalPoints: 10,
    bio: '', imageId: '', difficulty: 'Intermediate', nbMission: i, badgesProgress: '{}',
    nbMissionCompletedWithoutHints: 0, totalFailures: 0, totalAIQuestions: 0, createdAt,
  });
  await db.doc(`user_goals/${uid}`).set({ username: name, prompt: '{}', rate: 1, createdAt });
  const { status } = await joinClass(uid, { code, name });
  if (status !== 'joined') throw new Error(`${name} could not join: ${status}`);
}));

console.log(`Class "Python du samedi" with ${STUDENTS.length} students, code ${code}.
Teacher: teacher@example.com, a student: amine@example.com, password ${PASSWORD}`);
