// Writes the game's drawings into src/art: node tools/art/build.mjs [llama|loom ...]. ART_OUT: another folder.
import { mkdirSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { Drawing, FULL } from "../../addons/churrinche_kit/art/engraving.mjs";
import { llama } from "./llama.mjs";
import { beam } from "./loom.mjs";

const out = process.env.ART_OUT ?? fileURLToPath(new URL("../../src/art", import.meta.url));
mkdirSync(out, { recursive: true });
const LINE = "#4a3b2e", WOOL = "#6a4326";
const save = (name, svg) => writeFileSync(`${out}/${name}.svg`, svg);
const GROUPS = {
  llama() {
    const whole = new Drawing(FULL);
    llama(whole, WOOL);
    save("llama", whole.toSvg("0 0 226 204"));
  },
  loom() {
    save("beam", beam(FULL, LINE));
  },
};
for (const name of process.argv.length > 2 ? process.argv.slice(2) : Object.keys(GROUPS)) GROUPS[name]();
