import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger, setGlobalOptions } from 'firebase-functions/v2';
import { onDocumentDeleted, onDocumentWritten } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { deleteUserAccount } from './src/account.js';
import * as centres from './src/centres.js';
import * as classAnswers from './src/class_answers.js';
import * as classMissions from './src/class_missions.js';
import { registerDevice as saveDevice, remindDueMissions } from './src/class_notifications.js';
import { updateSessionStats } from './src/class_stats.js';
import * as classes from './src/classes.js';
import * as courses from './src/courses.js';
import { geminiApiKey, generateJson } from './src/gemini.js';
import { addMissions, learningPathSchema, toLearningPathRows } from './src/learning_path.js';
import { countAiCall, runOnce, textArg } from './src/limits.js';
import { missionRules, missionSchema, toMissionFields } from './src/missions.js';
import * as party from './src/party.js';
import { data, TEACHER } from './src/prompts.js';

initializeApp();
// The region must match CloudFunctions.region in the app.
setGlobalOptions({ region: 'europe-west3', maxInstances: 10 });

const db = getFirestore();

/** A callable function for signed-in users that uses the AI. */
function aiCall(options, handler) {
  return onCall({ secrets: [geminiApiKey], ...options }, async (request) => {
    const userId = request.auth?.uid;
    if (!userId) throw new HttpsError('unauthenticated', 'Sign in first');
    await countAiCall(userId);
    try {
      return await handler(userId, request.data ?? {});
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      logger.error('AI call failed', error);
      throw new HttpsError('internal', 'The AI could not answer. Try again.');
    }
  });
}

// --------------------------------------------------------------- tutoring

export const askTutor = aiCall({}, async (_, args) => {
  const question = textArg(args.question, 'question', 2000);
  const { response } = await generateJson({
    instructions: `${TEACHER}
Help the student make progress on the mission. Give hints and explain concepts,
but never give the full solution, even when asked. Answer in the language the
question is written in, in short Markdown.`,
    prompt: `Student: ${data(textArg(args.student, 'student', 1000))}
Mission: ${data(textArg(args.mission, 'mission'))}
Current attempt: ${data(textArg(args.attempt, 'attempt'))}
Question: ${data(question)}`,
    schema: {
      type: 'object',
      properties: { response: { type: 'string' } },
      required: ['response'],
    },
  });
  return { response };
});

export const checkAnswer = aiCall({}, async (_, args) => {
  const answer = textArg(args.answer, 'answer');
  if (!answer.trim()) return { isCorrect: false };
  const { isCorrect } = await generateJson({
    instructions: `${TEACHER}
Grade the student's answer to the mission. It is correct when it runs and does
what the mission asks, even if you would write it differently. It is incorrect
when it is the unchanged starting code, incomplete or still has the bug.
Explain your reasoning first, then decide.`,
    prompt: `Student: ${data(textArg(args.student, 'student', 1000))}
Mission: ${data(textArg(args.mission, 'mission'))}
Answer: ${data(answer)}`,
    schema: {
      type: 'object',
      properties: {
        reasoning: { type: 'string' },
        isCorrect: { type: 'boolean' },
      },
      required: ['reasoning', 'isCorrect'],
    },
  });
  return { isCorrect: isCorrect === true };
});

// --------------------------------------------------------- daily missions

const DAILY_MISSIONS = 5;

/** Creates today's missions for the user unless they have some already. */
async function generateDailyMissions(userId) {
  const today = new Date();
  today.setUTCHours(0, 0, 0, 0);
  const [profile, goals, recent] = await Promise.all([
    db.doc(`user_profiles/${userId}`).get(),
    db.doc(`user_goals/${userId}`).get(),
    db.collection('missions').where('user_id', '==', userId)
      .orderBy('createdAt', 'desc').limit(20).get(),
  ]);
  const language = profile.get('progLanguage');
  // Not onboarded yet.
  if (!goals.exists || !language || language === 'not selected') return 0;
  if (recent.docs[0]?.get('createdAt').toMillis() >= today.getTime()) return 0;

  const { missions } = await generateJson({
    instructions: `${TEACHER}
Create daily coding missions for one learner, matching their goals and level.
Use several mission types, go from easier to harder, and do not repeat the
recent missions.
${missionRules}`,
    prompt: `Create ${DAILY_MISSIONS} missions in ${language}.
Skill rating from 1 (beginner) to 10 (expert): ${goals.get('rate') ?? 1}
Learner's goals: ${data(goals.get('prompt'))}
Recent missions: ${data(recent.docs.map((doc) => doc.get('title')).join('\n'))}`,
    schema: {
      type: 'object',
      properties: {
        missions: {
          type: 'array',
          minItems: DAILY_MISSIONS,
          maxItems: DAILY_MISSIONS,
          items: missionSchema,
        },
      },
      required: ['missions'],
    },
  });

  const rows = missions.map(toMissionFields).filter(Boolean);
  if (rows.length === 0) throw new Error('No usable mission was generated');
  const batch = db.batch();
  for (const row of rows) {
    batch.create(db.collection('missions').doc(), {
      ...row, user_id: userId, createdAt: FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  return rows.length;
}

export const createDailyMissions = aiCall({ timeoutSeconds: 120 }, async (userId) => {
  const created = await runOnce(`daily_${userId}`, 3, () => generateDailyMissions(userId));
  return { created: created ?? 0 };
});

/** Days without opening the app after which missions are made on demand. */
const ACTIVE_DAYS = 7;

/** Prepares the new day's missions for recently active learners. */
export const scheduledDailyMissions = onSchedule(
  { schedule: '0 0 * * *', timeZone: 'UTC', timeoutSeconds: 1800, secrets: [geminiApiKey] },
  async () => {
    const activeSince = Date.now() - ACTIVE_DAYS * 24 * 3600 * 1000;
    const users = [];
    let pageToken;
    do {
      const page = await getAuth().listUsers(1000, pageToken);
      for (const { uid, metadata } of page.users) {
        const lastSeen = metadata.lastRefreshTime ?? metadata.lastSignInTime;
        if (lastSeen && Date.parse(lastSeen) >= activeSince) users.push(uid);
      }
      pageToken = page.pageToken;
    } while (pageToken);

    let failures = 0;
    const worker = async () => {
      for (let uid = users.pop(); uid; uid = users.pop()) {
        try {
          await runOnce(`daily_${uid}`, 3, () => generateDailyMissions(uid));
        } catch (error) {
          failures++;
          logger.error(`Daily missions failed for ${uid}`, error);
        }
      }
    };
    const total = users.length;
    await Promise.all(Array.from({ length: 5 }, worker));
    logger.info(`Daily missions: ${total} active users, ${failures} failures`);
  },
);

// ---------------------------------------------------------- learning path

const learningPathOptions = { timeoutSeconds: 300, memory: '512MiB' };

/** Generates practice missions for one concept of a learning path. */
async function generateConceptMissions(language, concept) {
  const { missions } = await generateJson({
    instructions: `${TEACHER}
Create practice missions for one concept of a learning path, from easier to
harder, using different mission types.
${missionRules}`,
    prompt: `Create 3 missions in ${data(language)}
Concept: ${data(`${concept.name}. ${concept.description}`)}
Difficulty from 1 to 5: ${concept.difficulty}`,
    schema: {
      type: 'object',
      properties: {
        missions: { type: 'array', minItems: 3, maxItems: 3, items: missionSchema },
      },
      required: ['missions'],
    },
  });
  return missions;
}

export const createLearningPath = aiCall(learningPathOptions, async (userId, args) => {
  const language = textArg(args.language, 'language', 50);
  const goals = textArg(args.goals, 'goals', 4000);

  const created = await runOnce(`path_${userId}`, 6, async () => {
    const pathDoc = db.doc(`learning_paths/${userId}`);
    if ((await pathDoc.get()).exists) return false;

    const outline = await generateJson({
      instructions: `${TEACHER}
Design a learning path for one learner from their answers to a questionnaire.
It must lead from their current level to their goal, and fit the time they have.`,
      prompt: `Programming language: ${data(language)}
Learner's answers: ${data(goals)}`,
      schema: learningPathSchema,
    });
    const path = await addMissions(
      outline,
      (concept) => generateConceptMissions(language, concept),
      (error) => logger.warn('No missions for a concept', error),
    );
    const rows = toLearningPathRows(userId, language, path);
    if (!rows) throw new Error('No usable learning path was generated');

    // One batch, so the app never sees half a path.
    const batch = db.batch();
    const createdAt = FieldValue.serverTimestamp();
    batch.set(pathDoc, { ...rows.path, createdAt });
    for (const table of ['milestones', 'concepts', 'missions']) {
      for (const { id, data: fields } of rows[table]) {
        batch.set(db.doc(`learning_path_${table}/${id}`), { ...fields, createdAt });
      }
    }
    await batch.commit();
    return true;
  });
  return { created: created ?? false };
});

/** Adds missions to one concept of the caller's learning path. */
export const createConceptMissions = aiCall(learningPathOptions, async (userId, args) => {
  const conceptId = textArg(args.conceptId, 'conceptId', 200);
  if (!/^[\w-]+$/.test(conceptId)) throw new HttpsError('invalid-argument', 'Bad conceptId');
  const conceptDoc = db.doc(`learning_path_concepts/${conceptId}`);
  const [concept, path] = await Promise.all([
    conceptDoc.get(), db.doc(`learning_paths/${userId}`).get(),
  ]);
  if (concept.get('learningPathId') !== userId) {
    throw new HttpsError('not-found', 'No such concept');
  }

  const missions = await generateConceptMissions(path.get('language'), concept.data());
  const rows = missions.map(toMissionFields).filter(Boolean);
  if (rows.length === 0) throw new Error('No usable mission was generated');

  const batch = db.batch();
  const ids = rows.map((row) => {
    const doc = db.collection('learning_path_missions').doc();
    batch.create(doc, {
      ...row, learningPathId: userId, conceptId, createdAt: FieldValue.serverTimestamp(),
    });
    return doc.id;
  });
  batch.update(conceptDoc, { relatedMissions: FieldValue.arrayUnion(...ids) });
  await batch.commit();
  return { created: ids.length };
});

// ---------------------------------------------------------------- account

/** How long ago the caller may have confirmed who they are. */
const RECENT_SIGN_IN_SECONDS = 5 * 60;

/** Permanently deletes the caller's account and data. */
export const deleteAccount = onCall({ timeoutSeconds: 300 }, async ({ auth, data: args }) => {
  if (!auth) throw new HttpsError('unauthenticated', 'Sign in first');
  if (Date.now() / 1000 - auth.token.auth_time > RECENT_SIGN_IN_SECONDS) {
    throw new HttpsError('failed-precondition', 'Sign in again to delete your account');
  }
  try {
    await deleteUserAccount(auth.uid, args?.successors ?? {});
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    logger.error(`Deleting account ${auth.uid} failed`, error);
    throw new HttpsError('internal', 'The account could not be deleted. Try again.');
  }
  return { deleted: true };
});

// ------------------------------------------------------------------ party

/** A callable function for signed-in users, without AI. */
const userCall = (handler) => onCall(async ({ auth, data: args }) => {
  if (!auth) throw new HttpsError('unauthenticated', 'Sign in first');
  return await handler(auth.uid, args ?? {}) ?? {};
});

export const createParty = userCall(party.createParty);
export const joinParty = userCall(party.joinParty);
export const leaveParty = userCall(party.leaveParty);
export const kickPartyPlayer = userCall(party.kickPlayer);
export const answerPartyQuestion = userCall(party.answerQuestion);
export const finishPartyGame = userCall(party.finishGame);

/** Writes the questions for the caller's party, then starts the game. */
export const startPartyGame = aiCall({ timeoutSeconds: 120 }, async (userId, args) => {
  const partyId = textArg(args.partyId, 'partyId', 100);
  if (!/^\w+$/.test(partyId)) throw new HttpsError('invalid-argument', 'Bad partyId');
  const started = await runOnce(
    `party_${partyId}`,
    3,
    () => party.startGame(userId, partyId, generateQuestions),
  );
  if (!started) throw new HttpsError('aborted', 'The quiz is already being prepared');
  return started;
});

async function generateQuestions({ totalRounds, difficulty }) {
  const { questions } = await generateJson({
    instructions: `${TEACHER}
Write a multiplayer quiz about programming and software engineering. Cover
varied topics, not tied to one programming language. Players have seconds to
answer: keep questions and options short. Exactly one option is correct.`,
    prompt: `Write ${totalRounds} questions. Difficulty: ${data(difficulty)}`,
    schema: {
      type: 'object',
      properties: {
        questions: {
          type: 'array',
          minItems: totalRounds,
          maxItems: totalRounds,
          items: {
            type: 'object',
            properties: {
              question: { type: 'string' },
              options: { type: 'array', items: { type: 'string' }, minItems: 4, maxItems: 4 },
              correctIndex: {
                type: 'integer', minimum: 0, maximum: 3, description: 'Index of the correct option',
              },
              category: { type: 'string', description: 'One or two words' },
            },
            required: ['question', 'options', 'correctIndex', 'category'],
          },
        },
      },
      required: ['questions'],
    },
  });
  const usable = questions.filter((q) => q.question && q.options?.length === 4
    && Number.isInteger(q.correctIndex) && q.correctIndex >= 0 && q.correctIndex < 4);
  if (usable.length === 0) throw new Error('No usable question was generated');
  return usable.map((q) => ({ ...q, category: q.category ?? '' }));
}

export const cleanUpParty = onDocumentDeleted(
  'party/{partyId}',
  ({ params }) => party.cleanUpParty(params.partyId),
);

export const closeIdleParties = onSchedule('every 60 minutes', async () => {
  logger.info(`Closed ${await party.closeIdleParties()} idle parties`);
});

// ------------------------------------------------------- training centres

export const createCentre = userCall(centres.createCentre);
export const inviteTeacher = userCall(centres.inviteTeacher);
export const acceptInvite = userCall(centres.acceptInvite);
export const removeTeacher = userCall(centres.removeTeacher);
export const transferClass = userCall(centres.transferClass);
export const getLeftCentres = userCall(centres.getLeftCentres);

export const saveClass = userCall(classes.saveClass);
export const archiveClass = userCall(classes.archiveClass);
export const setClassCode = userCall(classes.setClassCode);
export const previewClass = userCall(classes.previewClass);
export const joinClass = userCall(classes.joinClass);
export const leaveClass = userCall(classes.leaveClass);
export const removeStudent = userCall(classes.removeStudent);

export const cleanUpClasses = onSchedule('every 24 hours', async () => {
  const [deleted, invites, files] = await Promise.all([
    classes.deleteExpiredClasses(), centres.deleteExpiredInvites(), courses.deleteStrayFiles(),
  ]);
  logger.info(`Deleted ${deleted} classes without a teacher, ${invites} old invites, ${files} stray files`);
});

/**
 * A callable function of a class that uses the AI. It counts for the class
 * and the centre (countClassAi), not for the personal limit of aiCall.
 */
const classAiCall = (handler) => onCall(
  { secrets: [geminiApiKey], timeoutSeconds: 300, memory: '512MiB' },
  async ({ auth, data: args }) => {
    if (!auth) throw new HttpsError('unauthenticated', 'Sign in first');
    try {
      return await handler(auth.uid, args ?? {}, generateJson) ?? {};
    } catch (error) {
      if (error instanceof HttpsError) throw error;
      logger.error('AI call of a class failed', error);
      throw new HttpsError('internal', 'The AI could not answer. Try again.', { reason: 'aiFailed' });
    }
  },
);

export const addCourse = userCall(courses.addCourse);
export const retryCourse = userCall(courses.retryCourse);
export const saveConcepts = userCall(courses.saveConcepts);
export const deleteCourse = userCall(courses.deleteCourse);

export const processCourse = onDocumentWritten({
  document: 'class_courses/{courseId}', secrets: [geminiApiKey], timeoutSeconds: 540, memory: '1GiB',
}, async ({ params, data: change }) => {
  if (change.after.get('status') === 'queued') await courses.processCourse(params.courseId, generateJson);
});

export const saveSession = userCall(classMissions.saveSession);
export const createClassMissions = classAiCall(classMissions.createClassMissions);
export const regenerateClassMission = classAiCall(classMissions.regenerateClassMission);
export const getClassMissionKeys = userCall(classMissions.getClassMissionKeys);
export const saveClassMission = userCall(classMissions.saveClassMission);
export const deleteClassMission = userCall(classMissions.deleteClassMission);
export const publishClassMissions = userCall(classMissions.publishClassMissions);
export const withdrawClassMission = userCall(classMissions.withdrawClassMission);
export const copyClassMission = userCall(classMissions.copyClassMission);

// For students, in the app.
export const startClassMission = userCall(classAnswers.startClassMission);
export const answerClassMission = classAiCall(classAnswers.answerClassMission);
export const takeClassHint = userCall(classAnswers.takeClassHint);
export const giveUpClassMission = userCall(classAnswers.giveUpClassMission);
export const askClassTutor = classAiCall(classAnswers.askClassTutor);

export const setAttemptVerdict = userCall(classAnswers.setAttemptVerdict);

/** Keeps the totals of a session up to date. A retry gives the same result. */
export const updateClassStats = onDocumentWritten(
  { document: 'class_stats/{id}', retry: true },
  async ({ data: change }) => {
    const row = (change.after.exists ? change.after : change.before).data();
    // The totals themselves have no student.
    if (row.uid) await updateSessionStats(row.sessionId);
  },
);

export const publishScheduledMissions = onSchedule('every 5 minutes', async () => {
  const published = await classMissions.publishDueMissions();
  if (published > 0) logger.info(`Published ${published} scheduled missions`);
});

/** Turns the notifications of the caller's phone on or off. */
export const registerDevice = userCall(saveDevice);

export const remindStudents = onSchedule('every 60 minutes', async () => {
  const reminded = await remindDueMissions();
  if (reminded > 0) logger.info(`Reminded students of ${reminded} missions`);
});
