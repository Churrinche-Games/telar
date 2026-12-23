import { effect } from 'payada'

/** A hint: a soft question on two strings. */
const hint = effect({
  name: 'hint',
  about: 'Asking for a hint',
  level: -7,
  seconds: 1.3,
  send: 0.4,
  make({ note }) {
    note('guitar', 64, { at: 0, gain: -2, touch: 0.32, pan: -0.1 })
    note('guitar', 69, { at: 0.13, gain: -1, touch: 0.32, pan: 0 })
    note('guitar', 74, { at: 0.26, gain: 0, touch: 0.34, pan: 0.1 })
  },
})

/** A panel finished: the shuttle flies across four times, from side to side, while the colours come. */
const shuttle = effect({
  name: 'shuttle',
  about: 'A panel finished: it takes its colours',
  level: -5,
  seconds: 1.3,
  send: 0.25,
  make({ layer, note, random }) {
    for (let i = 0; i < 4; i++) {
      const at = 0.25 * i
      const side = i % 2 ? 0.45 : -0.45
      layer('loom', { as: 'shuttle', at, gain: -4 + 0.6 * i, shift: 1 + 0.7 * i + 0.3 * random.gauss(), seconds: 0.2, release: 0.07, pan: side })
      layer('wood-knock', { as: 'comb', at: at + 0.13, gain: -8 + 0.6 * i, shift: 0.7 * i, seconds: 0.09, release: 0.04, pan: -side })
      note('guitar', [57, 64, 69, 72][i], { as: 'guitar', at: at + 0.01, gain: -5 + 0.5 * i, touch: 0.5, seconds: 0.45, release: 0.12, pan: -side / 2 })
    }
  },
})

/** Right after: guitar and quena close together. */
const win = effect({
  name: 'win',
  about: 'A panel finished: the end, with its sheet',
  level: -2,
  seconds: 2,
  send: 0.4,
  make({ note, hit }) {
    for (const [i, midi] of [45, 52, 57, 60, 64, 69].entries()) note('guitar', midi, { as: 'chord', at: 0.018 * i, gain: -6, touch: 0.58, pan: 0.25 })
    note('quena', 76, { at: 0, gain: -12, touch: 0.5, seconds: 0.22, release: 0.05 })
    note('quena', 81, { at: 0.2, gain: -11, touch: 0.55, seconds: 1.2, release: 0.25 })
    hit('leguero', 'skin', { as: 'bombo', at: 0, gain: -6 })
  },
})

/** The whole cloth unrolls, three seconds: wood turning, wool falling, and the huayno's tune arriving with
 *  its last row. */
const unroll = effect({
  name: 'unroll',
  about: 'The last panel: the whole cloth unrolls',
  level: -1,
  seconds: 5.2,
  send: 0.4,
  make({ layer, note, hit, random }) {
    // The roll turns slowly, then quickly, then slowly.
    let at = 0
    for (let i = 0; at < 2.85; i++) {
      const speed = Math.sin((Math.PI * Math.min(at, 2.85)) / 2.9)
      layer('wood-knock', { as: 'roll', at, gain: -13 + 3 * speed + random.gauss(), shift: -7 + 2 * speed + 0.5 * random.gauss(), cut: 2200, seconds: 0.08, release: 0.04, pan: i % 2 ? 0.3 : -0.3 })
      if (i % 2 === 0) layer('dry-grass', { as: 'wool', at: at + 0.03, gain: -14 + 3 * speed, shift: 1 + random.gauss(), attack: 0.02, seconds: 0.16, release: 0.07, pan: 0.25 * random.gauss() })
      at += 0.26 - 0.13 * speed
    }
    const tune: [number, number, number][] = [[0.15, 69, 60], [0.53, 72, 64], [0.91, 74, 65], [1.29, 76, 67], [1.67, 79, 71], [2.05, 81, 72], [2.43, 79, 71], [2.62, 81, 74], [3, 84, 76]]
    for (const [i, [when, high, low]] of tune.entries()) {
      note('guitar', high, { as: 'first guitar', at: when + 0.004 * random.gauss(), gain: -5 + 0.35 * i, touch: 0.5 + 0.02 * i, pan: -0.15 })
      note('guitar', low, { as: 'second guitar', at: when + 0.007, gain: -8 + 0.35 * i, touch: 0.45, pan: 0.3 })
    }
    for (const [when, midi] of [[0.15, 45], [1.67, 43], [3, 48]] as const) note('guitar', midi, { as: 'low string', at: when, gain: -6, touch: 0.55, pan: -0.3 })
    for (const [i, midi] of [48, 55, 60, 64, 67, 72].entries()) note('guitar', midi, { as: 'chord', at: 3 + 0.02 * i, gain: -5, touch: 0.62, pan: 0.3 })
    note('quena', 79, { at: 2.43, gain: -12, touch: 0.5, seconds: 0.5, release: 0.08 })
    note('quena', 84, { at: 3, gain: -10, touch: 0.6, seconds: 1.5, release: 0.35 })
    for (const [when, gain] of [[1.67, -11], [2.43, -9], [3, -3]]) hit('leguero', 'skin', { as: 'bombo', at: when, gain })
  },
})

export default [hint, shuttle, win, unroll]
