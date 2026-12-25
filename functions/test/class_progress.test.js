import assert from 'node:assert/strict';
import { test } from 'node:test';
import { gradeLocally, mistakesIn, progressOf, toStatsEntry, totalsOf } from '../src/class_progress.js';

const at = (millis) => ({ toMillis: () => millis });
const attempt = (number, correct, extra) => ({ number, correct, teacherVerdict: null, createdAt: at(number * 10), mistakes: [], ...extra });
const brief = ({ attempts, failed, firstTry, triesToSolve }) => [attempts, failed, firstTry, triesToSolve];

test('progress comes from all attempts, in any order', () => {
  assert.deepEqual(brief(progressOf([])), [0, 0, false, null]);
  assert.deepEqual(brief(progressOf([attempt(1, true)])), [1, 0, true, 1]);
  const late = progressOf([attempt(3, true), attempt(1, false), attempt(2, false)]);
  assert.deepEqual(brief(late), [3, 2, false, 3]);
  assert.equal(late.solvedAt.toMillis(), 30);
});

test('the verdict of the teacher counts', () => {
  const mistakes = [{ id: 'm1', label: 'x' }];
  const fixed = progressOf([attempt(1, false, { teacherVerdict: true, mistakes }), attempt(2, true)]);
  assert.deepEqual([...brief(fixed), fixed.mistakes], [2, 0, true, 1, {}]);
  assert.deepEqual(brief(progressOf([attempt(1, true, { teacherVerdict: false })])), [1, 1, false, null]);
});

test('an answer copied after giving up is no first-try success', () => {
  assert.equal(progressOf([attempt(1, true)], at(5)).firstTry, false);
  assert.equal(progressOf([attempt(1, true)], at(15)).firstTry, true);
});

test('totals count students, not attempts', () => {
  const entry = (attempts, gaveUp, mistakes) => toStatsEntry({
    conceptId: 'c1', conceptName: 'Loops', ...progressOf(attempts), gaveUpAt: gaveUp ? at(1) : null, ...(mistakes && { mistakes }),
  });
  const wrong = { mistakes: [{ id: 'm1', label: 'includes the end' }] };
  const { m } = totalsOf([
    { missions: { m: entry([attempt(1, true)]) } },
    { missions: { m: entry([attempt(1, false, wrong), attempt(2, false, wrong), attempt(3, true)]) } },
    { missions: { m: entry([attempt(1, false, wrong)]) } },
    { missions: { m: entry([], true) } },
    { missions: { m: entry([]) } }, // Only opened.
    {},
  ]);
  assert.deepEqual(m, {
    conceptId: 'c1', conceptName: 'Loops', tried: 4, solved: 2, firstTry: 1, gaveUp: 1, attempts: 5,
    mistakes: { m1: { label: 'includes the end', students: 2 } },
  });
});

test('grades what needs no AI', () => {
  const key = { solution: '0 1  2', correctOptions: ['a', 'b'], correctOrder: ['x', 'y'],
    misconceptions: [{ id: 'm1', label: 'l', option: 'c' }, { id: 'm1', label: 'l', option: 'd' }, { id: null, label: '', option: 'e' }] };
  assert.equal(gradeLocally('test', key, ' 0 1 2\n'), true);
  assert.equal(gradeLocally('test', key, '0 1'), false);
  assert.equal(gradeLocally('singleChoice', key, '0 1  2'), true);
  assert.equal(gradeLocally('multipleChoice', key, ['b', 'a']), true);
  for (const answer of [['a'], ['a', 'a'], ['a', 'b', 'c'], 'a']) assert.equal(gradeLocally('multipleChoice', key, answer), false);
  assert.equal(gradeLocally('ordering', key, ['x', 'y']), true);
  assert.equal(gradeLocally('ordering', key, ['y', 'x']), false);
  assert.equal(gradeLocally('debug', key, 'x'), null);
  assert.deepEqual(mistakesIn(key, ['a', 'c', 'd', 'e']), [{ id: 'm1', label: 'l' }]);
});
