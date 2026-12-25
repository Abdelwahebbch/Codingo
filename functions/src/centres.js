import { randomInt } from 'node:crypto';
import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import {
  INVITE_DAYS, MAX_ACTIVE_CLASSES, MAX_WRONG_CODES, ORPHAN_CLASS_DAYS,
} from './class_limits.js';

/*
 * centres/{id}                     a training centre, readable by its members
 * centre_members/{centreId}_{uid}  a teacher or admin; without it, no access
 * centre_invites/{code}            single-use invites, only read here
 * class_join_attempts/{uid}        wrong codes a user tried, only read here
 *
 * Roles are rows instead of custom claims: a claim stays valid for up to an
 * hour after it was taken away, a row is checked on every request.
 */

const DAY = 24 * 3600 * 1000;
const HOUR = 3600 * 1000;
const ROLES = ['admin', 'teacher'];

// No characters that look alike (0/O, 1/I/L), like the codes of parties.
const CODE_CHARS = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
export const randomCode = (length) =>
  Array.from({ length }, () => CODE_CHARS[randomInt(CODE_CHARS.length)]).join('');

/** A code as people type it: any case, with spaces or dashes. */
export function codeArg(value) {
  const code = typeof value === 'string' ? value.replaceAll(/[\s-]/g, '').toUpperCase() : '';
  return /^[2-9A-Z]{4,20}$/.test(code) ? code : null;
}

/** An id sent by a client, safe to use in a path. */
export function idArg(value, name) {
  if (typeof value !== 'string' || !/^[\w-]{1,128}$/.test(value)) {
    throw new HttpsError('invalid-argument', `Bad ${name}`);
  }
  return value;
}

/** A short text a client has to give. */
export function nameArg(value, name, maxLength) {
  const text = typeof value === 'string' ? value.trim().replaceAll(/\s+/g, ' ') : '';
  if (!text || text.length > maxLength) {
    throw new HttpsError('invalid-argument', `Give a ${name} of at most ${maxLength} characters`);
  }
  return text;
}

/** An error with a [reason] that the website can translate. */
export const refuse = (reason, message, code = 'failed-precondition') =>
  new HttpsError(code, message, { reason });

const notAllowed = () => refuse('notAllowed', 'You do not have access to this', 'permission-denied');

const centreDoc = (db, id) => db.doc(`centres/${id}`);
export const centreMemberDoc = (db, centreId, uid) => db.doc(`centre_members/${centreId}_${uid}`);

/** The user's membership, when they are now in this centre and it is approved. */
export async function requireCentreMember(t, uid, centreId, role) {
  const db = getFirestore();
  const [centre, member] = await t.getAll(centreDoc(db, centreId), centreMemberDoc(db, centreId, uid));
  if (!member.exists || (role && member.get('role') !== role)) throw notAllowed();
  if (centre.get('status') !== 'approved') {
    throw refuse('centreNotApproved', 'This centre is not approved');
  }
  return member;
}

/**
 * The class, when the user may manage it: they must be its teacher AND a
 * current member of its approved centre. Every function of a teacher starts
 * with this check; firestore.rules has the same one.
 */
export async function requireClassTeacher(t, uid, classId) {
  const found = await t.get(getFirestore().doc(`classes/${classId}`));
  if (!found.exists || found.get('teacherId') !== uid) throw notAllowed();
  await requireCentreMember(t, uid, found.get('centreId'));
  return found;
}

/** The class, when the user may change it and it is not archived. */
export async function requireOpenClass(t, uid, classId) {
  const found = await requireClassTeacher(t, uid, classId);
  if (found.get('archived')) throw refuse('classArchived', 'This class is archived');
  return found;
}

/** The class, for its teacher or an admin of its centre. */
export async function requireClassReader(t, uid, classId) {
  const found = await t.get(getFirestore().doc(`classes/${classId}`));
  if (found.exists && found.get('teacherId') !== uid) {
    await requireCentreMember(t, uid, found.get('centreId'), 'admin');
    return found;
  }
  return requireClassTeacher(t, uid, classId);
}

export const activeClassesOf = (db, uid) => db.collection('classes')
  .where('teacherId', '==', uid).where('archived', '==', false);

/** Refuses a class that would be one too many for the teacher. */
export async function requireRoomForClass(t, uid) {
  if ((await t.get(activeClassesOf(getFirestore(), uid))).size >= MAX_ACTIVE_CLASSES) {
    throw refuse('tooManyClasses', `A teacher can have ${MAX_ACTIVE_CLASSES} active classes`);
  }
}

/**
 * Runs [lookUp] unless the user has tried too many wrong codes this hour. A
 * result with the status "notFound" counts as one. The count is part of the
 * transaction, so parallel guesses cannot get around it. [lookUp] returns
 * its result, and a function with its writes if there are any.
 */
export function withCodeLimit(uid, lookUp) {
  const db = getFirestore();
  const attempts = db.doc(`class_join_attempts/${uid}`);
  return db.runTransaction(async (t) => {
    const saved = (await t.get(attempts)).data();
    const isRecent = saved && saved.since.toMillis() > Date.now() - HOUR;
    const wrong = isRecent ? saved.wrong : 0;
    if (wrong >= MAX_WRONG_CODES) return { status: 'tooMany' };
    const { result, write } = await lookUp(t);
    if (result.status === 'notFound') {
      t.set(attempts, { wrong: wrong + 1, since: isRecent ? saved.since : Timestamp.now() });
    }
    write?.();
    return result;
  });
}

/** Asks for a new centre, with the user as its admin. It waits for approval. */
export async function createCentre(uid, args) {
  const db = getFirestore();
  const name = nameArg(args.name, 'name', 80);
  const city = nameArg(args.city, 'city', 60);
  const userName = nameArg(args.userName, 'name', 60);
  const ref = db.collection('centres').doc();
  await db.runTransaction(async (t) => {
    const own = await t.get(db.collection('centre_members').where('uid', '==', uid));
    const ids = own.docs.filter((doc) => doc.get('role') === 'admin').map((doc) => doc.get('centreId'));
    const centres = ids.length > 0 ? await t.getAll(...ids.map((id) => centreDoc(db, id))) : [];
    if (centres.some((centre) => centre.get('status') === 'pending')) {
      throw refuse('centrePending', 'You already have a centre waiting for approval');
    }
    t.create(ref, {
      name, city, status: 'pending', timeZone: 'Africa/Tunis', createdAt: FieldValue.serverTimestamp(),
    });
    t.create(centreMemberDoc(db, ref.id, uid), {
      centreId: ref.id, uid, name: userName, role: 'admin', joinedAt: FieldValue.serverTimestamp(),
    });
  });
  return { centreId: ref.id };
}

/** Makes a code that lets one person into the centre. */
export async function inviteTeacher(uid, args) {
  const db = getFirestore();
  const centreId = idArg(args.centreId, 'centreId');
  const role = ROLES.includes(args.role) ? args.role : 'teacher';
  const code = randomCode(12);
  const expiresAt = Date.now() + INVITE_DAYS * DAY;
  await db.runTransaction(async (t) => {
    await requireCentreMember(t, uid, centreId, 'admin');
    t.create(db.doc(`centre_invites/${code}`), {
      centreId, role, expiresAt: Timestamp.fromMillis(expiresAt),
    });
  });
  return { code, expiresAt };
}

/** Joins the centre of an invite. The status is joined, notFound or tooMany. */
export async function acceptInvite(uid, args) {
  const db = getFirestore();
  const name = nameArg(args.name, 'name', 60);
  const code = codeArg(args.code);
  return withCodeLimit(uid, async (t) => {
    const notFound = { result: { status: 'notFound' } };
    if (!code) return notFound;
    const invite = await t.get(db.doc(`centre_invites/${code}`));
    if (!invite.exists || invite.get('expiresAt').toMillis() <= Date.now()) return notFound;
    const centreId = invite.get('centreId');
    const [centre, member] = await t.getAll(centreDoc(db, centreId), centreMemberDoc(db, centreId, uid));
    if (centre.get('status') !== 'approved') return notFound;
    const result = { status: 'joined', centreId };
    // Someone who is in already leaves the invite for the person it is for.
    if (member.exists) return { result };
    return {
      result,
      write: () => {
        t.delete(invite.ref);
        t.create(member.ref, {
          centreId, uid, name, role: invite.get('role'), joinedAt: FieldValue.serverTimestamp(),
        });
      },
    };
  });
}

/**
 * Takes a teacher out of the centre. Their classes go to the admin who asks
 * for it, in the same transaction. The limit of active classes does not
 * apply: no class may be left without a teacher.
 */
export async function removeTeacher(uid, args) {
  const db = getFirestore();
  const centreId = idArg(args.centreId, 'centreId');
  const teacherId = idArg(args.uid, 'uid');
  if (teacherId === uid) throw refuse('notYourself', 'You cannot remove yourself');
  return db.runTransaction(async (t) => {
    const admin = await requireCentreMember(t, uid, centreId, 'admin');
    const classes = await t.get(db.collection('classes')
      .where('centreId', '==', centreId).where('teacherId', '==', teacherId));
    classes.forEach((doc) => t.update(doc.ref, { teacherId: uid, teacherName: admin.get('name') }));
    t.delete(centreMemberDoc(db, centreId, teacherId));
    return { transferred: classes.size };
  });
}

/** Lets a centre admin give a class to another member of the centre. */
export async function transferClass(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const teacherId = idArg(args.uid, 'uid');
  await db.runTransaction(async (t) => {
    const found = await t.get(db.doc(`classes/${classId}`));
    if (!found.exists) throw notAllowed();
    const centreId = found.get('centreId');
    await requireCentreMember(t, uid, centreId, 'admin');
    const teacher = await t.get(centreMemberDoc(db, centreId, teacherId));
    if (!teacher.exists) throw refuse('notInCentre', 'This person is not in the centre');
    if (found.get('teacherId') === teacherId) return;
    if (!found.get('archived')) await requireRoomForClass(t, teacherId);
    // A class that was going to be deleted has a teacher again.
    t.update(found.ref, { teacherId, teacherName: teacher.get('name'), deleteAt: null });
  });
}

const membersOf = (db, centreId) => db.collection('centre_members').where('centreId', '==', centreId);

/**
 * The centres that would have no admin without the user, and the members who
 * could follow them. Asked before the user deletes their account.
 */
export async function getLeftCentres(uid) {
  const db = getFirestore();
  const own = await db.collection('centre_members')
    .where('uid', '==', uid).where('role', '==', 'admin').get();
  const centres = await Promise.all(own.docs.map(async (doc) => {
    const centreId = doc.get('centreId');
    const [centre, members] = await Promise.all([centreDoc(db, centreId).get(), membersOf(db, centreId).get()]);
    const others = members.docs.filter((member) => member.get('uid') !== uid);
    if (others.length === 0 || others.some((member) => member.get('role') === 'admin')) return [];
    return [{
      centreId,
      name: centre.get('name') ?? '',
      members: others.map((member) => ({ uid: member.get('uid'), name: member.get('name') })),
    }];
  }));
  return { centres: centres.flat() };
}

/**
 * Takes a user who deletes their account out of all centres. [successors]
 * has the member they chose to be the next admin, by centre. Nobody becomes
 * admin without being chosen: scripts/centre.js lists centres without one.
 *
 * The user's classes go to the successor, or else to the admin who has been
 * in the centre longest. Without any, they are archived, and deleted later
 * by deleteExpiredClasses.
 */
export async function leaveCentres(uid, successors = {}) {
  const db = getFirestore();
  await db.runTransaction(async (t) => {
    const [memberships, classes] = await Promise.all([
      t.get(db.collection('centre_members').where('uid', '==', uid)),
      t.get(db.collection('classes').where('teacherId', '==', uid)),
    ]);
    const promoted = [];
    for (const doc of memberships.docs.filter((row) => row.get('role') === 'admin')) {
      const successor = successors[doc.get('centreId')];
      if (!successor) continue;
      const member = await t.get(centreMemberDoc(db, doc.get('centreId'), idArg(successor, 'successor')));
      if (!member.exists || successor === uid) {
        throw refuse('notInCentre', 'The person you chose is not in the centre any more. Choose again');
      }
      promoted.push(member);
    }
    const centreIds = [...new Set(classes.docs.map((doc) => doc.get('centreId')))];
    const heirs = new Map(await Promise.all(centreIds.map(async (centreId) => {
      const chosen = promoted.find((doc) => doc.get('centreId') === centreId);
      if (chosen) return [centreId, chosen];
      const admins = await t.get(membersOf(db, centreId).where('role', '==', 'admin'));
      const [heir] = admins.docs.filter((doc) => doc.get('uid') !== uid)
        .sort((a, b) => a.get('joinedAt').toMillis() - b.get('joinedAt').toMillis());
      return [centreId, heir];
    })));
    promoted.forEach((doc) => t.update(doc.ref, { role: 'admin' }));
    for (const doc of classes.docs) {
      const heir = heirs.get(doc.get('centreId'));
      t.update(doc.ref, heir
        ? { teacherId: heir.get('uid'), teacherName: heir.get('name') }
        : {
          teacherId: '',
          teacherName: '',
          archived: true,
          deleteAt: Timestamp.fromMillis(Date.now() + ORPHAN_CLASS_DAYS * DAY),
        });
    }
    memberships.forEach((doc) => t.delete(doc.ref));
  });
}

/** Removes invites nobody used in time. */
export async function deleteExpiredInvites(now = Date.now()) {
  const db = getFirestore();
  const old = await db.collection('centre_invites')
    .where('expiresAt', '<=', Timestamp.fromMillis(now)).get();
  await Promise.all(old.docs.map((doc) => doc.ref.delete()));
  return old.size;
}
