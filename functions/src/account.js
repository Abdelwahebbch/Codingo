import { getAuth } from 'firebase-admin/auth';
import { FieldValue, Filter, getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { leaveCentres } from './centres.js';
import { deleteUploads } from './courses.js';
import { leaveParty } from './party.js';

/** Collections whose rows have the user's id as their own id. */
const OWN_ROWS = ['user_profiles', 'user_goals', 'learning_paths', 'ai_usage', 'party_member', 'party_answers',
  'class_join_attempts', 'class_xp'];

/** Collections whose rows name their owner in a field. */
const OWNED_ROWS = {
  missions: 'user_id',
  learning_path_milestones: 'learningPathId',
  learning_path_concepts: 'learningPathId',
  learning_path_missions: 'learningPathId',
  user_devices: 'userId',
  feedbacks: 'userid',
  class_members: 'uid',
  class_assignments: 'uid',
  class_ai_usage: 'uid',
  class_attempts: 'uid',
  class_conversations: 'uid',
  // Updates the totals of the class too, see updateSessionStats.
  class_stats: 'uid',
};

const LOCKS = ['daily', 'path'];
const LOCK_WAIT_SECONDS = 60;

/** Waits for running generations, which would add rows after the deletion. */
async function waitForGenerations(db, userId) {
  const locks = LOCKS.map((name) => db.doc(`generation_locks/${name}_${userId}`));
  for (let i = 0; i < LOCK_WAIT_SECONDS; i++) {
    const running = (await db.getAll(...locks)).some((lock) => lock.exists);
    if (!running) return;
    await new Promise((resolve) => { setTimeout(resolve, 1000); });
  }
}

/** The fields of a finished game, shared with its other players, without the user. */
export function withoutPlayer(game, userId) {
  return {
    ...(game.hoster_id === userId && { hoster_id: '', partyName: '' }),
    partyMembers: (game.partyMembers ?? []).map((json) => {
      const player = JSON.parse(json);
      if (player.userId !== userId) return json;
      return JSON.stringify({ ...player, userId: '', username: 'Deleted user', imageId: '' });
    }),
  };
}

/**
 * Deletes the user's data, then the account. The account goes last, so a
 * failed deletion can be started again. [successors]: see leaveCentres.
 */
export async function deleteUserAccount(userId, successors) {
  const db = getFirestore();
  // First, because it refuses a successor who left in the meantime.
  await leaveCentres(userId, successors);
  await deleteUploads(userId);
  await waitForGenerations(db, userId);
  await leaveParty(userId);

  const [targeted, games, ...owned] = await Promise.all([
    db.collection('class_missions').where('targets', 'array-contains', userId).select().get(),
    db.collection('party_history').where(Filter.or(
      Filter.where('membersId', 'array-contains', userId),
      Filter.where('hoster_id', '==', userId),
    )).get(),
    ...Object.entries(OWNED_ROWS).map(([table, field]) => (
      db.collection(table).where(field, '==', userId).select().get())),
  ]);

  const writer = db.bulkWriter();
  const writes = Promise.all([
    ...games.docs.map((doc) => writer.update(doc.ref, {
      ...withoutPlayer(doc.data(), userId), membersId: FieldValue.arrayRemove(userId),
    })),
    ...targeted.docs.map((doc) => writer.update(doc.ref, { targets: FieldValue.arrayRemove(userId) })),
    ...owned.flatMap((rows) => rows.docs).map((doc) => writer.delete(doc.ref)),
    ...OWN_ROWS.map((table) => writer.delete(db.doc(`${table}/${userId}`))),
    ...LOCKS.map((name) => writer.delete(db.doc(`generation_locks/${name}_${userId}`))),
  ]);
  await Promise.all([writes, writer.close()]);

  await getStorage().bucket().file(`avatars/${userId}`).delete({ ignoreNotFound: true });
  try {
    await getAuth().deleteUser(userId);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }
}
