import { randomInt } from 'node:crypto';
import { missionRules, missionSchema, toMissionFields } from './missions.js';

export const MISSION_TYPES = missionSchema.properties.type.enum;

const text = (description) => ({ type: 'string', description });

/** A mission of a class: the usual fields, and what the report needs. */
export const classMissionSchema = (types) => ({
  type: 'object',
  properties: {
    ...missionSchema.properties,
    type: { type: 'string', enum: types },
    sampleSolution: text('For debug and complete missions: the whole corrected program. Otherwise empty'),
    hints: {
      type: 'array', minItems: 2, maxItems: 3, items: { type: 'string' },
      description: 'From vague to precise. No hint gives the answer',
    },
    explanation: text('Why the answer is correct, in two or three sentences'),
    passage: text('One or two sentences copied word for word from the course, which teach what is needed'),
    wrongOptions: {
      type: 'array',
      description: 'For choice missions: every wrong option with the mistake behind it. Otherwise empty',
      items: {
        type: 'object',
        properties: {
          option: text('The wrong option, copied exactly'),
          misconception: text('The mistake that leads to it, in a few words, such as "confuses = and =="'),
        },
        required: ['option', 'misconception'],
      },
    },
  },
  required: [...missionSchema.required, 'sampleSolution', 'hints', 'explanation', 'passage', 'wrongOptions'],
});

export const classMissionRules = `${missionRules}
- Every wrong option of a choice mission shows one mistake that students really make. Use a label of the given list
  of known mistakes word for word when it fits, and write a new one only when none does.
- Write code comments and identifiers so that they do not reveal the answer.`;

/** Text for comparisons: case, spaces, line breaks and typography ignored. */
export const normalize = (value) => value.normalize('NFKC').toLowerCase()
  .replaceAll(/[\u2018\u2019]/g, "'").replaceAll(/[\u201c\u201d]/g, '"').replaceAll(/\s+/g, ' ').trim();

const clean = (value, max = 2000) => (typeof value === 'string' ? value.trim().slice(0, max) : '');

export function shuffle(items) {
  const result = [...items];
  for (let i = result.length - 1; i > 0; i--) {
    const j = randomInt(i + 1);
    [result[i], result[j]] = [result[j], result[i]];
  }
  return result;
}

/** Shuffled, but never into the correct order. */
function mixUp(items) {
  let result;
  do result = shuffle(items); while (result.every((item, i) => item === items[i]));
  return result;
}

/** Whether a hint contains the answer. Short answers are in many sentences. */
const reveals = (hint, answers) => answers
  .some((answer) => normalize(answer).length > 3 && normalize(hint).includes(normalize(answer)));

/**
 * Checks a mission that the AI or a teacher wrote. Returns null when it could
 * not be shown or graded fairly, and otherwise two parts: [mission], which
 * students may see, and [key], which they may not. The wrong options in the
 * key have a label; the caller gives each label its id.
 *
 * [key.unverified] lists what nobody checked: no generated code is run here.
 */
export function toClassMission(generated, pages = []) {
  const fields = toMissionFields({ ...generated, initialCode: clean(generated.initialCode, 10_000) });
  if (!fields || fields.title.length > 200 || fields.description.length > 4000) return null;
  const { title, description, type, difficulty, points, initialCode, solution, correctOrder } = fields;
  const isChoice = type === 'singleChoice' || type === 'multipleChoice';
  const isCode = type === 'debug' || type === 'complete';
  const unverified = [];

  const correctOptions = isChoice
    ? fields.options.filter((option) => (type === 'singleChoice' ? option === solution : solution.split(',').includes(option)))
    : [];
  const wrong = isChoice ? fields.options.filter((option) => !correctOptions.includes(option)) : [];
  // Nothing to choose from.
  if (isChoice && wrong.length === 0) return null;
  const labels = new Map((generated.wrongOptions ?? [])
    .map(({ option, misconception }) => [clean(option), clean(misconception, 120)]));
  const misconceptions = wrong.map((option) => ({ option, label: labels.get(option) ?? '' }));
  if (misconceptions.some(({ label }) => !label)) unverified.push('misconceptions');

  // The same solution as the starting code would be no mission.
  const sampleSolution = isCode ? clean(generated.sampleSolution, 10_000) : '';
  if (isCode && (!sampleSolution || normalize(sampleSolution) === normalize(initialCode))) return null;
  if (isCode) unverified.push('code');
  if (type === 'test') unverified.push('output');

  const answers = isChoice ? correctOptions : type === 'test' ? [solution] : isCode ? [sampleSolution] : [];
  const hints = (generated.hints ?? []).map((hint) => clean(hint, 500))
    .filter((hint) => hint && !reveals(hint, answers)).slice(0, 3);
  const explanation = clean(generated.explanation);
  if (hints.length === 0 || !explanation) unverified.push('help');

  const passage = clean(generated.passage, 1000);
  const page = passage.length < 10 ? -1 : pages.findIndex((text) => normalize(text).includes(normalize(passage)));
  if (page < 0) unverified.push('passage');

  return {
    mission: {
      title,
      description,
      type,
      difficulty,
      points,
      initialCode,
      // Never in the order of the solution, or with the right option first.
      options: type === 'ordering' ? mixUp(correctOrder) : shuffle(fields.options),
      hintCount: hints.length,
    },
    key: {
      solution, correctOptions, correctOrder, sampleSolution, hints, explanation, misconceptions, passage,
      passagePage: page < 0 ? null : page + 1, unverified,
    },
  };
}
