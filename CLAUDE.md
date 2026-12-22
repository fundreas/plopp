# Pickel-Plopp

A small browser minigame (mainly for phones) in which the player pops pimples on a comic face by
holding and releasing at the right pressure. Built with Godot 4 / GDScript, exported to Web, hosted
statically.

## Spec

- `PLAN.md` (German) is the spec. Do not edit it. Work its section 8 steps in order.
- Phase 1 (MVP) must be complete and playable before anything from phase 2 or 3 is started.
- Phase 1 is built (report `reports/phase1.md`). Phase 2/3 only on explicit request.

## Engine

- Godot **4.7.2-stable**, pinned in `.godot-version`. `tools/checks.sh` fails if `godot --version`
  differs.
- Renderer is Compatibility (required for Web). Do not change it.
- Web export templates live in `~/.local/share/godot/export_templates/4.7.2.stable/` (web templates
  only). Export preset is "Web", threads off, output `build/web/index.html`.

## Checks

```sh
tools/checks.sh           # version, import, main scene, logic/flow tests, gdlint, gdformat, Web export
tools/checks.sh --clean   # same, after deleting .godot/ (fresh-checkout import)
```

- Exit code non-zero if any check fails. Any Godot output line starting with `ERROR`/`WARNING`
  (incl. `SCRIPT`/`USER` variants) or reporting a missing resource is a failure.
- Takes a few seconds. Extend this script when a step adds a check.
- `tests/run_tests.gd` (launcher) + `tests/test_suite.gd`: headless checks without a framework. Add
  checks to the suite. The launcher loads the suite after the first frame on purpose: a `--script`
  main loop is compiled before autoloads exist, so anything naming `GameState`/`SoundManager` (or a
  class that does, like `Game`) must not be referenced from the launcher itself. `tests/` is
  excluded from the Web export (`exclude_filter`).
- Screenshots: `godot --path . --display-driver wayland --rendering-driver opengl3 --resolution
  720x1280 --script tools/screenshots.gd -- reports/<step>` (saves at 720x1280). The container's
  Weston (`wayland-0`) crashed once during this; a second instance on `wayland-1` with a 1080x1920
  output worked (see `reports/phase1.md`).

## Architecture

- `GameState` (autoload): current level, balancing, last result, scene changes. `SoundManager`
  (autoload): `play(name)`, silent when `assets/sounds/<name>.(ogg|wav|mp3)` is missing.
- All tuning values: `data/balancing.tres` (`Balancing`). Per-level values (zones, counts, time,
  star thresholds): `data/levels/*.tres` (`LevelData`). No numbers for these in code.
- `Game` drives everything through `advance(delta)` (called from `_process`); `Pimple` has no clock
  of its own. Input goes through `Game.handle_touch(index, pressed, pos)`. Tests use the same calls.
- Pimple positions are normalized (0 to 1) relative to the face image (`Character.image_rect()`).

## Reports

Write each step's report to `reports/<step>.md`, with the `## Progress` block at the top.
Screenshots go to `reports/` too. `reports/`, `tools/` and `build/` contain a `.gdignore`, so Godot
neither imports nor exports them (`build/.gdignore` is tracked, the rest of `build/` is ignored).

## Conventions

- GDScript style is enforced by `gdlint` and `gdformat` (gdtoolkit 4, default settings). Run
  `gdformat <file>` before checks. Tabs for indentation, static types everywhere (`-> void`,
  `var x: int`).
- UI text is German ("Spielen", "Nochmal", "Menü"). Code identifiers, comments and file names are
  English, using the names from `PLAN.md` section 6 (`game_state.gd`, `LevelData`, `UNRIPE`, ...).
- Commit `.gd.uid` files next to their scripts. Scenes reference scripts by `uid` and `path`.
- Nodes accessed from code use unique names (`%PlayButton`) and `@onready` typed variables.
- Do not create empty stub files for scripts/scenes the plan lists but no step has built yet.
  Empty folders hold a `.gitkeep`.
- Touch targets at least 96 px in the 720 × 1280 base resolution.
