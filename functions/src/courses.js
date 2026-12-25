import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions/v2';
import { HttpsError } from 'firebase-functions/v2/https';
import { idArg, nameArg, randomCode, refuse, requireOpenClass } from './centres.js';
import { countClassAi, MAX_FILE_MB } from './class_limits.js';
import { normalize } from './class_mission_fields.js';
import { extractPages, hasSignature, PDF, PPTX } from './extract.js';
import { runOnce } from './limits.js';
import { data, TEACHER } from './prompts.js';

/*
 * class_courses/{id}       an uploaded course: its concepts, and the list of
 *                          mistakes that all its missions share
 * class_course_texts/{id}  its text by page, only read here
 *
 * status: queued -> reading -> analysing -> ready, or failed with an error.
 * The file is at courses/{centreId}/{uid}/{courseId} in Storage.
 */

const HOUR = 3600 * 1000;
/** Longer than processCourse can run: after this it must have crashed. */
const STALE_MINUTES = 10;
const MAX_CONCEPTS = 20;

const courseDoc = (db, id) => db.doc(`class_courses/${id}`);
export const courseTextDoc = (db, id) => db.doc(`class_course_texts/${id}`);

/** The course, when the user may change it. */
export async function requireCourse(t, uid, courseId) {
  const course = await t.get(courseDoc(getFirestore(), courseId));
  if (!course.exists) throw refuse('notAllowed', 'No such course', 'permission-denied');
  await requireOpenClass(t, uid, course.get('classId'));
  return course;
}

/** Registers an uploaded file as a course of the class, and queues it. */
export async function addCourse(uid, args) {
  const db = getFirestore();
  const classId = idArg(args.classId, 'classId');
  const courseId = idArg(args.courseId, 'courseId');
  const title = nameArg(args.title, 'title', 120);
  const centreId = await db.runTransaction(async (t) =>
    (await requireOpenClass(t, uid, classId)).get('centreId'));

  const file = getStorage().bucket().file(`courses/${centreId}/${uid}/${courseId}`);
  if (!(await file.exists())[0]) throw refuse('noFile', 'The file did not arrive');
  const [{ size, contentType, md5Hash }] = await file.getMetadata();
  const isRightKind = [PDF, PPTX].includes(contentType) && Number(size) <= MAX_FILE_MB * 1024 * 1024
    && hasSignature((await file.download({ start: 0, end: 1023 }))[0], contentType);
  if (!isRightKind) {
    await file.delete({ ignoreNotFound: true });
    throw refuse('badFile', `Choose a PDF or PPTX file of at most ${MAX_FILE_MB} MB`);
  }

  return db.runTransaction(async (t) => {
    await requireOpenClass(t, uid, classId);
    const course = await t.get(courseDoc(db, courseId));
    if (course.exists) {
      if (course.get('classId') !== classId) throw new HttpsError('invalid-argument', 'Bad courseId');
      return { courseId };
    }
    t.create(course.ref, {
      classId,
      title,
      type: contentType === PDF ? 'pdf' : 'pptx',
      filePath: file.name,
      fileHash: md5Hash,
      uploadedBy: uid,
      status: 'queued',
      error: null,
      isCut: false,
      concepts: [],
      misconceptions: [],
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    return { courseId };
  });
}

/** Queues a course again after a failure or a crash. */
export async function retryCourse(uid, args) {
  const courseId = idArg(args.courseId, 'courseId');
  await getFirestore().runTransaction(async (t) => {
    const course = await requireCourse(t, uid, courseId);
    const isStale = course.get('updatedAt').toMillis() < Date.now() - STALE_MINUTES * 60_000;
    if (course.get('status') === 'ready' || !(course.get('status') === 'failed' || isStale)) return;
    if (!course.get('filePath')) throw refuse('courseFileGone', 'The file of this course was deleted');
    t.update(course.ref, { status: 'queued', error: null, updatedAt: FieldValue.serverTimestamp() });
  });
}

const text = (description) => ({ type: 'string', description });
const outlineSchema = {
  type: 'object',
  properties: {
    concepts: {
      type: 'array',
      description: '3 to 12 concepts that the course teaches, in its order',
      items: {
        type: 'object',
        properties: {
          name: text('Short, unique name'),
          description: text('One or two sentences on what the course says about it'),
          pages: { type: 'array', items: { type: 'integer' }, description: 'Numbers of the pages about it' },
          misconceptions: {
            type: 'array',
            items: { type: 'string' },
            description: '2 to 5 typical mistakes of students, in a few words each, such as "confuses = and =="',
          },
        },
        required: ['name', 'description', 'pages', 'misconceptions'],
      },
    },
  },
  required: ['concepts'],
};

const tidy = (value, max) => (typeof value === 'string' ? value.trim().replaceAll(/\s+/g, ' ').slice(0, max) : '');

/** The concepts to store, and one list of mistakes for the whole course. */
export function toOutline(generated, pageCount) {
  const concepts = [];
  const misconceptions = [];
  for (const item of generated.concepts ?? []) {
    const name = tidy(item.name, 80);
    if (!name || concepts.length === MAX_CONCEPTS
      || concepts.some((concept) => normalize(concept.name) === normalize(name))) continue;
    concepts.push({
      id: `c${concepts.length + 1}`,
      name,
      description: tidy(item.description, 500),
      pages: [...new Set(item.pages ?? [])].filter((n) => Number.isInteger(n) && n >= 1 && n <= pageCount),
    });
    for (const label of item.misconceptions ?? []) addMisconception(misconceptions, label);
  }
  return { concepts, misconceptions };
}

/**
 * The id of a mistake in the course's list, which gets it when it is new.
 * Missions share these ids, so the same mistake is counted together.
 */
export function addMisconception(list, label) {
  const given = tidy(label, 120);
  if (!given) return null;
  const known = list.find((item) => normalize(item.label) === normalize(given));
  if (known) return known;
  const added = { id: `m${list.length + 1}`, label: given };
  list.push(added);
  return added;
}

/** Reads a queued course and finds its concepts. Runs in the background. */
export async function processCourse(courseId, generate) {
  await runOnce(`course_${courseId}`, STALE_MINUTES, async () => {
    const db = getFirestore();
    const ref = courseDoc(db, courseId);
    // The trigger may deliver the same event twice: only one finds it queued.
    const course = await db.runTransaction(async (t) => {
      const found = await t.get(ref);
      if (found.get('status') !== 'queued') return null;
      t.update(ref, { status: 'reading', updatedAt: FieldValue.serverTimestamp() });
      return found.data();
    });
    if (!course) return;
    const update = (fields) => ref.update({ ...fields, updatedAt: FieldValue.serverTimestamp() });
    try {
      await analyse(db, ref, course, update, generate);
    } catch (error) {
      const reason = error.details?.reason ?? error.reason;
      if (!reason) logger.error(`Course ${courseId} failed`, error);
      // The teacher may have deleted it in the meantime.
      await update({ status: 'failed', error: reason ?? 'failed' })
        .catch((e) => logger.warn(`Course ${courseId} is gone`, e));
    }
  });
}

async function analyse(db, ref, course, update, generate) {
  // The same file in another class of this teacher needs no new analysis.
  const same = (await db.collection('class_courses').where('uploadedBy', '==', course.uploadedBy)
    .where('fileHash', '==', course.fileHash).where('status', '==', 'ready').limit(1).get()).docs[0];
  const known = same && await courseTextDoc(db, same.id).get();
  if (known?.exists) {
    const batch = db.batch();
    batch.set(courseTextDoc(db, ref.id), { classId: course.classId, pages: known.get('pages') });
    batch.update(ref, {
      status: 'ready',
      concepts: same.get('concepts'),
      misconceptions: same.get('misconceptions'),
      isCut: same.get('isCut'),
      updatedAt: FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return;
  }

  // A second try after the AI failed does not read the file again.
  let pages = (await courseTextDoc(db, ref.id).get()).get('pages');
  if (!pages) {
    const [bytes] = await getStorage().bucket().file(course.filePath).download();
    const type = course.type === 'pdf' ? PDF : PPTX;
    const extracted = await extractPages(bytes, type);
    pages = extracted.pages;
    const batch = db.batch();
    batch.update(ref, { isCut: extracted.isCut, pageCount: pages.length });
    batch.set(courseTextDoc(db, ref.id), { classId: course.classId, pages });
    await batch.commit();
  }
  await update({ status: 'analysing' });

  const centreId = (await db.doc(`classes/${course.classId}`).get()).get('centreId');
  await countClassAi('course', { classId: course.classId, centreId });
  const outline = toOutline(await generate({
    instructions: `${TEACHER}
Find the concepts that a course for a programming class teaches. Only use what
is in the course, and write in the language of the course.`,
    prompt: `Course, with the number of each page:
${data(pages.map((page, i) => `[Page ${i + 1}]\n${page}`).join('\n\n'))}`,
    schema: outlineSchema,
  }), pages.length);
  if (outline.concepts.length === 0) throw Object.assign(new Error('No concept'), { reason: 'noConcepts' });
  await update({ status: 'ready', ...outline });
}

/** Stores the concepts as the teacher corrected them. */
export async function saveConcepts(uid, args) {
  const courseId = idArg(args.courseId, 'courseId');
  if (!Array.isArray(args.concepts) || args.concepts.length === 0 || args.concepts.length > MAX_CONCEPTS) {
    throw new HttpsError('invalid-argument', 'Bad concepts');
  }
  const given = args.concepts.map((concept) => ({
    id: concept?.id,
    name: nameArg(concept?.name, 'name', 80),
    description: tidy(concept?.description, 500),
  }));
  if (new Set(given.map(({ name }) => normalize(name))).size < given.length) {
    throw refuse('sameConcept', 'Two concepts have the same name');
  }
  await getFirestore().runTransaction(async (t) => {
    const course = await requireCourse(t, uid, courseId);
    if (course.get('status') !== 'ready') throw refuse('courseNotReady', 'The course is not ready');
    const before = new Map(course.get('concepts').map((concept) => [concept.id, concept]));
    t.update(course.ref, {
      concepts: given.map(({ id, name, description }) => {
        const known = before.get(id);
        before.delete(id); // An id is used once.
        return { id: known?.id ?? `c_${randomCode(8)}`, name, description, pages: known?.pages ?? [] };
      }),
    });
  });
}

/** Deletes a course with its file. Missions made from it stay. */
export async function deleteCourse(uid, args) {
  const db = getFirestore();
  const courseId = idArg(args.courseId, 'courseId');
  const filePath = await db.runTransaction(async (t) => {
    const course = await requireCourse(t, uid, courseId);
    t.delete(course.ref);
    t.delete(courseTextDoc(db, courseId));
    return course.get('filePath');
  });
  await deleteFile(filePath);
}

export const deleteFile = async (path) => {
  if (path) await getStorage().bucket().file(path).delete({ ignoreNotFound: true });
};

/**
 * Deletes the files and texts a user uploaded, when their account goes. The
 * concepts stay with the class, for the teacher who takes it over.
 */
export async function deleteUploads(uid) {
  const db = getFirestore();
  const courses = await db.collection('class_courses').where('uploadedBy', '==', uid).get();
  await Promise.all(courses.docs.map(async (doc) => {
    await deleteFile(doc.get('filePath'));
    const batch = db.batch();
    batch.delete(courseTextDoc(db, doc.id));
    batch.update(doc.ref, { uploadedBy: '', filePath: null });
    await batch.commit();
  }));
}

/** Deletes files that did not become a course within a day. */
export async function deleteStrayFiles(now = Date.now()) {
  const db = getFirestore();
  const [files] = await getStorage().bucket().getFiles({ prefix: 'courses/' });
  const old = files.filter(({ metadata }) => Date.parse(metadata.timeCreated) < now - 24 * HOUR);
  let deleted = 0;
  for (const file of old) {
    const course = await courseDoc(db, file.name.split('/').pop()).get();
    if (course.get('filePath') === file.name) continue;
    await file.delete({ ignoreNotFound: true });
    deleted++;
  }
  return deleted;
}
