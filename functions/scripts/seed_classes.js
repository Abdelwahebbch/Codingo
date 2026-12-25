// Adds a training centre with a teacher and a class of 20 students to the
// emulators. `npm run seed` in Codingo-Web starts it.
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { createCentre } from '../src/centres.js';
import { createClassMissions, publishClassMissions, saveSession } from '../src/class_missions.js';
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

// A course that was read already, with one mission to check and two published.
const courseId = 'seeded-course';
const PAGES = [
  'La boucle for répète son bloc pour chaque élément. range(3) donne les nombres 0, 1 et 2, jamais 3.',
  'Une liste garde ses éléments dans l’ordre. Le premier élément a l’indice 0.',
];
await db.doc(`class_course_texts/${courseId}`).set({ classId, pages: PAGES });
await db.doc(`class_courses/${courseId}`).set({
  classId, title: 'Boucles et listes', type: 'pdf', filePath: null, fileHash: '', uploadedBy: teacher,
  status: 'ready', error: null, isCut: false, pageCount: PAGES.length,
  concepts: [
    { id: 'c1', name: 'Boucle for et range', description: 'Répéter un bloc, et les nombres que donne range.', pages: [1] },
    { id: 'c2', name: 'Listes et indices', description: 'Lire un élément d’une liste par son indice.', pages: [2] },
  ],
  misconceptions: [{ id: 'm1', label: 'compte la borne de fin' }, { id: 'm2', label: 'commence à compter à 1' }],
  createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp(),
});
const { sessionId } = await saveSession(teacher, {
  classId, title: 'Séance 1 : les boucles', date: new Date().toISOString().slice(0, 10),
});
const base = {
  difficulty: 2, initialCode: '', expectedOutput: '', options: [], correctOptions: [], orderedItems: [],
  sampleSolution: '', wrongOptions: [], passage: 'range(3) donne les nombres 0, 1 et 2, jamais 3.',
  hints: ['Par quel nombre range commence-t-il ?', 'La borne de fin est-elle comprise ?'],
  explanation: 'range commence à 0 et s’arrête juste avant sa borne de fin.',
};
const missions = [
  { ...base, type: 'singleChoice', title: 'Les nombres de range', description: 'Quels nombres donne range(3) ?',
    options: ['de 0 à 2', 'de 1 à 3', 'de 0 à 3'], correctOptions: ['de 0 à 2'],
    wrongOptions: [
      { option: 'de 1 à 3', misconception: 'commence à compter à 1' },
      { option: 'de 0 à 3', misconception: 'compte la borne de fin' },
    ] },
  { ...base, type: 'test', title: 'Une petite boucle', description: 'Qu’affiche ce programme ?',
    initialCode: 'total = 0\nfor n in range(4):\n    total = total + n\nprint(total)', expectedOutput: '6' },
  { ...base, type: 'debug', title: 'De 1 à 5', description: 'Ce programme doit afficher les nombres de 1 à 5. Corrigez-le.',
    initialCode: 'for n in range(1, 5):\n    print(n)', sampleSolution: 'for n in range(1, 6):\n    print(n)' },
];
await createClassMissions(teacher, {
  classId, sessionId, courseId, conceptIds: ['c1'], count: missions.length, difficulty: 2,
  types: missions.map(({ type }) => type), language: 'fr',
}, async () => ({ missions }));
const ready = (await db.collection('class_missions').get()).docs.filter((doc) => doc.get('type') !== 'debug');
await publishClassMissions(teacher, { classId, missionIds: ready.map(({ id }) => id) });

console.log(`Class "Python du samedi" with ${STUDENTS.length} students, code ${code}.
Teacher: teacher@example.com, a student: amine@example.com, password ${PASSWORD}`);
