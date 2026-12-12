import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';

const DAILY_AI_CALLS = 200;

/** Counts one AI call for the user and refuses it above the daily limit. */
export async function countAiCall(userId) {
  const db = getFirestore();
  const usage = db.doc(`ai_usage/${userId}`);
  const day = new Date().toISOString().slice(0, 10);
  await db.runTransaction(async (t) => {
    const data = (await t.get(usage)).data();
    const calls = data?.day === day ? data.calls : 0;
    if (calls >= DAILY_AI_CALLS) {
      throw new HttpsError('resource-exhausted', 'Daily AI limit reached');
    }
    t.set(usage, { day, calls: calls + 1 });
  });
}

/**
 * Runs [action] unless the same [name] is already running, in which case it
 * returns undefined. A crashed run stops blocking after [minutes].
 */
export async function runOnce(name, minutes, action) {
  const db = getFirestore();
  const lock = db.doc(`generation_locks/${name}`);
  const acquired = await db.runTransaction(async (t) => {
    const startedAt = (await t.get(lock)).get('startedAt');
    if (startedAt && startedAt.toMillis() > Timestamp.now().toMillis() - minutes * 60_000) {
      return false;
    }
    t.set(lock, { startedAt: FieldValue.serverTimestamp() });
    return true;
  });
  if (!acquired) return undefined;
  try {
    return await action();
  } finally {
    await lock.delete();
  }
}

/** Reads a text argument of a call, refusing oversized input. */
export function textArg(value, name, maxLength = 8000) {
  const text = typeof value === 'string' ? value : JSON.stringify(value ?? '');
  if (text.length > maxLength) {
    throw new HttpsError('invalid-argument', `${name} is too long`);
  }
  return text;
}
