import { type Tune, A_MINOR, Am, C, E7, Em, F, G, OPEN, under } from '../harmony.ts'
import { song } from 'payada'

// A slow huayno in A minor, 40 bars in five parts, for thinking at the loom. One guitar tells the tune; the
// quena takes it, with a second guitar and a soft bombo; two guitars sing another one in thirds, in C; then
// almost everything stops: the quena calls with a baguala's three notes (A, C sharp, E) over a slow drum, and
// a guitar answers; last, quena and guitar play the first tune together, and it starts again.
//
// Eight pulses a bar. The huayno's step is long, short-short: pulses 0, 2, 3 and 4, 6, 7.

const TOLD = [Am, Am, C, G, C, C, Em, Am]
const DUET = [F, C, G, Am, F, C, E7, Am]
const CHORDS = [...TOLD, ...TOLD, ...DUET, ...Array(8).fill(OPEN), ...TOLD]
const [SUNG, IN_THIRDS, CALLS, TOGETHER] = [8, 16, 24, 32]

const TUNE: Tune = [
  [0, 0, 76, 4], [0, 4, 79, 2], [0, 6, 76, 2], [1, 0, 74, 2], [1, 2, 72, 2], [1, 4, 69, 4],
  [2, 0, 72, 4], [2, 4, 74, 2], [2, 6, 76, 2], [3, 0, 79, 3], [3, 3, 76, 1], [3, 4, 74, 4],
  [4, 0, 76, 4], [4, 4, 79, 2], [4, 6, 81, 2], [5, 0, 79, 2], [5, 2, 76, 2], [5, 4, 72, 4],
  [6, 0, 74, 2], [6, 2, 72, 1], [6, 3, 74, 1], [6, 4, 76, 2], [6, 6, 67, 2], [7, 0, 69, 6],
]
const THIRDS: Tune = [
  [0, 0, 81, 3], [0, 3, 79, 1], [0, 4, 77, 4], [1, 0, 79, 3], [1, 3, 76, 1], [1, 4, 72, 4],
  [2, 0, 74, 2], [2, 2, 76, 2], [2, 4, 79, 2], [2, 6, 74, 2], [3, 0, 72, 2], [3, 2, 71, 2], [3, 4, 69, 4],
  [4, 0, 77, 2], [4, 2, 81, 2], [4, 4, 84, 2], [4, 6, 81, 2], [5, 0, 79, 2], [5, 2, 76, 2], [5, 4, 79, 4],
  [6, 0, 76, 2], [6, 2, 74, 2], [6, 4, 71, 2], [6, 6, 68, 2], [7, 0, 69, 6],
]
const CALL: Tune = [
  [0, 0, 69, 2], [0, 2, 73, 2], [0, 4, 76, 4], [1, 0, 76, 5], [2, 0, 81, 4], [2, 4, 76, 2], [2, 6, 73, 2], [3, 0, 76, 5],
  [4, 0, 76, 2], [4, 2, 81, 6], [5, 0, 76, 2], [5, 2, 73, 5], [6, 0, 69, 2], [6, 2, 73, 2], [6, 4, 69, 4], [7, 0, 69, 5],
]
const ANSWER: Tune = [
  [1, 4, 57, 1], [1, 5, 61, 1], [1, 6, 64, 1], [1, 7, 69, 1], [3, 4, 69, 1], [3, 5, 64, 1], [3, 6, 61, 1], [3, 7, 57, 1],
  [5, 5, 61, 1], [5, 6, 64, 1], [5, 7, 61, 1], [7, 4, 57, 1], [7, 5, 60, 1], [7, 6, 62, 1], [7, 7, 64, 1],
]
/** The accompaniment's right hand: [pulse, string, touch]. */
const PICKED = [[0, 0, 0.5], [2, 3, 0.32], [2, 4, 0.3], [3, 2, 0.24], [4, 1, 0.42], [6, 3, 0.32], [6, 4, 0.3], [7, 2, 0.24]]

const inPart = (tune: Tune, from: number, bar: number) => tune.filter(([at]) => at === bar - from)

export default song({
  name: 'huayno',
  about: 'While weaving',
  pulse: 0.195,
  pulses: 8,
  bars: CHORDS.length,
  instruments: {
    first: { use: 'guitar', level: -1, pan: -0.08 },
    second: { use: 'guitar', level: -4, pan: 0.32 },
    picked: { use: 'guitar', level: -4.5, pan: -0.36 },
    quena: { use: 'quena', level: -10, send: 0.4 },
    bass: { use: 'bass', level: -5 },
    skin: { use: 'leguero', level: -7 },
    rim: { use: 'leguero', level: -13 },
  },
  play({ first, second, picked, quena, bass, skin, rim }) {
    CHORDS.forEach((chord, bar) => {
      const alone = bar < SUNG
      const thirds = bar >= IN_THIRDS && bar < CALLS
      const calls = bar >= CALLS && bar < TOGETHER
      const together = bar >= TOGETHER

      for (const [, pulse, midi] of [...inPart(TUNE, 0, bar), ...inPart(THIRDS, IN_THIRDS, bar)]) first.note({ bar, pulse, midi, string: 6, touch: pulse % 4 === 0 ? 0.6 : 0.46 })
      for (const [, pulse, midi] of inPart(THIRDS, IN_THIRDS, bar)) second.note({ bar, pulse, midi: under(midi, chord, A_MINOR), string: 6, touch: pulse % 4 === 0 ? 0.52 : 0.4, nudge: 0.006 })
      for (const [, pulse, midi] of inPart(TUNE, TOGETHER, bar)) second.note({ bar, pulse, midi: under(midi, chord, A_MINOR), string: 6, touch: pulse % 4 === 0 ? 0.5 : 0.38, nudge: 0.006 })
      for (const [, pulse, midi, length] of [...inPart(TUNE, SUNG, bar), ...inPart(TUNE, TOGETHER, bar)]) quena.note({ bar, pulse, midi, length: length * 0.94, touch: 0.5 })
      for (const [, pulse, midi, length] of inPart(CALL, CALLS, bar)) quena.note({ bar, pulse, midi, length: length * 0.96, touch: 0.42 })
      for (const [, pulse, midi] of inPart(ANSWER, CALLS, bar)) first.note({ bar, pulse, midi, string: pulse % 2 ? 6 : 5, touch: 0.44 })

      if (calls) {
        // One slow strum a bar, and the drum like a walking heart.
        for (let voice = 0; voice < 4; voice++) picked.note({ bar, pulse: 0, midi: chord[voice], string: voice, touch: 0.36, nudge: 0.035 * voice })
        skin.hit({ bar, pulse: 0, hit: 'skin', touch: 0.62 })
        skin.hit({ bar, pulse: 4, hit: 'skin', touch: 0.4 })
      } else {
        for (const [pulse, voice, touch] of PICKED) {
          if (alone && pulse % 4 > 2) continue // the tune begins with more air around it
          picked.note({ bar, pulse, midi: chord[voice], string: voice, touch: touch * (alone ? 0.8 : 1), nudge: voice === 4 ? 0.006 : 0 })
        }
      }
      if (!alone && !calls) {
        const root = chord[0] > 43 ? chord[0] - 12 : chord[0]
        bass.note({ bar, pulse: 0, midi: root, string: 0, touch: 0.6, length: 3.8 })
        bass.note({ bar, pulse: 4, midi: root + (root > 35 ? -5 : 7), string: 0, touch: 0.44, length: 3.6 })
      }
      if ((bar >= SUNG && bar < IN_THIRDS) || together) {
        skin.hit({ bar, pulse: 0, hit: 'skin', touch: 0.6 })
        for (const pulse of [2, 3, 6, 7]) rim.hit({ bar, pulse, hit: 'rim', touch: pulse % 4 === 2 ? 0.4 : 0.28 })
        skin.hit({ bar, pulse: 4, hit: 'skin', touch: 0.38 })
      } else if (thirds && bar % 2 === 0) skin.hit({ bar, pulse: 0, hit: 'skin', touch: 0.42 })
    })
  },
})
