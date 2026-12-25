import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';

/*
 * Every limit of the training centres, in one place. A line such as
 * CLASS_MAX_ACTIVE=20 in functions/.env replaces a value at the next deployment.
 */
const limit = (name, value) => {
  const given = Number(process.env[name]);
  return Number.isInteger(given) && given > 0 ? given : value;
};

/** Classes a teacher can have at the same time, without the archived ones. */
export const MAX_ACTIVE_CLASSES = limit('CLASS_MAX_ACTIVE', 10);

/** Wrong class and invite codes a user can try per hour. */
export const MAX_WRONG_CODES = limit('CLASS_MAX_WRONG_CODES', 10);

export const INVITE_DAYS = limit('CENTRE_INVITE_DAYS', 7);

/** Days before a class without any teacher left is deleted. */
export const ORPHAN_CLASS_DAYS = limit('CLASS_ORPHAN_DAYS', 30);

/** XP a student can get from all their classes in one day. */
export const MAX_CLASS_XP = limit('MAX_CLASS_XP', 300);

/** Size of an uploaded course. storage.rules has the same limit. */
export const MAX_FILE_MB = 15;

/** Daily AI calls per student in one class. Tutor and grading are apart. */
const STUDENT_AI = {
  grading: limit('CLASS_AI_STUDENT_GRADING', 40),
  tutor: limit('CLASS_AI_STUDENT_TUTOR', 20),
};

/** Daily AI calls per class. "missions" is one call per concept. */
const CLASS_AI = {
  grading: limit('CLASS_AI_GRADING', 600),
  tutor: limit('CLASS_AI_TUTOR', 300),
  course: limit('CLASS_AI_COURSES', 10),
  missions: limit('CLASS_AI_MISSIONS', 100),
};

/**
 * Daily AI calls per centre. At least half are kept for grading, so nothing
 * else can stop students from getting their answers checked.
 */
const CENTRE_AI = limit('CENTRE_AI', 3000);

const sum = (row) => ['grading', 'tutor', 'course', 'missions']
  .reduce((total, kind) => total + (row[kind] ?? 0), 0);

/**
 * Counts one AI call for a class, its centre and, when [uid] is given, the
 * student. Refuses it when one of the three has reached its limit. These
 * calls never count for the student's personal limit.
 */
export async function countClassAi(kind, { classId, centreId, uid }) {
  const db = getFirestore();
  const day = new Date().toISOString().slice(0, 10);
  const scopes = [
    { id: `centre_${centreId}`, owner: { centreId } },
    { id: `class_${classId}`, owner: { classId }, max: CLASS_AI[kind] },
    ...(uid ? [{ id: `student_${classId}_${uid}`, owner: { classId, uid }, max: STUDENT_AI[kind] }] : []),
  ].map((scope) => ({ ...scope, ref: db.doc(`class_ai_usage/${scope.id}`) }));
  await db.runTransaction(async (t) => {
    const rows = (await t.getAll(...scopes.map(({ ref }) => ref)))
      .map((doc) => (doc.get('day') === day ? doc.data() : { day }));
    const total = sum(rows[0]);
    const isFull = scopes.some(({ max }, i) => max !== undefined && (rows[i][kind] ?? 0) >= max)
      || total >= CENTRE_AI
      || (kind !== 'grading' && total - (rows[0].grading ?? 0) >= CENTRE_AI / 2);
    if (isFull) {
      throw new HttpsError('resource-exhausted', 'Daily AI limit of the class reached', { reason: 'aiLimit' });
    }
    scopes.forEach(({ ref, owner }, i) => t.set(ref, { ...rows[i], ...owner, [kind]: (rows[i][kind] ?? 0) + 1 }));
  });
}
