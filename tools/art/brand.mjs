// Writes the icon into src/brand: node tools/art/brand.mjs [another folder]
//   icon.svg             the app icon: the first weaving's llama, thread by thread
//   icon-foreground.svg  Android adaptive icon: the llama and its sun
//   icon-background.svg  Android adaptive icon: the bare cloth and its red borders
//   icon-monochrome.svg  Android 13 themed icon: the same picture in one ink (the launcher tints it)
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const out = process.argv[2] ?? fileURLToPath(new URL("../../src/brand", import.meta.url));
mkdirSync(out, { recursive: true });
const all = JSON.parse(readFileSync(new URL("../../src/weavings/weavings.json", import.meta.url), "utf8"));
const llama = all.find((w) => w.id === "llama");
const write = (name, side, body) =>
  writeFileSync(join(out, `${name}.svg`), `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${side} ${side}" width="${side}" height="${side}">\n${body}\n</svg>\n`);
const n = (v) => +v.toFixed(2);

/** The letter in a cell; the borders go on above, below and to the sides, for the edge of any mask. */
const letter = (x, y) => (y <= 0 || y >= 9 ? "b" : x >= 0 && x < 10 ? llama.art[y][x] : ".");
const isBorder = (y) => y <= 0 || y >= 9;

/** One woven cell: the thread's colour, and two threads each way going over and under. */
function cell(x, y, k, ink) {
  const q = k / 2, bar = (a, b, w, h, c, o) => `<rect x="${n(x + a)}" y="${n(y + b)}" width="${n(w)}" height="${n(h)}" fill="${c}" fill-opacity="${o}"/>`;
  let body = `<rect x="${n(x)}" y="${n(y)}" width="${n(k + 0.5)}" height="${n(k + 0.5)}" fill="${ink}"/>`;
  for (const [i, j] of [[0, 0], [1, 1]]) body += bar(i * q, j * q, q, q * 0.18, "#000", 0.26) + bar(i * q, j * q + q * 0.82, q, q * 0.18, "#000", 0.26) + bar(i * q, j * q + q * 0.36, q, q * 0.24, "#fff", 0.16);
  for (const [i, j] of [[1, 0], [0, 1]]) body += bar(i * q, j * q, q, q, "#000", 0.08) + bar(i * q, j * q, q * 0.18, q, "#000", 0.26) + bar(i * q + q * 0.82, j * q, q * 0.18, q, "#000", 0.26);
  return body;
}

/** `cells` across a picture of that side, the llama in the middle. pick(x, y): the colour, or null for none. */
function weave(side, cells, pick, draw = cell) {
  const k = side / cells, from = -(cells - 10) / 2;
  let body = "";
  for (let j = 0; j < cells; j++) for (let i = 0; i < cells; i++) {
    const ink = pick(from + i, from + j);
    if (ink) body += draw(i * k, j * k, k, ink) + "\n";
  }
  return body;
}

const ground = `<rect x="0" y="0" width="100%" height="100%" fill="${llama.inks["."]}"/>\n`;
write("icon", 512, ground + weave(512, 12, (x, y) => llama.inks[letter(x, y)]));
// 432 = 108 dp, 18 cells. Launchers show the middle 72 dp (12 cells) at most, and never less than 66 dp.
write("icon-background", 432, ground + weave(432, 18, (x, y) => llama.inks[isBorder(y) ? "b" : "."]));
const figure = (x, y) => (isBorder(y) || letter(x, y) === "." ? null : llama.inks[letter(x, y)]);
write("icon-foreground", 432, weave(432, 18, figure));
// One ink: the blanket is a gap.
write("icon-monochrome", 432, weave(432, 18, (x, y) => (isBorder(y) || "ac".includes(letter(x, y)) ? "#3b2a20" : null), (x, y, k, ink) => `<rect x="${n(x)}" y="${n(y)}" width="${n(k + 0.5)}" height="${n(k + 0.5)}" fill="${ink}"/>`));
