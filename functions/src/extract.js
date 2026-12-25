import { strFromU8, unzipSync } from 'fflate';

export const PDF = 'application/pdf';
export const PPTX = 'application/vnd.openxmlformats-officedocument.presentationml.presentation';

/** Characters of a course that are used. A Firestore row holds 1 MiB. */
export const MAX_CHARS = 200_000;
/** Fewer letters than this is a scan or an empty file. */
const MIN_CHARS = 200;
/** Unpacked size of the slides, against files made to fill the memory. */
const MAX_UNPACKED = 60 * 1024 * 1024;

/** Whether the first bytes are those of the [type], whatever its name says. */
export function hasSignature(bytes, type) {
  if (type === PDF) return Buffer.from(bytes).subarray(0, 1024).includes('%PDF-');
  return type === PPTX && bytes[0] === 0x50 && bytes[1] === 0x4b && bytes[2] === 3 && bytes[3] === 4;
}

const ENTITIES = { lt: '<', gt: '>', quot: '"', apos: "'", amp: '&' };
const unescape = (xml) => xml.replaceAll(/&(?:#x([\da-f]+)|#(\d+)|(\w+));/gi, (all, hex, number, name) => {
  if (name) return ENTITIES[name] ?? all;
  const point = hex ? Number.parseInt(hex, 16) : Number(number);
  return point <= 0x10ffff ? String.fromCodePoint(point) : '';
});

/** The text of each slide, one paragraph per line. */
function readSlides(bytes) {
  let unpacked = 0;
  const files = unzipSync(bytes, {
    filter: ({ name, originalSize }) => {
      if (!/^ppt\/slides\/slide\d+\.xml$/.test(name)) return false;
      unpacked += originalSize;
      if (unpacked > MAX_UNPACKED) throw new Error('The slides are too large');
      return true;
    },
  });
  const number = (name) => Number(name.match(/\d+/)[0]);
  return Object.keys(files).sort((a, b) => number(a) - number(b)).map((name) =>
    strFromU8(files[name]).split('</a:p>')
      .map((paragraph) => [...paragraph.matchAll(/<a:t>([^<]*)<\/a:t>|<a:(?:br|tab)\b/g)]
        .map(([, text]) => (text === undefined ? ' ' : unescape(text))).join(''))
      .filter((line) => line.trim()).join('\n'));
}

async function readPdf(bytes) {
  const { extractText, getDocumentProxy } = await import('unpdf');
  const pdf = await getDocumentProxy(new Uint8Array(bytes));
  return (await extractText(pdf, { mergePages: false })).text;
}

/**
 * Reads the text of a course, by page or slide. Throws an error with the
 * reason "unreadable" or "noText", which the website explains.
 */
export async function extractPages(bytes, type) {
  let pages;
  try {
    pages = type === PDF ? await readPdf(bytes) : readSlides(new Uint8Array(bytes));
  } catch (error) {
    throw Object.assign(new Error('The file could not be read', { cause: error }), { reason: 'unreadable' });
  }
  if ((pages.join('').match(/\p{L}/gu) ?? []).length < MIN_CHARS) {
    throw Object.assign(new Error('The file has no text'), { reason: 'noText' });
  }
  let left = MAX_CHARS;
  const kept = [];
  for (const page of pages) {
    if (left <= 0) break;
    kept.push(page.slice(0, left));
    left -= page.length;
  }
  return { pages: kept, isCut: left < 0 || kept.length < pages.length };
}
