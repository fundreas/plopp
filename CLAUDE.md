# Pickel-Plopp

A small browser minigame (mainly for phones) in which the player pops pimples on a comic face by
holding and releasing at the right pressure. Built with Godot 4 / GDScript, exported to Web, hosted
statically.

## Spec

- `PLAN.md` (German) is the spec. Do not edit it. Work its section 8 steps in order.
- Phase 1 (MVP) must be complete and playable before anything from phase 2 or 3 is started.
- Phase 1 is built (report `reports/phase1.md`), Phase 2 too (`reports/phase2.md`). Phase 3 only
  on explicit request.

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
- `tests/run_tests.gd` (launcher) → `tests/test_suite.gd` (runner) → suites `test_pimples.gd`,
  `test_game.gd`, `test_flow.gd`, all extending `test_base.gd` (shared helpers, `_check`). Add
  checks to the suite that fits; a new suite goes into `SUITES` in `test_suite.gd`. gdlint caps
  files at 1000 lines. The launcher loads the runner after the first frame on purpose: a `--script`
  main loop is compiled before autoloads exist, so anything naming `GameState`/`SoundManager`/
  `SaveManager` (or a class that does, like `Game`) must not be referenced from the launcher
  itself. `tests/` is excluded from the Web export (`exclude_filter`).
- Tests never touch the real save: the runner sets `SaveManager.save_path` to
  `user://test_save.json` before anything reads it, and checks that `user://save.json` is unchanged
  afterwards. Do the same in any script that ends levels (`tools/screenshots.gd` does).
- Routed input: `_send_touch`/`_send_drag`/`_tap_button` in `test_base.gd` push real
  `InputEventScreenTouch`/`ScreenDrag` through `Input.parse_input_event` (window coordinates,
  `root.get_final_transform() * canvas_pos`; headless the window is 64×64 and the visible rect
  1280×1280). Buttons react through the mouse emulation, like in the browser.
- Screenshots: `godot --path . --display-driver wayland --rendering-driver opengl3 --resolution
  720x1280 --script tools/screenshots.gd -- reports/<step>` (saves at 720x1280). Use a portrait
  Weston: the container's `wayland-0` is 1920x1080 landscape (shots come out 2275x1280) and
  crashed once. Start `weston --backend=headless --renderer=gl --shell=kiosk-shell.so --no-config
  --width=1080 --height=1920 --socket=wayland-1 --idle-time=0` in the background and run with
  `WAYLAND_DISPLAY=wayland-1` (see `reports/phase1.md`, `reports/phase2.md`).

## Architecture

- `GameState` (autoload): levels (`data/levels/levels.tres`, a `LevelList`), current level,
  balancing, last result, unlocking, scene changes. `SaveManager` (autoload): best score/stars per
  level id in `user://save.json` (`{"version": 1, "levels": {...}}`); broken files mean a fresh
  start. `SoundManager` (autoload): `play(name)`, silent when `assets/sounds/<name>.(ogg|wav|mp3)`
  is missing.
- All tuning values: `data/balancing.tres` (`Balancing`), including blackhead, deep one and boss.
  Per-level values (id, images, counts per type, ripening factor, twitch, zones, time, star
  thresholds): `data/levels/*.tres` (`LevelData`). No numbers for these in code. A new level is a
  .tres plus one entry in `levels.tres`, no code.
- Pressure zones are doubles (`perfect_min/max`, `boss_perfect_min/max` as `PackedFloat64Array`),
  never `Vector2`: float32 turns 0.6 into 0.6000000238 and a release at 0.60 would be too weak.
- `Game` drives everything through `advance(delta)` (called from `_process`); `Pimple` and the
  `Character` twitch have no clock of their own. Input goes through `Game.handle_touch(index,
  pressed, pos)` and `Game.handle_drag(index, pos)`. Tests use the same calls.
- Pimple types are one class (`Pimple.kind`: `NORMAL`, `BLACKHEAD`, `DEEP`, `BOSS`), not
  subclasses. `hit(done)` is the signal for a perfect press that does not pop yet.
- Pimple positions are normalized (0 to 1) relative to the character image
  (`Character.image_rect()`). The rig (image + pimples) moves by shake offset + twitch offset.

## Reports

Write each step's report to `reports/<step>.md`, with the `## Progress` block at the top.
Screenshots go to `reports/` too. Bot simulations for balancing are scratch scripts, not in the
repo (see the phase reports for the bots' rules). `reports/`, `tools/` and `build/` contain a
`.gdignore`, so Godot neither imports nor exports them (`build/.gdignore` is tracked, the rest of
`build/` is ignored).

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
