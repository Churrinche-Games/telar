// The loom's beam, by eye. (The threads are shaded in the game: src/board/drawings.gd.)
import { Drawing } from "../../addons/churrinche_kit/art/engraving.mjs";

const PI = Math.PI;
/** 640 x 48. The ends (60 each) keep their shape when the game stretches it. */
export function beam(level, ink) {
  const dr = new Drawing(level);
  const body = "M14,8L626,8L626,40L14,40Z";
  dr.path(body, { fill: "#d9b98c" });
  const grain = { circles: [320, -9000], r0: 9000, r1: 9060, a0: 0.4 * PI, a1: 0.6 * PI, sp: 3.6 };
  dr.engrave(body, ink, (x, y) => 0.12 + 0.75 * Math.max(0, (y - 22) / 18) ** 1.4 + 0.16 * Math.sin(x * 0.02 + y * 0.6), grain);
  dr.outline(body, ink, 2.6);
  for (const x of [4, 610]) { // the end caps
    const at = [[4, 2], [22, 2], [26, 6], [26, 42], [22, 46], [4, 46], [0, 42], [0, 6]];
    const cap = `M${at.map(([a, b]) => `${x + a},${b}`).join("L")}Z`;
    dr.path(cap, { fill: "#c79a63" });
    dr.engrave(cap, ink, (_, y) => 0.15 + 0.8 * Math.max(0, (y - 20) / 24), grain);
    dr.outline(cap, ink, 2.6);
  }
  return dr.toSvg("0 0 640 48");
}
