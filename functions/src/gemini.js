import { GoogleGenAI } from '@google/genai';
import { defineSecret, defineString } from 'firebase-functions/params';

/** Set with `firebase functions:secrets:set GEMINI_API_KEY`. */
export const geminiApiKey = defineSecret('GEMINI_API_KEY');

const model = defineString('GEMINI_MODEL', {
  default: 'gemini-3.5-flash-lite',
  description: 'Gemini model used for tutoring and content generation.',
});

let client;

/**
 * Asks Gemini for an answer matching the JSON [schema] and returns it parsed.
 * Throws when the model returns nothing usable.
 */
export async function generateJson({ instructions, prompt, schema }) {
  client ??= new GoogleGenAI({ apiKey: geminiApiKey.value() });
  const response = await client.models.generateContent({
    model: model.value(),
    contents: prompt,
    config: {
      systemInstruction: instructions,
      responseMimeType: 'application/json',
      responseJsonSchema: schema,
    },
  });
  if (!response.text) {
    const reason = response.candidates?.[0]?.finishReason ?? 'no candidates';
    throw new Error(`Gemini returned no text (${reason})`);
  }
  return JSON.parse(response.text);
}
