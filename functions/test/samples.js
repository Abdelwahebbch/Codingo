// Small real course files for the tests.
import { strToU8, zipSync } from 'fflate';

export const COURSE = [
  'Loops repeat work. A for loop runs its body once for every item of a list. The function range(3) gives the numbers 0, 1 and 2, and never the number 3 itself.',
  'Lists keep items in order. The first item has the index 0. Asking for an index that is too large raises an IndexError, which stops the program at once.',
];

/** A PDF with one line of text per sentence. */
export function makePdf(pages) {
  const objects = ['<< /Type /Catalog /Pages 2 0 R >>', '', '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>'];
  const kids = pages.map((page) => {
    const lines = page.split('. ').map((line) => `(${line.replaceAll(/[()\\]/g, '\\$&')}. ) Tj 0 -16 Td`).join('\n');
    const stream = `BT /F1 10 Tf 40 760 Td\n${lines}\nET`;
    objects.push(`<< /Length ${stream.length} >>\nstream\n${stream}\nendstream`);
    objects.push(`<< /Type /Page /Parent 2 0 R /MediaBox [0 0 900 800] /Resources << /Font << /F1 3 0 R >> >> /Contents ${objects.length} 0 R >>`);
    return `${objects.length} 0 R`;
  });
  objects[1] = `<< /Type /Pages /Kids [${kids.join(' ')}] /Count ${pages.length} >>`;
  let file = '%PDF-1.4\n';
  const offsets = objects.map((object, i) => {
    const offset = file.length;
    file += `${i + 1} 0 obj\n${object}\nendobj\n`;
    return offset;
  });
  const start = file.length;
  file += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n${offsets.map((n) => `${String(n).padStart(10, '0')} 00000 n \n`).join('')}`
    + `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${start}\n%%EOF`;
  return Buffer.from(file, 'latin1');
}

const escape = (text) => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;');

export const makePptx = (slides) => Buffer.from(zipSync({
  'ppt/presentation.xml': strToU8('<p/>'),
  ...Object.fromEntries(slides.map((slide, i) => [`ppt/slides/slide${i + 1}.xml`, strToU8(
    `<p:sld>${slide.split('. ').map((line) => `<a:p><a:r><a:t>${escape(line)}</a:t></a:r></a:p>`).join('')}</p:sld>`,
  )])),
}));
