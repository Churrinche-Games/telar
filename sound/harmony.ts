/** [bar, pulse, note, length in pulses] */
export type Tune = [bar: number, pulse: number, midi: number, length: number][]

/** A natural minor, the same notes as C major. */
export const A_MINOR = [9, 11, 0, 2, 4, 5, 7]

/** Five strings, the lowest first. */
export const Am = [45, 52, 57, 60, 64]
export const C = [48, 55, 60, 64, 67]
export const G = [43, 55, 59, 62, 67]
export const F = [41, 53, 57, 60, 65]
export const Em = [40, 52, 55, 59, 64]
export const E7 = [40, 52, 56, 62, 64]
/** Only A and E: the baguala's third comes from the quena. */
export const OPEN = [45, 52, 57, 64, 69]

/** The second voice of a duet: a third below, or a fourth when only that one is in the chord. */
export function under(midi: number, chord: number[], scale: number[]): number {
  const below: number[] = []
  for (let m = midi - 1; below.length < 3; m--) if (scale.includes(m % 12)) below.push(m)
  const [, third, fourth] = below
  const belongs = (m: number) => chord.some((c) => c % 12 === m % 12)
  return !belongs(third) && belongs(fourth) ? fourth : third
}
