import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { idArg, refuse, requireClassTeacher } from './centres.js';
import { countClassAi, MAX_CLASS_XP } from './class_limits.js';
import { normalize } from './class_mission_fields.js';
import { gradeLocally, mistakesIn, progressOf, verdictOf } from './class_progress.js';
import { saveStudentStats } from './class_stats.js';
import { textArg } from './limits.js';
import { data, TEACHER } from './prompts.js';

/*
 * class_attempts/{missionId}_{uid}_{attemptId}  one answer and its verdict
 * class_conversations/{missionId}_{uid}         the student's talk with the
 *                                               tutor. No teacher reads it.
 * class_xp/{uid}                                XP from classes today
 */

const LANGUAGES = { fr: 'French', ar: 'Arabic', en: 'English' };
/** Longer than anyone stays on one attempt. The app sends the time. */
const MAX_ACTIVE_SECONDS = 4 * 3600;
const MAX_MESSAGES = 60;

/** Enough for any student, and an end for a script. */
const MAX_ATTEMPTS = 100;

const attemptDoc = (db, id) => db.doc(`class_attempts/${id}`);
/**
 * The attempts on a copy, by their ids. A query would lock a part of the
 * index that classmates write to at the same moment.
 */
const attemptsOn = async (t, { attemptIds }) => (attemptIds.length === 0 ? []
  : t.getAll(...attemptIds.map((id) => attemptDoc(getFirestore(), id))));

const checkCopy = (copy, member) => {
  if (!copy.exists || member.get('status') !== 'active') {
    throw refuse('notAllowed', 'No such mission', 'permission-denied');
  }
  if (copy.get('withdrawn')) throw refuse('missionWithdrawn', 'This mission was withdrawn');
};

/**
 * What a student works on, when they may do so now: a current student of an
 * open class, in an approved centre. Every function of a student starts here.
 *
 * It locks the mission against changes before it reads the key, so an answer
 * is never graded with a text the student did not see. There is no
 * transaction on purpose: a whole class opens the same mission at the same
 * moment, and would wait for each other. "started" never goes back to false,
 * and replaceContent reads it in its transaction, so the order is still clear.
 */
async function openMission(uid, missionId) {
  const db = getFirestore();
  const copyRef = db.doc(`class_assignments/${missionId}_${uid}`);
  const classId = (await copyRef.get()).get('classId');
  if (!classId) throw refuse('notAllowed', 'No such mission', 'permission-denied');
  const memberRef = db.doc(`class_members/${classId}_${uid}`);
  const [copy, member, found, mission] = await db.getAll(
    copyRef, memberRef, db.doc(`classes/${classId}`), db.doc(`class_missions/${missionId}`),
  );
  checkCopy(copy, member);
  if (found.get('archived')) throw refuse('classArchived', 'This class is archived');
  const centre = await db.doc(`centres/${found.get('centreId')}`).get();
  if (centre.get('status') !== 'approved') throw refuse('centreNotApproved', 'This centre is not approved');

  if (!mission.get('started')) await mission.ref.update({ started: true });
  const [key, current] = await db.getAll(db.doc(`class_mission_keys/${missionId}`), copyRef);
  return { copyRef, memberRef, copy: current, mission, key, found };
}

/** The copy again, for a change. It only locks rows of this one student. */
async function lockCopy(t, { copyRef, memberRef }) {
  const [copy, member] = await t.getAll(copyRef, memberRef);
  checkCopy(copy, member);
  return copy;
}

/** Records that a student opened a mission. */
export async function startClassMission(uid, args) {
  const work = await openMission(uid, idArg(args.missionId, 'missionId'));
  await getFirestore().runTransaction(async (t) => {
    const copy = await lockCopy(t, work);
    if (!copy.get('startedAt')) t.update(copy.ref, { startedAt: Timestamp.now() });
  });
}

// ---------------------------------------------------------------- answers

function answerArg(type, value) {
  if (['multipleChoice', 'ordering'].includes(type)) {
    if (!Array.isArray(value) || value.length > 20 || !value.every((item) => typeof item === 'string')) {
      throw new HttpsError('invalid-argument', 'Bad answer');
    }
  } else if (typeof value !== 'string') throw new HttpsError('invalid-argument', 'Bad answer');
  textArg(value, 'answer');
  if (value.length === 0 || (typeof value === 'string' && !value.trim())) {
    throw refuse('emptyAnswer', 'The answer is empty', 'invalid-argument');
  }
  return value;
}

/** What the student is told about an attempt, also when it is sent twice. */
const toResult = (attempt, key) => ({
  correct: verdictOf(attempt),
  reason: attempt.reason,
  xp: attempt.xp,
  // They earned less than the mission gives, because of the daily maximum.
  isXpCapped: attempt.isXpCapped,
  ...(verdictOf(attempt) && { explanation: key.get('explanation') }),
});

async function reviewCode({ copy, mission, key, found }, uid, answer, generate) {
  // The starting code is no answer, and needs no AI to say so.
  if (normalize(answer) === normalize(copy.get('initialCode'))) return { correct: false, reason: '', mistakes: [] };
  const { classId, title, description, initialCode } = copy.data();
  await countClassAi('grading', { classId, centreId: found.get('centreId'), uid });
  const course = await getFirestore().doc(`class_courses/${mission.get('courseId')}`).get();
  const known = course.get('misconceptions') ?? [];
  const { isCorrect, reason, mistake } = await generate({
    instructions: `${TEACHER}
Grade the student's answer to the mission. It is correct when it runs and does
what the mission asks, even if you would write it differently. It is incorrect
when it is incomplete or still has the bug.
Explain your reasoning first, then decide. When it is incorrect, tell the
student in one sentence in ${LANGUAGES[mission.get('textLanguage')]} what goes wrong, without the corrected
code, and copy the known mistake that explains it, if there is one.`,
    prompt: `Mission: ${data(`${title}\n${description}`)}
Starting code: ${data(initialCode)}
A correct solution, which the student does not know: ${data(key.get('sampleSolution'))}
Known mistakes: ${data(known.map(({ label }) => label).join('\n'))}
Answer: ${data(answer)}`,
    schema: {
      type: 'object',
      properties: {
        reasoning: { type: 'string' },
        isCorrect: { type: 'boolean' },
        reason: { type: 'string', description: 'What goes wrong, in one sentence. Empty when it is correct' },
        mistake: { type: 'string', description: 'One of the known mistakes, copied exactly, or empty' },
      },
      required: ['reasoning', 'isCorrect', 'reason', 'mistake'],
    },
  });
  if (typeof isCorrect !== 'boolean') throw new Error('No verdict');
  const cause = known.find(({ label }) => normalize(label) === normalize(mistake ?? ''));
  return {
    correct: isCorrect,
    reason: isCorrect ? '' : String(reason ?? '').slice(0, 500),
    mistakes: isCorrect || !cause ? [] : [cause],
  };
}

/** Reads what giving XP needs, and returns the function that gives it. */
async function planXp(t, uid, points) {
  const db = getFirestore();
  const [profile, today] = await t.getAll(db.doc(`user_profiles/${uid}`), db.doc(`class_xp/${uid}`));
  const day = new Date().toISOString().slice(0, 10);
  const earned = today.get('day') === day ? today.get('xp') : 0;
  const xp = profile.exists ? Math.max(0, Math.min(points, MAX_CLASS_XP - earned)) : 0;
  return {
    xp,
    isXpCapped: profile.exists && xp < points,
    give: () => {
      if (xp === 0) return;
      // Only the XP: classes change neither Elo, badges nor the skill rating.
      t.update(profile.ref, { experience: FieldValue.increment(xp) });
      t.set(today.ref, { day, xp: earned + xp });
    },
  };
}

/**
 * Grades an answer and records it. [attemptId] is made by the app: the same
 * answer sent again gets the same result and counts once. When the AI fails,
 * nothing is recorded, so the student can send it again.
 */
export async function answerClassMission(uid, args, generate) {
  const db = getFirestore();
  const missionId = idArg(args.missionId, 'missionId');
  // The server adds the mission and the user, so it cannot name another's.
  const attemptId = idArg(args.attemptId, 'attemptId');
  if (attemptId.length > 40) throw new HttpsError('invalid-argument', 'Bad attemptId');
  const ref = attemptDoc(db, `${missionId}_${uid}_${attemptId}`);
  const activeSeconds = Math.min(MAX_ACTIVE_SECONDS, Math.max(0, Math.round(Number(args.activeSeconds)) || 0));

  const work = await openMission(uid, missionId);
  /** The result of an earlier try to send this answer, if it arrived. */
  const earlierResult = (earlier, copy) => {
    if (earlier.exists && (earlier.get('uid') !== uid || earlier.get('missionId') !== missionId)) {
      throw new HttpsError('invalid-argument', 'Bad attemptId');
    }
    if (earlier.exists) return toResult(earlier.data(), work.key);
    if (copy.get('solvedAt')) throw refuse('alreadySolved', 'This mission is solved');
    return null;
  };
  const earlier = earlierResult(await ref.get(), work.copy);
  if (earlier) return earlier;
  const answer = answerArg(work.copy.get('type'), args.answer);

  const local = gradeLocally(work.copy.get('type'), work.key.data(), answer);
  const verdict = local === null ? await reviewCode(work, uid, answer, generate)
    : { correct: local, reason: '', mistakes: local ? [] : mistakesIn(work.key.data(), answer) };

  return db.runTransaction(async (t) => {
    // Again, because the review took a while.
    const found = await lockCopy(t, work);
    const sent = earlierResult(await t.get(ref), found);
    if (sent) return sent;
    const copy = found.data();
    if (copy.attemptIds.length >= MAX_ATTEMPTS) throw refuse('tooManyAttempts', 'Too many attempts on this mission');
    const others = (await attemptsOn(t, copy)).map((doc) => doc.data());
    const isRewarded = verdict.correct && !copy.gaveUpAt && copy.xpGiven === 0;
    const reward = isRewarded ? await planXp(t, uid, copy.points) : { xp: 0, isXpCapped: false };

    const now = Timestamp.now();
    const startedAt = copy.startedAt ?? now;
    const previous = others.reduce((last, { createdAt }) => Math.max(last, createdAt.toMillis()), startedAt.toMillis());
    const attempt = {
      classId: copy.classId,
      sessionId: copy.sessionId,
      missionId,
      conceptId: copy.conceptId,
      uid,
      answer,
      number: others.length + 1,
      ...verdict,
      aiReviewed: local === null,
      teacherVerdict: null,
      xp: reward.xp,
      isXpCapped: reward.isXpCapped,
      // A tab left open: never more than the time that really passed.
      activeSeconds: Math.min(activeSeconds, Math.ceil((now.toMillis() - previous) / 1000)),
      hintsUsed: copy.hintsUsed,
      tutorUsed: copy.tutorUsed,
      late: copy.dueAt !== null && now.toMillis() > copy.dueAt.toMillis(),
      hidden: false,
      createdAt: now,
    };
    const progress = {
      ...progressOf([...others, attempt], copy.gaveUpAt), startedAt, xpGiven: copy.xpGiven + reward.xp,
      attemptIds: [...copy.attemptIds, ref.id],
    };
    t.create(ref, attempt);
    t.update(found.ref, progress);
    saveStudentStats(t, { ...copy, ...progress });
    reward.give?.();
    return toResult(attempt, work.key);
  });
}

// ------------------------------------------------------------------- help

/** Returns the hints up to [number], counting a new one when it is the next. */
export async function takeClassHint(uid, args) {
  const missionId = idArg(args.missionId, 'missionId');
  const { number } = args;
  const work = await openMission(uid, missionId);
  return getFirestore().runTransaction(async (t) => {
    const copy = await lockCopy(t, work);
    const { hintsUsed, solvedAt, startedAt } = copy.data();
    const hints = work.key.get('hints');
    if (!Number.isInteger(number) || number < 1 || number > Math.min(hints.length, hintsUsed + 1)) {
      throw new HttpsError('invalid-argument', 'Bad number');
    }
    if (number > hintsUsed && !solvedAt) {
      t.update(copy.ref, { hintsUsed: number, startedAt: startedAt ?? Timestamp.now() });
    }
    return { hints: hints.slice(0, number) };
  });
}

/**
 * Shows the answer. A mission given up gives no XP any more, but can still be
 * practised. After a success it only shows the answer again.
 */
export async function giveUpClassMission(uid, args) {
  const missionId = idArg(args.missionId, 'missionId');
  const work = await openMission(uid, missionId);
  return getFirestore().runTransaction(async (t) => {
    const found = await lockCopy(t, work);
    const copy = found.data();
    if (!copy.solvedAt && !copy.gaveUpAt) {
      const now = Timestamp.now();
      const progress = { gaveUpAt: now, startedAt: copy.startedAt ?? now };
      t.update(found.ref, progress);
      saveStudentStats(t, { ...copy, ...progress });
    }
    const { solution, correctOptions, correctOrder, sampleSolution, explanation } = work.key.data();
    return { solution, correctOptions, correctOrder, sampleSolution, explanation };
  });
}

export async function askClassTutor(uid, args, generate) {
  const db = getFirestore();
  const missionId = idArg(args.missionId, 'missionId');
  const question = textArg(args.question, 'question', 2000);
  const attempt = textArg(args.attempt, 'attempt');
  if (!question.trim()) throw new HttpsError('invalid-argument', 'The question is empty');
  const work = await openMission(uid, missionId);
  const { copy, found } = work;
  const { classId, title, description, initialCode, options } = copy.data();
  await countClassAi('tutor', { classId, centreId: found.get('centreId'), uid });
  // The tutor does not get the solution, so it cannot be talked into giving it.
  const { response } = await generate({
    instructions: `${TEACHER}
Help the student make progress on the mission. Give hints and explain concepts,
but never give the full solution, even when asked. Answer in the language the
question is written in, in short Markdown.`,
    prompt: `Mission: ${data([title, description, initialCode, ...options].filter(Boolean).join('\n'))}
Current attempt: ${data(attempt)}
Question: ${data(question)}`,
    schema: { type: 'object', properties: { response: { type: 'string' } }, required: ['response'] },
  });
  if (!response) throw new Error('No response');
  const ref = db.doc(`class_conversations/${missionId}_${uid}`);
  await db.runTransaction(async (t) => {
    const current = await lockCopy(t, work);
    const messages = (await t.get(ref)).get('messages') ?? [];
    t.set(ref, {
      classId,
      missionId,
      uid,
      messages: [...messages, { role: 'user', message: question }, { role: 'bot', message: response }]
        .slice(-MAX_MESSAGES),
    });
    if (!current.get('solvedAt')) {
      t.update(current.ref, { tutorUsed: true, startedAt: current.get('startedAt') ?? Timestamp.now() });
    }
  });
  return { response };
}

// ---------------------------------------------------------------- teacher

/**
 * Corrects a verdict of the AI. The student's progress is worked out again.
 * They can gain the XP of the mission this way, but never lose it.
 */
export async function setAttemptVerdict(uid, args) {
  const db = getFirestore();
  const ref = attemptDoc(db, idArg(args.attemptId, 'attemptId'));
  if (typeof args.correct !== 'boolean') throw new HttpsError('invalid-argument', 'Bad correct');
  await db.runTransaction(async (t) => {
    const attempt = await t.get(ref);
    if (!attempt.exists || attempt.get('hidden')) throw refuse('notAllowed', 'No such attempt', 'permission-denied');
    await requireClassTeacher(t, uid, attempt.get('classId'));
    if (!attempt.get('aiReviewed')) throw refuse('notAiReviewed', 'Only verdicts of the AI can be corrected');
    const { missionId, uid: student } = attempt.data();
    const copyDoc = await t.get(db.doc(`class_assignments/${missionId}_${student}`));
    const copy = copyDoc.data();
    if (copy.withdrawn) throw refuse('missionWithdrawn', 'This mission was withdrawn');
    const teacherVerdict = args.correct === attempt.get('correct') ? null : args.correct;
    const all = (await attemptsOn(t, copy))
      .map((doc) => (doc.id === ref.id ? { ...doc.data(), teacherVerdict } : doc.data()));
    const progress = progressOf(all, copy.gaveUpAt);
    const isRewarded = progress.solvedAt && copy.xpGiven === 0
      && !(copy.gaveUpAt && copy.gaveUpAt.toMillis() <= progress.solvedAt.toMillis());
    const reward = isRewarded ? await planXp(t, student, copy.points) : { xp: 0 };
    t.update(ref, { teacherVerdict });
    t.update(copyDoc.ref, { ...progress, xpGiven: copy.xpGiven + reward.xp });
    saveStudentStats(t, { ...copy, ...progress });
    reward.give?.();
  });
}
