/** Missions as the app grades them; see lib/features/missions in the app. */

const TYPES = ['debug', 'complete', 'test', 'singleChoice', 'multipleChoice', 'ordering'];

const text = (description) => ({ type: 'string', description });
const texts = (description) => ({ type: 'array', items: { type: 'string' }, description });

export const missionSchema = {
  type: 'object',
  properties: {
    title: text('Short title'),
    description: text('What the learner has to do, in plain text'),
    type: { type: 'string', enum: TYPES },
    difficulty: { type: 'integer', minimum: 1, maximum: 5 },
    initialCode: text('Starting code for debug, complete and test missions, otherwise empty'),
    expectedOutput: text('For test missions: exactly what initialCode prints. Otherwise empty'),
    options: texts('For choice missions: 3 to 5 distinct options. Otherwise empty'),
    correctOptions: texts('For choice missions: the correct options, copied exactly. Otherwise empty'),
    orderedItems: texts('For ordering missions: 3 to 7 distinct items in the correct order. Otherwise empty'),
  },
  required: ['title', 'description', 'type', 'difficulty', 'initialCode', 'expectedOutput',
    'options', 'correctOptions', 'orderedItems'],
};

export const missionRules = `
Mission types:
- debug: initialCode contains a bug the learner must fix.
- complete: initialCode is missing a part, marked with a comment, that the learner must write.
- test: the learner reads initialCode and types what it prints. The output must be short, on one line, and deterministic.
- singleChoice: exactly one of the options is correct. No option may contain the text of the correct one.
- multipleChoice: one or more options are correct. Options must not contain commas.
- ordering: the learner puts shuffled items (code lines or steps) in order. Only one order may be correct.
Never reveal the answer in the title, the description or code comments.`;

const isText = (value) => typeof value === 'string' && value.trim() !== '';
const isDistinct = (list) => new Set(list).size === list.length;

/**
 * Converts a generated mission to the fields stored in Firestore, or returns
 * null when the app could not show it or grade it fairly.
 */
export function toMissionFields(generated) {
  const { title, description, type } = generated;
  if (!isText(title) || !isText(description) || !TYPES.includes(type)) return null;
  const clean = (list) => (list ?? []).filter(isText).map((item) => item.trim());

  let solution = null;
  let options = [];
  let correctOrder = [];
  const initialCode = isText(generated.initialCode) ? generated.initialCode : '';

  switch (type) {
    case 'debug':
    case 'complete':
      // Graded by the AI.
      if (!initialCode) return null;
      break;
    case 'test':
      solution = generated.expectedOutput?.trim().replaceAll(/\s*\n\s*/g, ' ');
      if (!initialCode || !solution) return null;
      break;
    case 'singleChoice': {
      options = clean(generated.options);
      const correct = clean(generated.correctOptions);
      if (correct.length !== 1) return null;
      [solution] = correct;
      // The app accepts any option that contains the solution's text.
      const accepted = options.filter((option) => option.includes(solution));
      if (options.length < 2 || accepted.length !== 1 || accepted[0] !== solution) return null;
      break;
    }
    case 'multipleChoice': {
      options = clean(generated.options);
      const correct = clean(generated.correctOptions);
      // The app stores the correct options separated by commas.
      if (options.length < 2 || correct.length === 0 || !isDistinct(correct)) return null;
      if (options.some((option) => option.includes(','))) return null;
      if (!correct.every((option) => options.includes(option))) return null;
      solution = correct.join(',');
      break;
    }
    case 'ordering':
      correctOrder = clean(generated.orderedItems);
      options = correctOrder;
      if (correctOrder.length < 2) return null;
      break;
  }
  // The app identifies options by their text.
  if (!isDistinct(options)) return null;

  const difficulty = Math.min(5, Math.max(1, Math.round(generated.difficulty) || 1));
  return {
    title: title.trim(),
    description: description.trim(),
    type,
    difficulty,
    points: difficulty * 20,
    initialCode,
    solution,
    options,
    correctOrder,
    isCompleted: false,
    Surrendered: false,
    nbFailed: 0,
    aiPointsUsed: 0,
    conversation: [],
    rate: 0,
  };
}
