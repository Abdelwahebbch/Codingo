import assert from 'node:assert/strict';
import { test } from 'node:test';
import { toClassMission } from '../src/class_mission_fields.js';
import { zonedTime } from '../src/class_missions.js';
import { addMisconception, toOutline } from '../src/courses.js';
import { extractPages, hasSignature, PDF, PPTX } from '../src/extract.js';
import { COURSE, makePdf, makePptx } from './samples.js';

const base = {
  title: 'T', description: 'D', difficulty: 2, initialCode: '', expectedOutput: '', options: [], correctOptions: [],
  orderedItems: [], sampleSolution: '', hints: ['Look at the start', 'Count again'], explanation: 'Because',
  passage: 'The function range(3) gives\nthe numbers 0, 1 and 2', wrongOptions: [],
};
const single = {
  ...base, type: 'singleChoice', options: ['0 to 2', '0 to 3', '1 to 3'], correctOptions: ['0 to 2'],
  wrongOptions: [{ option: '0 to 3', misconception: 'includes the end' }, { option: '1 to 3', misconception: 'starts at 1' }],
};
const debug = { ...base, type: 'debug', initialCode: 'print(1', sampleSolution: 'print(1)' };

test('splits a mission into what students see and the key', () => {
  const { mission, key } = toClassMission(single, COURSE);
  assert.deepEqual([...mission.options].sort(), ['0 to 2', '0 to 3', '1 to 3']);
  assert.deepEqual(Object.keys(mission).sort(), ['description', 'difficulty', 'hintCount', 'initialCode', 'options',
    'points', 'title', 'type']);
  assert.deepEqual(key.misconceptions.map(({ label }) => label), ['includes the end', 'starts at 1']);
  assert.deepEqual([key.passagePage, key.unverified], [1, []]);
});

test('the order of an ordering mission does not show the solution', () => {
  const items = ['a', 'b', 'c'];
  for (let i = 0; i < 30; i++) {
    const { mission, key } = toClassMission({ ...base, type: 'ordering', orderedItems: items }, COURSE);
    assert.notDeepEqual(mission.options, items);
    assert.deepEqual([...mission.options].sort(), items);
    assert.deepEqual(key.correctOrder, items);
  }
});

test('refuses missions that cannot be graded fairly', () => {
  for (const broken of [
    { ...single, correctOptions: ['0 to 2', '0 to 3'] }, // Two answers to a single choice.
    { ...single, correctOptions: ['9'] },
    { ...single, type: 'multipleChoice', correctOptions: single.options }, // Nothing wrong to choose.
    { ...base, type: 'ordering', orderedItems: ['a', 'a'] },
    { ...debug, sampleSolution: '' },
    { ...debug, sampleSolution: ' print(1 ' }, // The starting code.
    { ...single, title: 'x'.repeat(201) },
  ]) assert.equal(toClassMission(broken, COURSE), null);
});

test('marks what could not be checked, and drops hints with the answer', () => {
  assert.deepEqual(toClassMission(debug, COURSE).key.unverified, ['code']);
  assert.deepEqual(toClassMission({ ...single, passage: 'This is not in the course' }, COURSE).key.unverified, ['passage']);
  assert.deepEqual(toClassMission({ ...single, wrongOptions: [] }, COURSE).key.unverified, ['misconceptions']);
  const { key, mission } = toClassMission({ ...single, hints: ['It is 0 to 2', 'Think'] }, COURSE);
  assert.deepEqual([key.hints, mission.hintCount], [['Think'], 1]);
});

test('reads PDF and PPTX, and refuses files without text', async () => {
  const pdf = await extractPages(makePdf(COURSE), PDF);
  assert.equal(pdf.pages.length, 2);
  assert.match(pdf.pages[0].replaceAll(/\s+/g, ' '), /range\(3\) gives the numbers 0, 1 and 2/);
  // More than nine slides: the order is not that of the names.
  const slides = Array.from({ length: 11 }, (_, i) => `Slide ${i + 1} & a < b. ${COURSE[0]}`);
  const pptx = await extractPages(makePptx(slides), PPTX);
  assert.deepEqual(pptx.pages.map((page) => page.split('\n')[0]), slides.map((_, i) => `Slide ${i + 1} & a < b`));

  await assert.rejects(extractPages(makePdf(['']), PDF), { reason: 'noText' });
  await assert.rejects(extractPages(makePptx(['Hi']), PPTX), { reason: 'noText' });
  await assert.rejects(extractPages(Buffer.from('%PDF-nonsense'), PDF), { reason: 'unreadable' });
  await assert.rejects(extractPages(Buffer.from('PK\x03\x04nonsense'), PPTX), { reason: 'unreadable' });
  assert.ok(hasSignature(makePdf(COURSE), PDF) && hasSignature(makePptx(COURSE), PPTX));
  assert.ok(!hasSignature(makePdf(COURSE), PPTX) && !hasSignature(Buffer.from('<html>'), PDF));
});

test('a long course is cut', async () => {
  const { pages, isCut } = await extractPages(makePptx(Array.from({ length: 3 }, () => 'word '.repeat(20_000))), PPTX);
  assert.equal(pages.join('').length, 200_000);
  assert.equal(isCut, true);
});

test('a course has one list of mistakes', () => {
  const { concepts, misconceptions } = toOutline({ concepts: [
    { name: ' Loops ', description: 'd', pages: [1, 99], misconceptions: ['Includes the end', 'starts at 1'] },
    { name: 'loops', description: 'again', pages: [], misconceptions: [] },
    { name: 'Lists', description: 'd', pages: [2], misconceptions: ['includes  the END'] },
  ] }, 2);
  assert.deepEqual(concepts.map(({ id, name, pages }) => [id, name, pages]), [['c1', 'Loops', [1]], ['c2', 'Lists', [2]]]);
  assert.deepEqual(misconceptions, [{ id: 'm1', label: 'Includes the end' }, { id: 'm2', label: 'starts at 1' }]);
  assert.equal(addMisconception(misconceptions, 'STARTS at 1').id, 'm2');
  assert.equal(addMisconception(misconceptions, 'new').id, 'm3');
  assert.equal(addMisconception(misconceptions, ' '), null);
});

test('dates follow the clock of the centre', () => {
  const iso = (local, zone) => new Date(zonedTime(local, zone)).toISOString();
  assert.equal(iso('2027-01-10T18:00', 'Africa/Tunis'), '2027-01-10T17:00:00.000Z');
  assert.equal(iso('2027-07-10T18:00', 'Europe/Paris'), '2027-07-10T16:00:00.000Z');
  assert.equal(iso('2027-03-28T03:30', 'Europe/Paris'), '2027-03-28T01:30:00.000Z');
  assert.throws(() => zonedTime('tomorrow', 'Africa/Tunis'));
});
