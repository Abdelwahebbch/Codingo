import { toMissionFields } from './missions.js';

const text = (description) => ({ type: 'string', description });

const MAX_MILESTONES = 5;
const MAX_CONCEPTS = 3;

/**
 * The path without its missions, which are generated concept by concept:
 * Gemini refuses a schema that nests them, and length limits on nested lists.
 */
export const learningPathSchema = {
  type: 'object',
  properties: {
    level: { type: 'string', enum: ['Beginner', 'Intermediate', 'Advanced'] },
    milestones: {
      type: 'array',
      description: `3 to ${MAX_MILESTONES} steps of the path, in learning order`,
      items: {
        type: 'object',
        properties: {
          title: text('Short title'),
          description: text('One sentence'),
          icon: text('One emoji'),
          concepts: {
            type: 'array',
            description: `2 or ${MAX_CONCEPTS} concepts of this milestone, in learning order`,
            items: {
              type: 'object',
              properties: {
                name: text('Unique name of the concept'),
                description: text('Two or three sentences explaining the concept'),
                category: text('For example Variables, Functions or OOP'),
                difficulty: { type: 'integer', description: 'From 1 to 5' },
                estimatedHours: { type: 'integer', description: 'From 1 to 20' },
                icon: text('One emoji'),
                prerequisites: {
                  type: 'array',
                  items: { type: 'string' },
                  description: 'Names of earlier concepts to learn first',
                },
              },
              required: ['name', 'description', 'category', 'difficulty', 'estimatedHours',
                'icon', 'prerequisites'],
            },
          },
        },
        required: ['title', 'description', 'icon', 'concepts'],
      },
    },
  },
  required: ['level', 'milestones'],
};

const clamp = (n, max) => Math.min(max, Math.max(1, Math.round(n) || 1));

/**
 * Adds missions to every concept of a generated outline. [createMissions]
 * gets a concept and returns generated missions; a concept it fails for is
 * left without any, and the failure is passed to [onError].
 */
export async function addMissions(outline, createMissions, onError) {
  const milestones = (outline.milestones ?? []).slice(0, MAX_MILESTONES)
    .map((m) => ({ ...m, concepts: (m.concepts ?? []).slice(0, MAX_CONCEPTS) }));
  await Promise.all(milestones.flatMap((m) => m.concepts).map(async (concept) => {
    try {
      concept.missions = await createMissions(concept);
    } catch (error) {
      onError(error);
    }
  }));
  return { ...outline, milestones };
}

const number = (n) => String(n).padStart(2, '0');

/**
 * Splits a generated learning path into the rows to store. Row ids sort in
 * learning order, because that is the order Firestore returns them in.
 * Returns null when the path has no usable concept.
 */
export function toLearningPathRows(userId, language, generated) {
  const milestones = [];
  const concepts = [];
  const missions = [];
  const idsByName = new Map();

  for (const m of generated.milestones ?? []) {
    const conceptIds = [];
    for (const c of m.concepts ?? []) {
      const conceptId = `${userId}_c${number(concepts.length + 1)}`;
      const own = (c.missions ?? []).map(toMissionFields).filter(Boolean)
        .map((fields, i) => ({
          id: `${conceptId}_${number(i + 1)}`,
          data: { ...fields, learningPathId: userId, conceptId },
        }));
      // A concept without missions could never be completed.
      if (own.length === 0) continue;

      concepts.push({
        id: conceptId,
        data: {
          learningPathId: userId,
          name: c.name,
          description: c.description,
          category: c.category,
          difficulty: clamp(c.difficulty, 5),
          estimatedHours: clamp(c.estimatedHours, 20),
          icon: c.icon,
          // Only concepts that come earlier, so nothing is locked forever.
          prerequisites: (c.prerequisites ?? [])
            .map((name) => idsByName.get(name)).filter(Boolean),
          relatedMissions: own.map((mission) => mission.id),
          isCompleted: false,
          completionPercentage: 0,
          startedAt: null,
          completedAt: null,
        },
      });
      idsByName.set(c.name, conceptId);
      conceptIds.push(conceptId);
      missions.push(...own);
    }
    if (conceptIds.length === 0) continue;

    const order = milestones.length + 1;
    milestones.push({
      id: `${userId}_m${number(order)}`,
      data: {
        learningPathId: userId,
        title: m.title,
        description: m.description,
        icon: m.icon,
        order,
        conceptIds,
        isUnlocked: order === 1,
        isCompleted: false,
        completionPercentage: 0,
        unlockedAt: null,
        completedAt: null,
      },
    });
  }
  if (concepts.length === 0) return null;

  return {
    path: {
      language,
      currentLevel: generated.level,
      totalConceptsCompleted: 0,
      overallProgressPercentage: 0,
      startedAt: null,
      completedAt: null,
    },
    milestones,
    concepts,
    missions,
  };
}
