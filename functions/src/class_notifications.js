import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { logger } from 'firebase-functions/v2';
import { HttpsError } from 'firebase-functions/v2/https';

/*
 * user_devices/{token}  a phone that wants notifications, with its userId.
 *                       Turning them off deletes the row.
 *
 * A notification can be read on a locked screen by anyone, so it has the name
 * of the class and a number, never a title, a result or a name.
 */

const HOUR = 3600 * 1000;
/** A reminder comes this long before the due date, */
const REMIND_BEFORE = 24 * HOUR;
/** never this soon after the news of the publication, */
const QUIET_AFTER_PUBLICATION = 6 * HOUR;
/** and only between these hours of the day, in the time zone of the centre. */
const DAY_HOURS = [8, 20];

const TEXTS = {
  fr: {
    published: (n) => (n === 1 ? '1 nouvelle mission' : `${n} nouvelles missions`),
    due: (n) => (n === 1 ? '1 mission à rendre dans moins de 24 heures' : `${n} missions à rendre dans moins de 24 heures`),
  },
  en: {
    published: (n) => (n === 1 ? '1 new mission' : `${n} new missions`),
    due: (n) => (n === 1 ? '1 mission is due in less than 24 hours' : `${n} missions are due in less than 24 hours`),
  },
  ar: {
    published: (n) => `مهام جديدة: ${n}`,
    due: (n) => `مهام يجب تسليمها خلال أقل من 24 ساعة: ${n}`,
  },
};

/** Turns notifications on or off for the phone of [token]. */
export async function registerDevice(uid, args) {
  const { token } = args;
  if (typeof token !== 'string' || !/^[\w:-]{20,1000}$/.test(token)) {
    throw new HttpsError('invalid-argument', 'Bad token');
  }
  const ref = getFirestore().doc(`user_devices/${token}`);
  await getFirestore().runTransaction(async (t) => {
    const row = await t.get(ref);
    // The phone belongs to whoever uses it now, not to an earlier player.
    if (args.enabled === true) t.set(ref, { userId: uid, createdAt: Timestamp.now() });
    else if (row.get('userId') === uid) t.delete(ref);
  });
}

/** No emulator receives messages, and tests must never reach a real phone. */
const logOnly = {
  sendEachForMulticast: async ({ tokens, notification }) => {
    logger.info(`Not sent on the emulators, to ${tokens.length} phones: ${notification.title}: ${notification.body}`);
    return { responses: tokens.map(() => ({ success: true })) };
  },
};

const inGroups = (items, size) => Array.from(
  { length: Math.ceil(items.length / size) },
  (_, i) => items.slice(i * size, (i + 1) * size),
);

/** Sends a message to the phones of these users, and forgets phones that are gone. */
export async function sendPush(
  uids,
  { title, body, classId },
  messaging = process.env.FIRESTORE_EMULATOR_HOST ? logOnly : getMessaging(),
) {
  const devices = getFirestore().collection('user_devices');
  const rows = await Promise.all(inGroups(uids, 30).map((some) => devices.where('userId', 'in', some).get()));
  const tokens = rows.flatMap(({ docs }) => docs.map((doc) => doc.id));
  for (const some of inGroups(tokens, 500)) {
    const { responses } = await messaging.sendEachForMulticast({
      tokens: some,
      notification: { title, body },
      data: { classId },
      android: { ttl: REMIND_BEFORE },
    });
    await Promise.all(responses.map(({ error }, i) => (
      error?.code === 'messaging/registration-token-not-registered' ? devices.doc(some[i]).delete() : null)));
  }
}

/** One message per student with the number of their missions. */
async function tell(kind, found, missions, recipients, send) {
  const counts = new Map();
  for (const uid of recipients) counts.set(uid, (counts.get(uid) ?? 0) + 1);
  const text = (TEXTS[missions[0].get('textLanguage')] ?? TEXTS.fr)[kind];
  for (const count of new Set(counts.values())) {
    const uids = [...counts.keys()].filter((uid) => counts.get(uid) === count);
    await send(uids, { title: found.get('name'), body: text(count), classId: found.id });
  }
}

const byClass = (missions) => Map.groupBy(missions, (mission) => mission.get('classId'));

/**
 * Tells students about missions that were just published: once, however many
 * there are. It never fails, because the missions are published already.
 */
export async function notifyPublished(missionIds, send = sendPush) {
  if (missionIds.length === 0) return;
  const db = getFirestore();
  try {
    const all = await db.getAll(...missionIds.map((id) => db.doc(`class_missions/${id}`)));
    for (const [classId, missions] of byClass(all)) {
      const [found, members] = await Promise.all([
        db.doc(`classes/${classId}`).get(),
        db.collection('class_members').where('classId', '==', classId).where('status', '==', 'active').get(),
      ]);
      const students = members.docs.map((doc) => doc.get('uid'));
      const recipients = missions.flatMap((mission) => {
        const targets = mission.get('targets');
        return students.filter((uid) => !targets || targets.includes(uid));
      });
      await tell('published', found, missions, recipients, send);
    }
  } catch (error) {
    logger.error('Telling students about new missions failed', error);
  }
}

const hourIn = (timeZone, time) => Number(new Intl.DateTimeFormat('en-GB', {
  timeZone, hour: '2-digit', hourCycle: 'h23',
}).format(time));

/** Reminds students, once, of the missions they have not finished. */
export async function remindDueMissions(now = Date.now(), send = sendPush) {
  const db = getFirestore();
  const due = await db.collection('class_missions')
    .where('dueAt', '>', Timestamp.fromMillis(now))
    .where('dueAt', '<=', Timestamp.fromMillis(now + REMIND_BEFORE)).get();
  const missions = due.docs.filter((mission) => mission.get('status') === 'published' && !mission.get('reminded')
    && mission.get('publishedAt').toMillis() <= now - QUIET_AFTER_PUBLICATION);
  let reminded = 0;
  for (const [classId, candidates] of byClass(missions)) {
    try {
      const found = await db.doc(`classes/${classId}`).get();
      if (!found.exists || !found.get('centreId') || found.get('archived')) continue;
      const centre = await db.doc(`centres/${found.get('centreId')}`).get();
      if (centre.get('status') !== 'approved') continue;
      const hour = hourIn(centre.get('timeZone'), now);
      if (hour < DAY_HOURS[0] || hour >= DAY_HOURS[1]) continue;

      // Marked first: a reminder that is lost is better than one sent twice.
      const claimed = await db.runTransaction(async (t) => {
        const current = await t.getAll(...candidates.map(({ ref }) => ref));
        const fresh = current.filter((mission) => mission.get('status') === 'published' && !mission.get('reminded'));
        fresh.forEach(({ ref }) => t.update(ref, { reminded: true }));
        return fresh;
      });
      if (claimed.length === 0) continue;
      const copies = await Promise.all(inGroups(claimed.map(({ id }) => id), 30).map((ids) => (
        db.collection('class_assignments').where('missionId', 'in', ids).get())));
      const recipients = copies.flatMap(({ docs }) => docs).filter((copy) => !copy.get('hidden')
        && !copy.get('solvedAt') && !copy.get('gaveUpAt')).map((copy) => copy.get('uid'));
      await tell('due', found, claimed, recipients, send);
      reminded += claimed.length;
    } catch (error) {
      logger.error(`Reminding class ${classId} failed`, error);
    }
  }
  return reminded;
}
