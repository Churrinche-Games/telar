# Telar, playable version: implementation plan

**Goal:** the whole game playable, with plain shapes and no sound: 12 weavings (77 panels), the lesson, hints, saves, both languages.

**Architecture:** pure rules (`src/engine`, `src/play`); pictures as text files built into one JSON; pages and the store adapted from Acequias (copied, not shared). Everything drawn goes through `src/board/drawings.gd`, so the final art replaces one file.

**Spec:** [2026-12-23-telar-design.md](../specs/2026-12-23-telar-design.md)

- [x] Twelve pictures; a test goes through every panel (no guessing, four numbers at most, two empty lines at most, none repeated or mirrored).
- [x] Lines as bits: every placement, what is always true, which numbers are settled.
- [x] Playing: tap, drag along one line, crosses of finished lines worked out (never stored), undo per stroke, hints with a reason, saves.
- [x] The first weaving's lesson as steps that follow what the player does.
- [x] Loom, panel, unrolling cloth, settings, keyboard, Android Back.
- [ ] Juan plays it: is the lesson clear without help? Are the 10×10 cells large enough on a real phone?

**Review focus:** a drag never changes cells with the other mark; a win is saved before its colours; a broken save opens clean; numbers never look at the solution (only hints do).
