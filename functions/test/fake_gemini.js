// A stand-in for the Gemini API when running the app against the emulators.
// It answers every request with data matching the requested JSON schema.
import { createServer } from 'node:http';

const mission = (i) => [
  { type: 'singleChoice', options: ['right', 'wrong'], correctOptions: ['right'] },
  { type: 'ordering', orderedItems: ['first', 'second', 'third'] },
  { type: 'debug', initialCode: 'print("helo")' },
  { type: 'test', initialCode: 'print(1 + 1)', expectedOutput: '2' },
  { type: 'multipleChoice', options: ['a', 'b', 'c'], correctOptions: ['a', 'b'] },
][i % 5];

const PORT = Number(process.env.FAKE_GEMINI_PORT ?? 9090);

let counter = 0;

function fill(schema, name) {
  if (schema.properties?.correctOptions) {
    const i = counter++;
    return {
      title: `Mission ${i}`, description: 'Do it', difficulty: 2, initialCode: '',
      expectedOutput: '', options: [], correctOptions: [], orderedItems: [], ...mission(i),
    };
  }
  switch (schema.type) {
    case 'object':
      return Object.fromEntries(Object.entries(schema.properties).map(([k, v]) => [k, fill(v, k)]));
    case 'array':
      return Array.from({ length: schema.minItems ?? (name === 'milestones' ? 3 : name === 'concepts' ? 2 : 0) }, () => fill(schema.items, name));
    case 'integer': return schema.minimum ?? 1;
    case 'boolean': return true;
    default: return schema.enum?.[0] ?? `${name} ${counter++}`;
  }
}

createServer(async (request, response) => {
  let body = '';
  for await (const chunk of request) body += chunk;
  const schema = JSON.parse(body).generationConfig.responseJsonSchema;
  response.setHeader('content-type', 'application/json');
  response.end(JSON.stringify({
    candidates: [{
      content: { role: 'model', parts: [{ text: JSON.stringify(fill(schema, 'text')) }] },
      finishReason: 'STOP',
    }],
  }));
}).listen(PORT, () => console.log(`Fake Gemini on http://127.0.0.1:${PORT}`));
