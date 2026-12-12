import assert from 'node:assert/strict';
import { test } from 'node:test';
import { toLearningPathRows } from '../src/learning_path.js';
import { toMissionFields } from '../src/missions.js';

const base = {
  title: 'T', description: 'D', difficulty: 2, initialCode: '', expectedOutput: '',
  options: [], correctOptions: [], orderedItems: [],
};
const single = { ...base, type: 'singleChoice', options: ['a', 'b'], correctOptions: ['b'] };

test('keeps gradable missions', () => {
  assert.equal(toMissionFields(single).solution, 'b');
  assert.equal(toMissionFields(single).points, 40);
  assert.equal(toMissionFields({
    ...base, type: 'multipleChoice', options: ['a', 'b', 'c'], correctOptions: ['a', 'c'],
  }).solution, 'a,c');
  assert.equal(toMissionFields({
    ...base, type: 'test', initialCode: 'print(1)', expectedOutput: '1\n2\n',
  }).solution, '1 2');
  const ordering = toMissionFields({ ...base, type: 'ordering', orderedItems: ['x', 'y'] });
  assert.deepEqual(ordering.options, ['x', 'y']);
  assert.deepEqual(ordering.correctOrder, ['x', 'y']);
});

test('drops missions the app would grade wrongly', () => {
  // A wrong option containing the solution's text would be accepted.
  assert.equal(toMissionFields({ ...single, options: ['b', 'b + 1'] }), null);
  assert.equal(toMissionFields({ ...single, correctOptions: ['z'] }), null);
  assert.equal(toMissionFields({
    ...base, type: 'multipleChoice', options: ['f(a, b)', 'c'], correctOptions: ['c'],
  }), null);
  assert.equal(toMissionFields({ ...base, type: 'ordering', orderedItems: ['x', 'x'] }), null);
  assert.equal(toMissionFields({ ...base, type: 'debug' }), null);
  assert.equal(toMissionFields({ ...base, type: 'test', initialCode: 'f()' }), null);
});

test('splits a learning path into linked rows in learning order', () => {
  const concept = (name, prerequisites = [], missions = [single]) => ({
    name, description: 'D', category: 'C', difficulty: 1, estimatedHours: 2, icon: '🧩',
    prerequisites, missions,
  });
  const rows = toLearningPathRows('u1', 'Dart', {
    level: 'Beginner',
    milestones: [
      { title: 'M1', description: 'D', icon: '🏁', concepts: [concept('A', ['B']), concept('B', ['A'])] },
      { title: 'empty', description: 'D', icon: '🏁', concepts: [concept('X', [], [])] },
      { title: 'M2', description: 'D', icon: '🏁', concepts: [concept('C', ['B', 'unknown'])] },
    ],
  });
  assert.deepEqual(rows.concepts.map((c) => c.id), ['u1_c01', 'u1_c02', 'u1_c03']);
  // Only earlier concepts are prerequisites.
  assert.deepEqual(rows.concepts.map((c) => c.data.prerequisites), [[], ['u1_c01'], ['u1_c02']]);
  assert.deepEqual(rows.milestones.map((m) => [m.id, m.data.order, m.data.conceptIds]),
    [['u1_m01', 1, ['u1_c01', 'u1_c02']], ['u1_m02', 2, ['u1_c03']]]);
  assert.deepEqual(rows.concepts[0].data.relatedMissions, [rows.missions[0].id]);
  assert.equal(rows.missions[0].data.learningPathId, 'u1');
  assert.equal(toLearningPathRows('u1', 'Dart', { level: 'Beginner', milestones: [] }), null);
});
