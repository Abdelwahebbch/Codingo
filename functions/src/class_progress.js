/*
 * What the attempts of a student say, as pure functions. The report of the
 * website shows these numbers, so each of them can be checked by hand.
 */

/** The verdict that counts: a teacher may have corrected the AI. */
export const verdictOf = (attempt) => attempt.teacherVerdict ?? attempt.correct;

/**
 * A student's progress on one mission, always worked out again from all of
 * its [attempts], in order. An attempt that arrives twice changes nothing.
 */
export function progressOf(attempts, gaveUpAt = null) {
  const inOrder = [...attempts].sort((a, b) => a.number - b.number);
  const success = inOrder.findIndex(verdictOf);
  const tried = success < 0 ? inOrder : inOrder.slice(0, success + 1);
  const mistakes = {};
  for (const attempt of inOrder.filter((one) => !verdictOf(one))) {
    for (const { id, label } of attempt.mistakes ?? []) mistakes[id] = label;
  }
  // The answer was on screen before the first attempt.
  const sawAnswer = gaveUpAt !== null && inOrder[0]?.createdAt.toMillis() >= gaveUpAt.toMillis();
  return {
    attempts: inOrder.length,
    failed: inOrder.filter((one) => !verdictOf(one)).length,
    solvedAt: success < 0 ? null : inOrder[success].createdAt,
    firstTry: success === 0 && !sawAnswer,
    triesToSolve: success < 0 ? null : tried.length,
    mistakes,
  };
}

/** The part of an assignment that the statistics of the session need. */
export const toStatsEntry = ({
  conceptId, conceptName, attempts, failed, solvedAt, firstTry, gaveUpAt, mistakes,
}) => ({
  conceptId, conceptName, attempts, failed, solved: solvedAt !== null, firstTry, gaveUp: gaveUpAt !== null, mistakes,
});

/** Totals by mission, from the rows of all students of a session. */
export function totalsOf(rows) {
  const missions = {};
  for (const row of rows) {
    for (const [id, entry] of Object.entries(row.missions ?? {})) {
      // Opened, but neither answered nor given up: it says nothing yet.
      if (entry.attempts === 0 && !entry.gaveUp) continue;
      const total = missions[id] ??= {
        conceptId: entry.conceptId, conceptName: entry.conceptName, tried: 0, solved: 0, firstTry: 0, gaveUp: 0,
        attempts: 0, mistakes: {},
      };
      total.tried++;
      total.attempts += entry.attempts;
      if (entry.solved) total.solved++;
      if (entry.firstTry) total.firstTry++;
      if (entry.gaveUp) total.gaveUp++;
      for (const [mistake, label] of Object.entries(entry.mistakes ?? {})) {
        total.mistakes[mistake] = { label, students: (total.mistakes[mistake]?.students ?? 0) + 1 };
      }
    }
  }
  return missions;
}

const oneLine = (text) => text.trim().replaceAll(/\s+/g, ' ');

/** Grades an answer without the AI, or returns null when it needs a review. */
export function gradeLocally(type, key, answer) {
  switch (type) {
    case 'singleChoice':
      return answer === key.solution;
    case 'multipleChoice':
      return Array.isArray(answer) && new Set(answer).size === answer.length
        && answer.length === key.correctOptions.length
        && answer.every((option) => key.correctOptions.includes(option));
    case 'ordering':
      return Array.isArray(answer) && answer.length === key.correctOrder.length
        && answer.every((item, i) => item === key.correctOrder[i]);
    case 'test':
      return typeof answer === 'string' && oneLine(answer) === oneLine(key.solution);
    default:
      return null;
  }
}

/** The mistakes behind the wrong options that were chosen. */
export function mistakesIn(key, answer) {
  const chosen = Array.isArray(answer) ? answer : [answer];
  const found = key.misconceptions.filter(({ id, option }) => id && chosen.includes(option));
  return [...new Map(found.map(({ id, label }) => [id, { id, label }])).values()];
}
