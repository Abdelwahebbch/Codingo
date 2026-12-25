import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions/v2';
import { HttpsError } from 'firebase-functions/v2/https';
import {
  idArg, nameArg, refuse, requireClassReader, requireOpenClass,
} from './centres.js';
import { countClassAi } from './class_limits.js';
import {
  classMissionRules, classMissionSchema, MISSION_TYPES, toClassMission,
} from './class_mission_fields.js';
import { notifyPublished } from './class_notifications.js';
import { addMisconception, courseTextDoc, requireCourse } from './courses.js';
import { removeFromStats } from './class_stats.js';
import { runOnce } from './limits.js';
import { data, TEACHER } from './prompts.js';

/*
 * class_sessions/{id}                 a lesson of the class
 * class_missions/{id}                 for teachers; draft, scheduled,
 *                                     published or withdrawn
 * class_mission_keys/{id}             the answers, only read here
 * class_assignments/{missionId}_{uid} a student's own copy without the answer,
 *                                     with their progress
 *
 * Students read their own copies only: a list of who gets a mission would
 * show them who needs help.
 */

const LANGUAGES = { fr: 'French', ar: 'Arabic', en: 'English' };
const MAX_CONCEPTS = 10;
const MAX_PER_CONCEPT = 5;
/** Characters of the course given for one concept. */
const MAX_CONTEXT = 40_000;

const missionDoc = (db, id) => db.doc(`class_missions/${id}`);
const keyDoc = (db, id) => db.doc(`class_mission_keys/${id}`);
const assignmentsOf = (db, missionId) => db.collection('class_assignments').where('missionId', '==', missionId);
const isDraft = (mission) => ['draft', 'scheduled'].includes(mission.get('status'));

const wholeNumber = (value, min, max, name) => {
  if (!Number.isInteger(value) || value < min || value > max) throw new HttpsError('invalid-argument', `Bad ${name}`);
  return value;
};
const idsArg = (value, max, name) => {
  if (!Array.isArray(value) || value.length === 0 || value.length > max) {
    throw new HttpsError('invalid-argument', `Bad ${name}`);
  }
  return [...new Set(value.map((id) => idArg(id, name)))];
};

/** The mission, when the user may change it. */
async function requireMission(t, uid, missionId) {
  const mission = await t.get(missionDoc(getFirestore(), missionId));
  if (!mission.exists) throw refuse('notAllowed', 'No such mission', 'permission-denied');
  await requireOpenClass(t, uid, mission.get('classId'));
  return mission;
}

// --------------------------------------------------------------- sessions

export async function saveSession(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const title = nameArg(args.title, 'title', 120);
  const { date } = args;
  if (!/^\d{4}-\d\d-\d\d$/.test(date) || Number.isNaN(Date.parse(date))) {
    throw new HttpsError('invalid-argument', 'Bad date');
  }
  const ref = args.sessionId
    ? db.doc(`class_sessions/${idArg(args.sessionId, 'sessionId')}`) : db.collection('class_sessions').doc();
  await db.runTransaction(async (t) => {
    await requireOpenClass(t, uid, classId);
    if (!args.sessionId) {
      t.create(ref, { classId, title, date, createdAt: FieldValue.serverTimestamp() });
      return;
    }
    if ((await t.get(ref)).get('classId') !== classId) throw refuse('notAllowed', 'No such session', 'permission-denied');
    t.update(ref, { title, date });
  });
  return { sessionId: ref.id };
}

// ----------------------------------------------------------------- drafts

/** The pages about a concept, or the start of the course. */
function contextOf(pages, concept) {
  const numbers = concept.pages?.length > 0 ? concept.pages : pages.map((_, i) => i + 1);
  return numbers.map((n) => `[Page ${n}]\n${pages[n - 1] ?? ''}`).join('\n\n').slice(0, MAX_CONTEXT);
}

async function writeMissions(generate, { concept, pages, known, avoid, count, types, difficulty, language, code }) {
  const { missions } = await generate({
    instructions: `${TEACHER}
Write practice missions on one concept of a course, for the students who were
in the lesson. Only ask what the course teaches. Write all text in
${LANGUAGES[language]}, but keep the code as it would be in a real program.
${classMissionRules}`,
    prompt: `Write ${count} different missions, with code in ${code}. Difficulty from 1 to 5: ${difficulty}
Concept: ${data(`${concept.name}. ${concept.description}`)}
Known mistakes: ${data(known.map(({ label }) => label).join('\n'))}
Missions that exist already: ${data(avoid.join('\n'))}
Course: ${data(contextOf(pages, concept))}`,
    schema: {
      type: 'object',
      properties: {
        missions: { type: 'array', minItems: count, maxItems: count, items: classMissionSchema(types) },
      },
      required: ['missions'],
    },
  });
  return (missions ?? []).filter((mission) => types.includes(mission.type))
    .map((mission) => toClassMission({ ...mission, difficulty }, pages)).filter(Boolean).slice(0, count);
}

/** Gives every wrong option the id of its mistake in the course's list. */
function linkMistakes(key, list) {
  return {
    ...key,
    misconceptions: key.misconceptions.map(({ option, label }) => ({
      option, ...(addMisconception(list, label) ?? { id: null, label: '' }),
    })),
  };
}

/**
 * Writes drafts for the chosen concepts of a course. A concept that fails
 * does not stop the others; its id is in [failed].
 */
export async function createClassMissions(uid, args, generate) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const sessionId = idArg(args.sessionId, 'sessionId');
  const courseId = idArg(args.courseId, 'courseId');
  const conceptIds = idsArg(args.conceptIds, MAX_CONCEPTS, 'conceptIds');
  const count = wholeNumber(args.count, 1, MAX_PER_CONCEPT, 'count');
  const difficulty = wholeNumber(args.difficulty, 1, 5, 'difficulty');
  const types = idsArg(args.types, MISSION_TYPES.length, 'types');
  const { language } = args;
  if (!types.every((type) => MISSION_TYPES.includes(type)) || !Object.hasOwn(LANGUAGES, language)) {
    throw new HttpsError('invalid-argument', 'Bad types or language');
  }

  const { found, concepts, pages } = await db.runTransaction(async (t) => {
    const course = await requireCourse(t, uid, courseId);
    const [klass, session, texts] = await t.getAll(
      db.doc(`classes/${classId}`), db.doc(`class_sessions/${sessionId}`), courseTextDoc(db, courseId),
    );
    if (course.get('classId') !== classId || session.get('classId') !== classId) {
      throw refuse('notAllowed', 'No such course or session', 'permission-denied');
    }
    if (course.get('status') !== 'ready') throw refuse('courseNotReady', 'The course is not ready');
    if (!texts.exists) throw refuse('courseFileGone', 'The file of this course was deleted');
    return {
      found: klass,
      concepts: course.get('concepts').filter(({ id }) => conceptIds.includes(id)),
      pages: texts.get('pages'),
    };
  });
  const centreId = found.get('centreId');

  const failed = [];
  let created = 0;
  let refusal;
  const writeFor = async (concept) => {
    try {
      await countClassAi('missions', { classId, centreId });
      const [course, existing] = await Promise.all([
        db.doc(`class_courses/${courseId}`).get(),
        db.collection('class_missions').where('courseId', '==', courseId).where('conceptId', '==', concept.id).get(),
      ]);
      const written = await writeMissions(generate, {
        concept, pages, count, types, difficulty, language,
        known: course.get('misconceptions') ?? [],
        avoid: existing.docs.map((doc) => doc.get('title')).slice(0, 30),
        code: found.get('language'),
      });
      if (written.length === 0) throw new Error('No usable mission was generated');
      await db.runTransaction(async (t) => {
        // Again, because this took a while.
        const now = await requireCourse(t, uid, courseId);
        const list = [...now.get('misconceptions')];
        for (const { mission, key } of written) {
          const ref = db.collection('class_missions').doc();
          t.create(keyDoc(db, ref.id), { classId, ...linkMistakes(key, list) });
          t.create(ref, {
            ...mission,
            classId,
            sessionId,
            courseId,
            conceptId: concept.id,
            conceptName: concept.name,
            textLanguage: language,
            unverified: key.unverified,
            status: 'draft',
            started: false,
            targets: null,
            publishAt: null,
            publishedAt: null,
            dueAt: null,
            replaces: null,
            createdAt: FieldValue.serverTimestamp(),
          });
        }
        t.update(now.ref, { misconceptions: list });
      });
      created += written.length;
    } catch (error) {
      if (error instanceof HttpsError) refusal = error;
      else logger.error(`No missions for ${concept.id} of ${courseId}`, error);
      failed.push(concept.id);
    }
  };
  const isDone = await runOnce(`class_missions_${classId}`, 6, async () => {
    const queue = [...concepts];
    const worker = async () => {
      for (let next = queue.shift(); next; next = queue.shift()) await writeFor(next);
    };
    await Promise.all(Array.from({ length: 3 }, worker));
    return true;
  });
  if (!isDone) throw refuse('busy', 'Missions are already being written for this class');
  if (created === 0) throw refusal ?? new Error('No usable mission was generated');
  return { created, failed };
}

/** Replaces a draft with a new mission of the same type on the same concept. */
export async function regenerateClassMission(uid, args, generate) {
  const db = getFirestore();
  const missionId = idArg(args.missionId, 'missionId');
  const { mission, found, course, pages } = await db.runTransaction(async (t) => {
    const row = await requireMission(t, uid, missionId);
    if (!isDraft(row)) throw refuse('notADraft', 'Only drafts can be written again');
    const [klass, from, texts] = await t.getAll(
      db.doc(`classes/${row.get('classId')}`), db.doc(`class_courses/${row.get('courseId')}`),
      courseTextDoc(db, row.get('courseId')),
    );
    if (!from.exists || !texts.exists) throw refuse('courseFileGone', 'The file of this course was deleted');
    return { mission: row, found: klass, course: from, pages: texts.get('pages') };
  });
  const isDone = await runOnce(`class_mission_${missionId}`, 3, async () => {
    await countClassAi('missions', { classId: found.id, centreId: found.get('centreId') });
    const concept = course.get('concepts').find(({ id }) => id === mission.get('conceptId'))
      ?? { name: mission.get('conceptName'), description: '' };
    const [written] = await writeMissions(generate, {
      concept,
      pages,
      count: 1,
      types: [mission.get('type')],
      difficulty: mission.get('difficulty'),
      language: mission.get('textLanguage'),
      known: course.get('misconceptions'),
      avoid: [mission.get('title')],
      code: found.get('language'),
    });
    if (!written) throw new Error('No usable mission was generated');
    await replaceContent(uid, missionId, () => written);
    return true;
  });
  if (!isDone) throw refuse('busy', 'This mission is already being written');
}

/**
 * Changes what a mission asks, its key and the copies of all students, in one
 * transaction. Refused as soon as one student has started, because their
 * answers belong to the old text. The first student who opens it sets
 * "started", and only then reads it, so a start and a change cannot cross.
 */
async function replaceContent(uid, missionId, makeContent) {
  const db = getFirestore();
  await db.runTransaction(async (t) => {
    const mission = await requireMission(t, uid, missionId);
    if (mission.get('started')) throw refuse('missionStarted', 'A student has started this mission');
    if (mission.get('status') === 'withdrawn') throw refuse('missionWithdrawn', 'This mission was withdrawn');
    const key = await t.get(keyDoc(db, missionId));
    const texts = await t.get(courseTextDoc(db, mission.get('courseId')));
    const course = await t.get(db.doc(`class_courses/${mission.get('courseId')}`));
    const copies = await t.get(assignmentsOf(db, missionId));
    const content = makeContent(mission, key, texts.get('pages') ?? []);
    if (!content) throw refuse('invalidMission', 'This mission could not be graded');

    const list = [...(course.get('misconceptions') ?? key.get('misconceptions').filter(({ id }) => id))];
    const linked = linkMistakes(content.key, list);
    t.set(key.ref, { classId: mission.get('classId'), ...linked });
    t.update(mission.ref, { ...content.mission, unverified: linked.unverified });
    copies.forEach((doc) => t.update(doc.ref, content.mission));
    if (course.exists) t.update(course.ref, { misconceptions: list });
  });
}

/** Stores a mission as the teacher edited it. Its type stays. */
export async function saveClassMission(uid, args) {
  const missionId = idArg(args.missionId, 'missionId');
  const given = args.fields ?? {};
  if (JSON.stringify(given).length > 40_000) throw new HttpsError('invalid-argument', 'The mission is too long');
  await replaceContent(uid, missionId, (mission, key, pages) => toClassMission({
    ...given, type: mission.get('type'), passage: key.get('passage'),
  }, pages));
}

/** The answers of a session's missions, for the teacher or a centre admin. */
export async function getClassMissionKeys(uid, args) {
  const db = getFirestore();
  const sessionId = idArg(args.sessionId, 'sessionId');
  return db.runTransaction(async (t) => {
    const classId = (await t.get(db.doc(`class_sessions/${sessionId}`))).get('classId');
    if (!classId) throw refuse('notAllowed', 'No such session', 'permission-denied');
    await requireClassReader(t, uid, classId);
    const missions = await t.get(db.collection('class_missions').where('sessionId', '==', sessionId).select());
    if (missions.empty) return { keys: {} };
    const keys = await t.getAll(...missions.docs.map((doc) => keyDoc(db, doc.id)));
    return { keys: Object.fromEntries(keys.filter((doc) => doc.exists).map((doc) => [doc.id, doc.data()])) };
  });
}

export async function deleteClassMission(uid, args) {
  const db = getFirestore();
  const missionId = idArg(args.missionId, 'missionId');
  await db.runTransaction(async (t) => {
    const mission = await requireMission(t, uid, missionId);
    if (!isDraft(mission)) throw refuse('notADraft', 'Withdraw a published mission instead');
    t.delete(mission.ref);
    t.delete(keyDoc(db, missionId));
  });
}

// ------------------------------------------------------------ publication

/**
 * The moment of a local date and time, such as 2027-01-10T18:00, in a time
 * zone. Sessions and due dates follow the clock of the centre.
 */
export function zonedTime(local, timeZone) {
  if (typeof local !== 'string' || !/^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(local) || Number.isNaN(Date.parse(`${local}Z`))) {
    throw new HttpsError('invalid-argument', 'Bad date');
  }
  const wanted = Date.parse(`${local}Z`);
  const format = new Intl.DateTimeFormat('en-GB', {
    timeZone, hourCycle: 'h23', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit',
  });
  const shown = (time) => {
    const part = Object.fromEntries(format.formatToParts(time).map(({ type, value }) => [type, value]));
    return Date.parse(`${part.year}-${part.month}-${part.day}T${part.hour}:${part.minute}Z`);
  };
  let time = wanted;
  // Twice, because the first guess can be on the other side of a clock change.
  for (let i = 0; i < 2; i++) time += wanted - shown(time);
  return time;
}

/** A student's copy of a mission. It holds nothing of the key. */
export const newAssignment = (mission, uid, publishedAt) => ({
  missionId: mission.id,
  uid,
  ...Object.fromEntries(['classId', 'sessionId', 'conceptId', 'conceptName', 'title', 'description', 'type',
    'difficulty', 'points', 'initialCode', 'options', 'hintCount', 'dueAt'].map((name) => [name, mission.get(name)])),
  publishedAt,
  assignedAt: FieldValue.serverTimestamp(),
  // Hidden from teachers once the student leaves the class.
  hidden: false,
  withdrawn: false,
  startedAt: null,
  attempts: 0,
  attemptIds: [],
  failed: 0,
  firstTry: false,
  triesToSolve: null,
  mistakes: {},
  hintsUsed: 0,
  tutorUsed: false,
  solvedAt: null,
  gaveUpAt: null,
  xpGiven: 0,
});

/** Reads who gets the mission, and returns the function that publishes it. */
async function planPublication(t, mission, changes) {
  const db = getFirestore();
  const members = await t.get(db.collection('class_members')
    .where('classId', '==', mission.get('classId')).where('status', '==', 'active'));
  const targets = 'targets' in changes ? changes.targets : mission.get('targets');
  const dueAt = 'dueAt' in changes ? changes.dueAt : mission.get('dueAt');
  const students = members.docs.map((doc) => doc.get('uid')).filter((uid) => !targets || targets.includes(uid));
  return () => {
    const publishedAt = FieldValue.serverTimestamp();
    t.update(mission.ref, { ...changes, status: 'published', publishedAt, publishAt: null });
    students.forEach((uid) => t.create(
      db.doc(`class_assignments/${mission.id}_${uid}`), { ...newAssignment(mission, uid, publishedAt), dueAt },
    ));
  };
}

/**
 * Publishes drafts, now or at [publishAt], for the whole class or for the
 * students in [targets]. Missions that are published already are skipped.
 */
export async function publishClassMissions(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const missionIds = idsArg(args.missionIds, 100, 'missionIds');
  const targets = args.targets ? idsArg(args.targets, 500, 'targets') : null;
  const plan = await db.runTransaction(async (t) => {
    const found = await requireOpenClass(t, uid, classId);
    const zone = (await t.get(db.doc(`centres/${found.get('centreId')}`))).get('timeZone');
    const time = (value) => (value ? zonedTime(value, zone) : null);
    return { publishAt: time(args.publishAt), dueAt: time(args.dueAt) };
  });
  const isLater = plan.publishAt !== null && plan.publishAt > Date.now();
  if (plan.dueAt !== null && plan.dueAt <= (isLater ? plan.publishAt : Date.now())) {
    throw refuse('dueTooEarly', 'The due date is before the publication');
  }
  const changes = { targets, dueAt: plan.dueAt && Timestamp.fromMillis(plan.dueAt) };

  const published = [];
  for (const missionId of missionIds) {
    await db.runTransaction(async (t) => {
      const mission = await requireMission(t, uid, missionId);
      if (mission.get('classId') !== classId) throw refuse('notAllowed', 'No such mission', 'permission-denied');
      if (!isDraft(mission)) return false;
      if (targets) {
        const members = await t.getAll(...targets.map((id) => db.doc(`class_members/${classId}_${id}`)));
        if (members.some((doc) => doc.get('status') !== 'active')) {
          throw refuse('studentLeft', 'A chosen student is not in the class any more');
        }
      }
      if (isLater) {
        t.update(mission.ref, { ...changes, status: 'scheduled', publishAt: Timestamp.fromMillis(plan.publishAt) });
      } else {
        (await planPublication(t, mission, changes))();
      }
      return true;
    }).then((isNew) => { if (isNew) published.push(missionId); });
  }
  if (!isLater) await notifyPublished(published);
  return { published: published.length };
}

/** Publishes the missions whose time has come. */
export async function publishDueMissions(now = Date.now()) {
  const db = getFirestore();
  const due = await db.collection('class_missions').where('status', '==', 'scheduled')
    .where('publishAt', '<=', Timestamp.fromMillis(now)).get();
  const published = [];
  for (const { ref } of due.docs) {
    try {
      const isNew = await db.runTransaction(async (t) => {
        const mission = await t.get(ref);
        if (mission.get('status') !== 'scheduled' || mission.get('publishAt').toMillis() > now) return false;
        const found = await t.get(db.doc(`classes/${mission.get('classId')}`));
        const centre = found.get('centreId') && await t.get(db.doc(`centres/${found.get('centreId')}`));
        // Waits until the class is open again.
        if (!found.exists || found.get('archived') || centre?.get('status') !== 'approved') return false;
        (await planPublication(t, mission, {}))();
        return true;
      });
      if (isNew) published.push(ref.id);
    } catch (error) {
      logger.error(`Publishing ${ref.id} failed`, error);
    }
  }
  await notifyPublished(published);
  return published.length;
}

/** Takes a published mission back. It no longer counts anywhere. */
export async function withdrawClassMission(uid, args) {
  const db = getFirestore();
  const missionId = idArg(args.missionId, 'missionId');
  await db.runTransaction(async (t) => {
    const mission = await requireMission(t, uid, missionId);
    if (mission.get('status') !== 'published') throw refuse('notPublished', 'This mission is not published');
    const copies = await t.get(assignmentsOf(db, missionId));
    t.update(mission.ref, { status: 'withdrawn' });
    copies.forEach((doc) => t.update(doc.ref, { withdrawn: true }));
    // Only those who answered or gave up have results.
    removeFromStats(t, mission.get('sessionId'), missionId, copies.docs
      .filter((doc) => doc.get('attempts') > 0 || doc.get('gaveUpAt')).map((doc) => doc.get('uid')));
  });
}

/** Makes a draft with the same content, to publish a corrected version. */
export async function copyClassMission(uid, args) {
  const db = getFirestore();
  const missionId = idArg(args.missionId, 'missionId');
  const ref = db.collection('class_missions').doc();
  await db.runTransaction(async (t) => {
    const mission = await requireMission(t, uid, missionId);
    const key = await t.get(keyDoc(db, missionId));
    t.create(ref, {
      ...mission.data(),
      status: 'draft',
      started: false,
      targets: null,
      publishAt: null,
      publishedAt: null,
      dueAt: null,
      reminded: false,
      replaces: missionId,
      createdAt: FieldValue.serverTimestamp(),
    });
    t.create(keyDoc(db, ref.id), key.data());
  });
  return { missionId: ref.id };
}

// --------------------------------------------------------------- students

/** A student's attempts and statistics in a class. */
async function resultsOf(t, classId, uid) {
  const db = getFirestore();
  const tables = await Promise.all(['class_attempts', 'class_stats'].map((table) => t.get(
    db.collection(table).where('classId', '==', classId).where('uid', '==', uid),
  )));
  return tables.flatMap((rows) => rows.docs);
}

/** Reads a student's work, and returns the function that hides it from teachers. */
export async function planHiding(t, classId, uid) {
  const own = await t.get(getFirestore().collection('class_assignments')
    .where('classId', '==', classId).where('uid', '==', uid));
  const results = await resultsOf(t, classId, uid);
  return () => [...own.docs, ...results].forEach((doc) => t.update(doc.ref, { hidden: true }));
}

/**
 * Reads what a joining student needs, and returns the function that gives
 * them the missions published for the whole class, and never targeted ones.
 * Someone who comes back keeps their earlier copies, which are shown again.
 */
export async function planAssignments(t, classId, uid) {
  const db = getFirestore();
  const [missions, own, results] = await Promise.all([
    t.get(db.collection('class_missions').where('classId', '==', classId).where('status', '==', 'published')),
    t.get(db.collection('class_assignments').where('classId', '==', classId).where('uid', '==', uid)),
    resultsOf(t, classId, uid),
  ]);
  const has = new Set(own.docs.map((doc) => doc.get('missionId')));
  return () => {
    [...own.docs, ...results].forEach((doc) => t.update(doc.ref, { hidden: false }));
    missions.docs.filter((mission) => mission.get('targets') === null && !has.has(mission.id))
      .forEach((mission) => t.create(
        // Its own publication date: it says that they joined later.
        db.doc(`class_assignments/${mission.id}_${uid}`), newAssignment(mission, uid, mission.get('publishedAt')),
      ));
  };
}
