// A stand-in for the Gemini API when running the app against the emulators.
// It answers every request with data matching the requested JSON schema.
import { createServer } from 'node:http';

const mission = (i) => [
  { type: 'singleChoice', options: ['right', 'wrong'], correctOptions: ['right'] },
  { type: 'ordering', orderedItems: ['first', 'second', 'third'] },
  { type: 'debug', initialCode: 'print("helo")' },
  { type: 'test', initialCode: 'print(1 + 1)', expectedOutput: '2' },
  { type: 'multipleChoice', options: ['a', 'b', 'c'], correctOptions: ['a', 'b'] },
  { type: 'complete', initialCode: 'def f():\n    # write this part\n    pass' },
][i % 6];

/** What a mission of a class has besides, see src/class_mission_fields.js. */
const forClass = ({ options = [], correctOptions = [], type }, prompt) => ({
  sampleSolution: ['debug', 'complete'].includes(type) ? 'def f():\n    return "hello"' : '',
  hints: ['Read the question once more.', 'Think of the example of the lesson.'],
  explanation: 'The course shows this with an example.',
  // A real sentence of the course, so that the check of the passage passes.
  passage: prompt.match(/\[Page \d+\]\s+([^.\n]{20,}\.)/)?.[1] ?? '',
  wrongOptions: options.filter((option) => !correctOptions.includes(option))
    .map((option) => ({ option, misconception: 'reads too fast' })),
});

const PORT = Number(process.env.FAKE_GEMINI_PORT ?? 9090);

let counter = 0;

function fill(schema, name, prompt) {
  if (schema.properties?.correctOptions) {
    let i = counter++;
    while (!schema.properties.type.enum.includes(mission(i).type)) i++;
    return {
      title: `Mission ${i}`, description: 'Do it', difficulty: 2, initialCode: '',
      expectedOutput: '', options: [], correctOptions: [], orderedItems: [], ...mission(i),
      ...(schema.properties.wrongOptions && forClass(mission(i), prompt)),
    };
  }
  switch (schema.type) {
    case 'object':
      return Object.fromEntries(Object.entries(schema.properties).map(([k, v]) => [k, fill(v, k, prompt)]));
    case 'array':
      return Array.from({ length: schema.minItems ?? (name === 'milestones' ? 3 : name === 'concepts' ? 2 : 0) }, () => fill(schema.items, name, prompt));
    case 'integer': return schema.minimum ?? 1;
    case 'boolean': return true;
    default: return schema.enum?.[0] ?? `${name} ${counter++}`;
  }
}

createServer(async (request, response) => {
  let body = '';
  for await (const chunk of request) body += chunk;
  const { contents, generationConfig: { responseJsonSchema: schema } } = JSON.parse(body);
  const prompt = contents[0].parts[0].text;
  response.setHeader('content-type', 'application/json');
  response.end(JSON.stringify({
    candidates: [{
      content: { role: 'model', parts: [{ text: JSON.stringify(fill(schema, 'text', prompt)) }] },
      finishReason: 'STOP',
    }],
  }));
}).listen(PORT, () => console.log(`Fake Gemini on http://127.0.0.1:${PORT}`));
