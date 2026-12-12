import { missionSchema, toMissionFields } from './missions.js';

const text = (description) => ({ type: 'string', description });

export const learningPathSchema = {
  type: 'object',
  properties: {
    level: { type: 'string', enum: ['Beginner', 'Intermediate', 'Advanced'] },
    milestones: {
      type: 'array',
      minItems: 3,
      maxItems: 5,
      description: 'Steps of the path, in learning order',
      items: {
        type: 'object',
        properties: {
          title: text('Short title'),
          description: text('One sentence'),
          icon: text('One emoji'),
          concepts: {
            type: 'array',
            minItems: 2,
            maxItems: 3,
            description: 'Concepts of this milestone, in learning order',
            items: {
              type: 'object',
              properties: {
                name: text('Unique name of the concept'),
                description: text('Two or three sentences explaining the concept'),
                category: text('For example Variables, Functions or OOP'),
                difficulty: { type: 'integer', minimum: 1, maximum: 5 },
                estimatedHours: { type: 'integer', minimum: 1, maximum: 20 },
                icon: text('One emoji'),
                prerequisites: {
                  type: 'array',
                  items: { type: 'string' },
                  description: 'Names of earlier concepts to learn first',
                },
                missions: { type: 'array', minItems: 3, maxItems: 3, items: missionSchema },
              },
              required: ['name', 'description', 'category', 'difficulty', 'estimatedHours',
                'icon', 'prerequisites', 'missions'],
            },
          },
        },
        required: ['title', 'description', 'icon', 'concepts'],
      },
    },
  },
  required: ['level', 'milestones'],
};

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
          difficulty: c.difficulty,
          estimatedHours: c.estimatedHours,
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
