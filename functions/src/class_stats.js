import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { toStatsEntry, totalsOf } from './class_progress.js';

/*
 * class_stats/{sessionId}_{uid}  one student's results, written together with
 *                                the attempt they come from
 * class_stats/{sessionId}        the totals of the class, without names. They
 *                                keep the results of students who left.
 */

export const studentStatsDoc = (db, sessionId, uid) => db.doc(`class_stats/${sessionId}_${uid}`);

/** Writes the results of one mission into the student's row. */
export function saveStudentStats(t, copy) {
  const { classId, sessionId, uid, missionId } = copy;
  t.set(studentStatsDoc(getFirestore(), sessionId, uid), {
    classId, sessionId, uid, hidden: false, missions: { [missionId]: toStatsEntry(copy) },
  // Replaces the whole entry: merging would keep a mistake that was corrected.
  }, { mergeFields: ['classId', 'sessionId', 'uid', 'hidden', `missions.${missionId}`] });
}

/** Takes a mission out of the results of these students. */
export function removeFromStats(t, sessionId, missionId, uids) {
  for (const uid of uids) {
    t.update(studentStatsDoc(getFirestore(), sessionId, uid), { [`missions.${missionId}`]: FieldValue.delete() });
  }
}

/**
 * Works out the totals of a session again from its students' rows. It never
 * adds to the old totals, so an event that arrives twice changes nothing.
 *
 * Its transaction holds the totals, and reads the rows only after that. When
 * two run at once, one waits for the other or starts again, and then reads
 * the rows again. So the last one to write has always read the newest rows,
 * and an older calculation cannot replace a newer one. The rows themselves
 * are read outside of the transaction, so that no student has to wait.
 */
export async function updateSessionStats(sessionId) {
  const db = getFirestore();
  await db.runTransaction(async (t) => {
    const totals = await t.get(db.doc(`class_stats/${sessionId}`));
    const rows = (await db.collection('class_stats').where('sessionId', '==', sessionId).get())
      .docs.map((doc) => doc.data()).filter(({ uid }) => uid);
    const classId = rows[0]?.classId ?? totals.get('classId');
    if (!classId) return;
    // Without its centre, the class is being deleted with all of its rows.
    if (rows.length === 0 || !(await db.doc(`classes/${classId}`).get()).get('centreId')) {
      if (totals.exists) t.delete(totals.ref);
      return;
    }
    t.set(totals.ref, {
      classId,
      sessionId,
      uid: null,
      hidden: false,
      students: rows.length,
      missions: totalsOf(rows),
      revision: (totals.get('revision') ?? 0) + 1,
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
}
