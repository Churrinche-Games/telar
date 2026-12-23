# Telar

A small, free, open-source, Argentine-themed game by Churrinche Games, made with Godot for Android (Google Play) and the web (itch.io).

**Start here:** read [docs/superpowers/specs/2026-12-23-telar-design.md](docs/superpowers/specs/2026-12-23-telar-design.md), the game's design. The portfolio's design (brand, art direction, release process) is in the kit: `~/src/game-kit/docs/superpowers/specs/2026-11-21-portfolio-design.md`.

## Repo

- Local git only, no remote. Pushing anywhere happens only when Juan says so. The future home is `github.com/churrinche-games/telar` (public).
- Created from Churrinche kit `v0.10.0`. The kit is vendored: `addons/churrinche_kit`, `addons/gut` and the skills listed in `.claude/skills/.kit-skills` are **never edited here**. Fix things in `~/src/game-kit`, tag a kit release, then run `~/src/game-kit/tools/sync-kit.sh <tag> .` here and commit.
- Android package: `com.churrinche.telar`. It is permanent once the game is on Google Play.

## Environment

- Godot 4.7.2 at `/Applications/Godot.app/Contents/MacOS/Godot` (scripts read `$GODOT`).
- gdtoolkit (`gdlint`, `gdformat`), JDK 17 and the Android SDK are installed (see the kit's CLAUDE.md).

## Commands

```sh
tools/check.sh   # everything: import, GUT tests, shell tests, lint, format. Must pass before work is done.
tools/gut.sh tests/play   # only some GUT tests (files or folders), four files at a time
$GODOT --headless --path . -s tools/weavings/build_weavings.gd   # pictures to src/weavings/weavings.json; says which panels need guessing
$GODOT --path . -s tools/shots/screenshots.gd -- <out> es [WxH]   # every screen as PNG (opens a window)
tools/export.sh web|aab|aab-release   # builds into build/; releases go through the kit's publish tool (release-game skill)
```

Once the game has sound (Node 26; see the `game-sound` skill):

```sh
~/src/payada-sound-engine/bin/payada.mjs listen   # hear, balance and approve the sounds
~/src/payada-sound-engine/bin/payada.mjs build    # rebuild them into src/sound
```

GUT exits 0 when a test script fails to parse, so use `tools/check.sh`, not bare GUT, to call something done.

## Architecture

```
project.godot          portrait 720x1280, mobile renderer; main scene src/screen/app.tscn
src/engine/            pure logic: line.gd (a row or column as bits: placements, what always holds), patch.gd (a panel)
src/weavings/          weavings.json (generated, committed), weaving.gd, weavings.gd. Ids and panel numbers are in saves: never change them
src/play/              play_state.gd (marks, strokes, undo, hints), lesson.gd (the first weaving's steps), game_store.gd (saves)
src/board/             board_view.gd (a panel and the finger), cloth_view.gd (a weaving on its loom, unrolling), drawings.gd (EVERY drawing)
src/screen/            app.gd (the only one that writes the store: pages, sheets, Back) and its pages
src/i18n/strings.csv   the game's text, es and en; KIT_* strings come from the kit
tools/weavings/        the twelve pictures as text, and their builder
tools/shots/           screenshots.gd
tests/                 GUT tests mirroring src/
addons/churrinche_kit/ the kit (vendored, see Repo)
addons/gut/            GUT (vendored with the kit)
export_presets.cfg     Android (Gradle AAB for Play) and Web; tests, GUT, docs, tools and build are excluded
docs/superpowers/      specs/ and plans/
```

## Conventions

- Code, comments, commit messages and docs in English. Interface text in rioplatense Spanish (voseo) and English.
- **TDD is the rule:** write a failing test first, watch it fail, then write the minimal code to pass.
- Feature folders in `src/`; tests in `tests/` mirroring them. Pure logic in plain `RefCounted` scripts, out of nodes and scenes.
- Static typing in GDScript everywhere.
- **Plain shapes and no sound yet.** Pages emit `sounded(name)`; `App.EFFECTS` lists the names.
- The screens come from Acequias (`~/src/acequias`), copied and adapted; a fix there may be needed here too.
- Art is made with the kit's art engine (the `game-art` skill): real subjects traced from CC0 or public domain photos, then engraved (portfolio design, Art direction; reference `~/src/game-kit/tools/art/traced-study.html`).
- Sound is performed from real recordings by Payada Sound Engine, never synthesized: follow `~/src/payada-sound-engine/docs/guide.md`. Recipes live in `sound/`, finished files in `src/sound/`; never edit a finished file.
- Pin new dependencies to existing major versions; don't add a dependency when a few lines will do.
- Keystores and passwords never enter the repo.
- Never add co-author or AI attribution to commits or PRs.
- Commit to `main`; push only when asked.
