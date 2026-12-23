import { effect } from 'payada'

// The hands at the loom: a real shuttle, wood and wool.

/** One cell woven: the comb beats the thread down. Heard hundreds of times, so it's short and quiet. */
const weave = effect({
  name: 'weave',
  about: 'Weaving a cell with a tap',
  takes: 6,
  level: -11,
  seconds: 0.28,
  send: 0.08,
  make({ layer, random }) {
    const force = 1.2 * random.gauss()
    layer('loom', { as: 'shuttle', at: 0, gain: -3 + force, shift: 2 + 0.6 * random.gauss(), seconds: 0.12, release: 0.05 })
    layer('wood-knock', { as: 'comb', at: 0.045 + 0.006 * random.next(), gain: -3 + force, shift: 1 + 0.5 * random.gauss(), cut: 4500, seconds: 0.1, release: 0.05 })
  },
})

/** The same while dragging: only the thread and a touch of wood. */
const soft = effect({
  name: 'weave_soft',
  about: 'Each cell while dragging the finger',
  takes: 6,
  level: -16,
  seconds: 0.2,
  send: 0.06,
  make({ layer, random }) {
    layer('loom', { as: 'shuttle', at: 0, gain: -2 + random.gauss(), shift: 4 + 0.8 * random.gauss(), seconds: 0.08, release: 0.04 })
    layer('wood-knock', { as: 'comb', at: 0.02, gain: -9 + random.gauss(), shift: 4 + 0.6 * random.gauss(), seconds: 0.05, release: 0.03 })
  },
})

/** A cell crossed out: two quick, dull strokes, like chalk on wood. */
const out = effect({
  name: 'rule_out',
  about: 'Crossing a cell out',
  takes: 4,
  level: -14,
  seconds: 0.25,
  send: 0.05,
  make({ layer, random }) {
    for (const [i, at] of [0, 0.07].entries()) layer('card-slide', { as: 'strokes', at, gain: -2 * i + 0.8 * random.gauss(), shift: 4 - 3 * i + 0.5 * random.gauss(), seconds: 0.055, release: 0.025, pan: i ? 0.12 : -0.12 })
    layer('wood-knock', { as: 'wood', at: 0.002, gain: -9, shift: -4 + 0.4 * random.gauss(), cut: 1800, seconds: 0.05, release: 0.03 })
  },
})

/** A cell emptied: the thread is pulled out. */
const erase = effect({
  name: 'erase',
  about: 'Emptying a cell',
  takes: 2,
  level: -14,
  seconds: 0.28,
  send: 0.08,
  make({ layer, random }) {
    layer('dry-grass', { as: 'wool', at: 0, gain: -2, shift: 5 + 0.5 * random.gauss(), thin: 900, attack: 0.012, seconds: 0.12, release: 0.05 })
    layer('claves', { as: 'click', at: 0.09, gain: -13, shift: -9, cut: 3500, seconds: 0.04, release: 0.03 })
  },
})

/** Undo: the comb again, backwards and lighter. */
const undo = effect({
  name: 'undo',
  about: 'Taking the last move back',
  level: -12,
  seconds: 0.32,
  send: 0.08,
  make({ layer }) {
    layer('wood-knock', { as: 'comb', at: 0, gain: -6, shift: 5, seconds: 0.06, release: 0.03 })
    layer('loom', { as: 'shuttle', at: 0.05, gain: -2, shift: -2, seconds: 0.14, release: 0.06 })
  },
})

/** A row or column finished: a firm beat of the comb and a guitar note. The game plays line_1 at the start of
 *  a panel and line_10 near its end, each higher than the last. */
const line = effect({
  name: 'line',
  about: 'A row or column finished; they climb as the panel gets done',
  takes: 10,
  level: -7,
  seconds: 1,
  send: 0.28,
  make({ take, layer, note, random }) {
    layer('loom', { as: 'shuttle', at: 0, gain: -5, shift: 0.5 * random.gauss(), seconds: 0.14, release: 0.05 })
    layer('wood-knock', { as: 'comb', at: 0.05, gain: -3, shift: -3 + 0.4 * random.gauss(), seconds: 0.14, release: 0.06 })
    // No C: they go with every part of the music.
    note('guitar', [52, 57, 62, 64, 67, 69, 74, 76, 79, 81][take - 1], { as: 'guitar', at: 0.055, gain: -1, touch: 0.5, seconds: 0.75, release: 0.2, pan: take % 2 ? -0.15 : 0.15 })
  },
})

export default [weave, soft, out, erase, undo, line]
