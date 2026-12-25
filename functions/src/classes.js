import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import {
  centreMemberDoc, codeArg, idArg, nameArg, randomCode, requireCentreMember, requireClassTeacher,
  requireRoomForClass, withCodeLimit,
} from './centres.js';
import { planAssignments } from './class_missions.js';
import { deleteFile } from './courses.js';

/*
 * classes/{id}                   basic information, also readable by its students
 * class_codes/{code}             the class of a join code, only read here
 * class_members/{classId}_{uid}  a student; status is active, left or removed
 */

/** Collections with a classId, which go when their class is deleted. */
const CLASS_ROWS = ['class_codes', 'class_members', 'class_sessions', 'class_course_texts', 'class_missions',
  'class_mission_keys', 'class_assignments', 'class_ai_usage'];

const LANGUAGES = ['Python', 'JavaScript', 'Dart', 'Java', 'C++'];
const LEVELS = ['beginner', 'intermediate', 'advanced'];
const CODE_LENGTH = 7;

const classDoc = (db, id) => db.doc(`classes/${id}`);
const memberDoc = (db, classId, uid) => db.doc(`class_members/${classId}_${uid}`);
const codesOf = (db, classId) => db.collection('class_codes').where('classId', '==', classId);

const oneOf = (list, value, name) => {
  if (!list.includes(value)) throw new HttpsError('invalid-argument', `Bad ${name}`);
  return value;
};

/** A code no class has. Must run before the writes of the transaction. */
async function unusedCode(t, db) {
  let ref;
  do {
    ref = db.doc(`class_codes/${randomCode(CODE_LENGTH)}`);
  } while ((await t.get(ref)).exists);
  return ref;
}

const newCodeRow = (classId) => ({ classId, active: true, createdAt: FieldValue.serverTimestamp() });

/** Creates a class with its code, or changes the class [classId]. */
export async function saveClass(uid, args) {
  const db = getFirestore();
  const fields = {
    name: nameArg(args.name, 'name', 80),
    language: oneOf(LANGUAGES, args.language, 'language'),
    level: oneOf(LEVELS, args.level, 'level'),
  };
  if (args.classId) {
    const classId = idArg(args.classId, 'classId');
    await db.runTransaction(async (t) => {
      t.update((await requireClassTeacher(t, uid, classId)).ref, fields);
    });
    return { classId };
  }
  const centreId = idArg(args.centreId, 'centreId');
  const ref = db.collection('classes').doc();
  await db.runTransaction(async (t) => {
    const teacher = await requireCentreMember(t, uid, centreId);
    await requireRoomForClass(t, uid);
    const code = await unusedCode(t, db);
    t.create(ref, {
      ...fields,
      centreId,
      teacherId: uid,
      teacherName: teacher.get('name'),
      archived: false,
      deleteAt: null,
      createdAt: FieldValue.serverTimestamp(),
    });
    t.create(code, newCodeRow(ref.id));
  });
  return { classId: ref.id };
}

/** Archives a class, or opens it again. Nobody can join an archived class. */
export async function archiveClass(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const archived = args.archived === true;
  await db.runTransaction(async (t) => {
    const found = await requireClassTeacher(t, uid, classId);
    if (found.get('archived') === archived) return;
    if (!archived) await requireRoomForClass(t, uid);
    t.update(found.ref, { archived });
  });
}

/** Reads the join code of a class, replaces it, or turns it on or off. */
export async function setClassCode(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const action = oneOf(['get', 'regenerate', 'enable', 'disable'], args.action, 'action');
  return db.runTransaction(async (t) => {
    await requireClassTeacher(t, uid, classId);
    const codes = await t.get(codesOf(db, classId));
    const [current] = codes.docs;
    if (action === 'regenerate' || !current) {
      const code = await unusedCode(t, db);
      codes.forEach((doc) => t.delete(doc.ref));
      t.create(code, newCodeRow(classId));
      return { code: code.id, active: true };
    }
    const active = action === 'get' ? current.get('active') : action === 'enable';
    if (active !== current.get('active')) t.update(current.ref, { active });
    return { code: current.id, active };
  });
}

/**
 * Finds the class of a code for the user. The status says whether they can
 * join: open, joined (they are in it), closed, removed, ownClass or notFound.
 */
async function findClass(t, db, uid, givenCode) {
  const code = codeArg(givenCode);
  const row = code && await t.get(db.doc(`class_codes/${code}`));
  if (!row?.exists) return { status: 'notFound' };
  const classId = row.get('classId');
  const [found, member] = await t.getAll(classDoc(db, classId), memberDoc(db, classId, uid));
  if (!found.exists) return { status: 'notFound' };
  const centre = await t.get(db.doc(`centres/${found.get('centreId')}`));

  let status = 'open';
  if (member.get('status') === 'active') status = 'joined';
  else if (found.get('teacherId') === uid) status = 'ownClass';
  else if (!row.get('active') || found.get('archived') || centre.get('status') !== 'approved') {
    status = 'closed';
  // The code a removed student already knows does not let them in again.
  } else if (member.get('status') === 'removed'
    && row.get('createdAt').toMillis() <= member.get('endedAt').toMillis()) status = 'removed';
  return { status, found, member, centre };
}

/** What a student sees before they confirm. */
export function previewClass(uid, args) {
  const db = getFirestore();
  return withCodeLimit(uid, async (t) => {
    const { status, found, member, centre } = await findClass(t, db, uid, args.code);
    if (!found) return { result: { status } };
    return {
      result: {
        status,
        classId: found.id,
        className: found.get('name'),
        teacherName: found.get('teacherName'),
        centreName: centre.get('name') ?? '',
        language: found.get('language'),
        // Their earlier work becomes visible to the teacher again.
        wasMember: member.exists && status !== 'joined',
      },
    };
  });
}

/** Adds the user to the class of the code. Calling it again changes nothing. */
export function joinClass(uid, args) {
  const db = getFirestore();
  const name = nameArg(args.name, 'name', 60);
  return withCodeLimit(uid, async (t) => {
    const { status, found, member } = await findClass(t, db, uid, args.code);
    if (status !== 'open') return { result: { status, ...(found && { classId: found.id }) } };
    const assign = await planAssignments(t, found.id, uid);
    return {
      result: { status: 'joined', classId: found.id },
      write: () => {
        t.set(member.ref, {
          classId: found.id,
          uid,
          name,
          status: 'active',
          joinedAt: FieldValue.serverTimestamp(),
          endedAt: null,
        });
        assign();
      },
    };
  });
}

/** Ends a membership, and hides it and the student's work from the teacher. */
async function endMembership(t, db, classId, uid, status) {
  const member = await t.get(memberDoc(db, classId, uid));
  if (member.get('status') !== 'active') return;
  const work = await t.get(db.collection('class_assignments')
    .where('classId', '==', classId).where('uid', '==', uid));
  t.update(member.ref, { status, endedAt: FieldValue.serverTimestamp() });
  work.forEach((doc) => t.update(doc.ref, { hidden: true }));
}

export async function leaveClass(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  await db.runTransaction((t) => endMembership(t, db, classId, uid, 'left'));
}

export async function removeStudent(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const studentId = idArg(args.uid, 'uid');
  await db.runTransaction(async (t) => {
    await requireClassTeacher(t, uid, classId);
    await endMembership(t, db, classId, studentId, 'removed');
  });
}

/** Deletes the classes that lost their last teacher long enough ago. */
export async function deleteExpiredClasses(now = Date.now()) {
  const db = getFirestore();
  const expired = await db.collection('classes')
    .where('deleteAt', '<=', Timestamp.fromMillis(now)).get();
  let deleted = 0;
  for (const { id, ref } of expired.docs) {
    const isOurs = await db.runTransaction(async (t) => {
      const deleteAt = (await t.get(ref)).get('deleteAt');
      // An admin may have given it a teacher in the meantime.
      if (!deleteAt || deleteAt.toMillis() > now) return false;
      // Without its centre, nobody can take it over any more.
      t.update(ref, { centreId: '' });
      return true;
    });
    if (!isOurs) continue;
    // The class goes last, so a failed deletion starts again the next day.
    await deleteClassRows(id);
    await ref.delete();
    deleted++;
  }
  return deleted;
}

async function deleteClassRows(classId) {
  const db = getFirestore();
  const courses = await db.collection('class_courses').where('classId', '==', classId).get();
  await Promise.all(courses.docs.map((doc) => deleteFile(doc.get('filePath'))));
  const writer = db.bulkWriter();
  courses.forEach((doc) => writer.delete(doc.ref));
  for (const table of CLASS_ROWS) {
    const rows = await db.collection(table).where('classId', '==', classId).select().get();
    rows.forEach((doc) => writer.delete(doc.ref));
  }
  await writer.close();
}
