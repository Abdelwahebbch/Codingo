// Adds a training centre with a teacher and a class of 20 students to the
// emulators. `npm run seed` in Codingo-Web starts it.
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { createCentre } from '../src/centres.js';
import {
  answerClassMission, giveUpClassMission, startClassMission, takeClassHint,
} from '../src/class_answers.js';
import {
  copyClassMission, createClassMissions, publishClassMissions, saveSession,
} from '../src/class_missions.js';
import { updateSessionStats } from '../src/class_stats.js';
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

// Three sessions with their missions, and answers with realistic mistakes.
// The numbers below are always the same, so the report can be checked.
let state = 7;
const random = () => { state = (state * 16807) % 2147483647; return state / 2147483647; };

const choice = (concept, title, description, correct, ...wrong) => ({
  concept, type: 'singleChoice', title, description, options: [correct, ...wrong.map(([option]) => option)], correctOptions: [correct],
  wrongOptions: wrong.map(([option, misconception]) => ({ option, misconception })),
});
const output = (concept, title, initialCode, expectedOutput, wrong) => ({
  concept, type: 'test', title, description: 'Qu’affiche ce programme ?', initialCode, expectedOutput, wrong,
});
const debug = (concept, title, description, initialCode, sampleSolution, wrong, reason, mistake) => ({
  concept, type: 'debug', title, description, initialCode, sampleSolution, wrong, reason, mistake,
});
const END = 'compte la borne de fin';
const START = 'commence à compter à 1';
const RETURN = 'confond print et return';

const SESSIONS = [
  { title: 'Séance 1 : les boucles', daysAgo: 15, page: 'La boucle for répète son bloc. range(3) donne les nombres 0, 1 et 2, jamais 3.', missions: [
    choice('range', 'Les nombres de range', 'Quels nombres donne range(3) ?', 'de 0 à 2', ['de 0 à 3', END], ['de 1 à 3', START]),
    output('range', 'Dernier tour', 'for n in range(1, 4):\n    dernier = n\nprint(dernier)', '3', '4'),
    choice('Boucle for', 'Combien de tours', 'Combien de fois la boucle « for n in range(5) » tourne-t-elle ?', '5 fois', ['6 fois', END], ['4 fois', START]),
    debug('Boucle for', 'De 1 à 5', 'Ce programme doit afficher les nombres de 1 à 5. Corrigez-le.', 'for n in range(1, 5):\n    print(n)',
      'for n in range(1, 6):\n    print(n)', 'for n in range(0, 5):\n    print(n)', 'La boucle s’arrête à 4.', END),
  ] },
  { title: 'Séance 2 : les listes', daysAgo: 8, page: 'Une liste garde ses éléments dans l’ordre. Le premier élément a l’indice 0.', missions: [
    choice('Indices', 'Premier élément', 'Quel indice a le premier élément d’une liste ?', '0', ['1', START], ['-1', 'confond le début et la fin']),
    output('Indices', 'Lire une liste', 'mots = ["a", "b", "c"]\nprint(mots[1])', 'b', 'a'),
    choice('Longueur', 'Dernier indice', 'Quel est le dernier indice d’une liste de 4 éléments ?', '3', ['4', END], ['5', END]),
    debug('Longueur', 'Afficher la liste', 'Ce programme doit afficher tous les éléments. Corrigez-le.', 'mots = ["a", "b"]\nfor i in range(3):\n    print(mots[i])',
      'mots = ["a", "b"]\nfor i in range(len(mots)):\n    print(mots[i])', 'mots = ["a", "b"]\nfor i in range(4):\n    print(mots[i])',
      'La boucle lit un indice qui n’existe pas.', END),
  ] },
  { title: 'Séance 3 : les fonctions', daysAgo: 3, page: 'Une fonction donne son résultat avec return. print affiche seulement une valeur.', missions: [
    choice('return', 'Donner un résultat', 'Quel mot donne le résultat d’une fonction ?', 'return', ['print', RETURN], ['def', 'confond définir et appeler']),
    output('return', 'Sans return', 'def double(n):\n    n * 2\nprint(double(4))', 'None', '8'),
    debug('return', 'Le double', 'double(4) doit donner 8. Corrigez la fonction.', 'def double(n):\n    print(n * 2)',
      'def double(n):\n    return n * 2', 'def double(n):\n    print(2 * n)', 'La fonction affiche le résultat, mais ne le donne pas.', RETURN),
    choice('Paramètres', 'Appeler une fonction', 'Comment appelle-t-on la fonction saluer avec le nom « Ali » ?', 'saluer("Ali")',
      ['saluer = "Ali"', 'confond appel et affectation'], ['def saluer(nom)', 'confond définir et appeler']),
  ] },
];

const DAY = 24 * 3600 * 1000;
const daysAgo = (days) => Timestamp.fromMillis(Date.now() - days * DAY);
const students = (await db.collection('class_members').get()).docs;
await Promise.all(students.map((doc) => doc.ref.update({ joinedAt: daysAgo(20) })));

// How well each student does, from 0 to 1. The last two do not start at all.
const levels = new Map(students.sort((a, b) => a.get('name').localeCompare(b.get('name')))
  .map((doc, i) => [doc.get('uid'), i >= students.length - 2 ? null : 0.2 + 0.75 * random()]));

for (const [number, session] of SESSIONS.entries()) {
  const courseId = `seeded-${number + 1}`;
  const names = [...new Set(session.missions.map(({ concept }) => concept))];
  await db.doc(`class_course_texts/${courseId}`).set({ classId, pages: [session.page] });
  await db.doc(`class_courses/${courseId}`).set({
    classId, title: session.title.split(' : ')[1], type: 'pdf', filePath: null, fileHash: '', uploadedBy: teacher,
    status: 'ready', error: null, isCut: false, pageCount: 1, misconceptions: [],
    concepts: names.map((name, i) => ({ id: `c${i + 1}`, name, description: session.page, pages: [1] })),
    createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp(),
  });
  const { sessionId } = await saveSession(teacher, {
    classId, title: session.title, date: daysAgo(session.daysAgo).toDate().toISOString().slice(0, 10),
  });
  for (const [i, name] of names.entries()) {
    const own = session.missions.filter(({ concept }) => concept === name).map((mission) => ({
      difficulty: 2, initialCode: '', expectedOutput: '', options: [], correctOptions: [], orderedItems: [], sampleSolution: '',
      wrongOptions: [], hints: ['Relisez l’exemple du cours.', 'Essayez avec un petit nombre, à la main.'],
      explanation: session.page, passage: session.page.split('. ')[1], ...mission,
    }));
    await createClassMissions(teacher, {
      classId, sessionId, courseId, conceptIds: [`c${i + 1}`], count: own.length, difficulty: 2,
      types: [...new Set(own.map(({ type }) => type))], language: 'fr',
    }, async () => ({ missions: own }));
  }
  const rows = (await db.collection('class_missions').where('sessionId', '==', sessionId).get()).docs;
  await publishClassMissions(teacher, { classId, missionIds: rows.map(({ id }) => id) });
  const publishedAt = daysAgo(session.daysAgo);
  const copies = (await db.collection('class_assignments').where('sessionId', '==', sessionId).get()).docs;
  await Promise.all([...rows, ...copies].map((doc) => doc.ref.update({ publishedAt })));

  // Decided before anything runs, so that the order of the calls is no matter.
  const plans = [...levels].filter(([, level]) => level !== null).map(([uid, level]) => ({
    uid,
    work: rows.map((doc) => {
      const mission = session.missions.find(({ title }) => title === doc.get('title'));
      const tries = [];
      while (tries.length < 4 && !tries.includes(true)) tries.push(random() < level);
      return { missionId: doc.id, mission, tries, hint: random() > level, isSkipped: random() < 0.08, givesUp: random() < 0.4 };
    }),
  }));
  await Promise.all(plans.map(async ({ uid, work }) => {
    for (const { missionId, mission, tries, hint, isSkipped, givesUp } of work) {
      if (isSkipped) continue;
      await startClassMission(uid, { missionId });
      for (const [i, isRight] of tries.entries()) {
        if (i === 1 && hint) await takeClassHint(uid, { missionId, number: 1 });
        const right = mission.expectedOutput ?? mission.sampleSolution ?? mission.correctOptions?.[0];
        const wrong = mission.wrong ?? mission.wrongOptions[i % 3 === 2 ? 1 : 0].option;
        await answerClassMission(uid, { missionId, attemptId: `seed${i}`, answer: isRight ? right : wrong, activeSeconds: 40 },
          async () => ({ reasoning: '', isCorrect: isRight, reason: mission.reason, mistake: mission.mistake }));
      }
      if (!tries.includes(true) && givesUp) await giveUpClassMission(uid, { missionId });
    }
  }));
  await updateSessionStats(sessionId);
  if (number === SESSIONS.length - 1) {
    // One mission to check, for the page where teachers approve them.
    await copyClassMission(teacher, { missionId: rows[0].id });
  }
}

console.log(`Class "Python du samedi" with ${STUDENTS.length} students and ${SESSIONS.length} sessions, code ${code}.
Teacher: teacher@example.com, a student: amine@example.com, password ${PASSWORD}`);
