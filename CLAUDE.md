# Pickel-Plopp

A small browser minigame (mainly for phones) in which the player pops pimples on a comic face with
two thumbs: a bar says step by step which thumb pushes in (or pulls out), the pimple swells and
pops. The mouse only works menus and swipes blackheads. Built with Godot 4 / GDScript, exported
to Web, hosted statically.

## Spec

- `PLAN.md` (German) is the spec. Do not edit it. Work its section 8 steps in order.
- Phase 1 (MVP) must be complete and playable before anything from a later phase is started.
- Built: Phase 1 (report `reports/phase1.md`), Phase 2 (`reports/phase2.md`), Phase 3 "Quetschen
  und Ziehen" (`reports/phase3.md`), Phase 4 "Daumenarbeit" (`reports/phase4.md`; replaced the
  pressure mechanic of 3.2 and phase 3 completely), Phase 5 "Ruhiger, klarer, hübscher"
  (`reports/phase5.md`: refill pacing, unripe not grippable, fixed bar under the HUD, new look,
  tutorial). Phases 3 to 5 were added to PLAN.md after phone tests. Phase 6 (Politur) only on
  explicit request.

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
  `test_game.gd`, `test_thumbs.gd`, `test_flow.gd`, `test_tutorial.gd`, all extending `test_base.gd` (shared helpers, `_check`). Add
  checks to the suite that fits; a new suite goes into `SUITES` in `test_suite.gd`. gdlint caps
  files at 1000 lines and classes at 20 public methods (`Pimple` and `Game` are near it: prefer
  private helpers or read-only properties). The launcher loads the runner after the first frame on purpose: a `--script`
  main loop is compiled before autoloads exist, so anything naming `GameState`/`SoundManager`/
  `SaveManager` (or a class that does, like `Game`) must not be referenced from the launcher
  itself. `tests/` is excluded from the Web export (`exclude_filter`).
- Tests never touch the real save: the runner sets `SaveManager.save_path` to
  `user://test_save.json` before anything reads it, and checks that `user://save.json` is unchanged
  afterwards. Do the same in any script that ends levels (`tools/screenshots.gd` does).
- Routed input: `_send_touch`/`_send_drag`/`_tap_button` in `test_base.gd` push real
  `InputEventScreenTouch`/`ScreenDrag` through `Input.parse_input_event` (window coordinates,
  `root.get_final_transform() * canvas_pos`; headless the window is 64×64 and the visible rect
  1280×1280). Buttons react to touches through Godot's mouse-from-touch emulation, like in the
  browser. `_send_mouse`/`_send_mouse_motion`/`_click_button` send real mouse events.
- Logic-test helpers: `_grip` (thumbs 0 and 1 left and right of a pimple at whole-pixel
  positions, so travel is exact), `_thumbs_to(game, pimple, left, right)` (travel per thumb in the
  current step's direction), `_game_step`, `_work`/`_work_messy` (a whole pimple, clean or with one
  mistake), `_pimple_step` (a step on a pimple without a game), `_record` (signals as strings),
  `_bar(game)`. Pimple step thumbs are rolled; tests fix them with `Pimple.set_thumbs([...])`.
  One suite or several: `godot --headless --path . --script res://tests/run_tests.gd --
  test_thumbs.gd` (file names as user arguments; none runs all).
- Screenshots: `godot --path . --display-driver wayland --rendering-driver opengl3 --resolution
  720x1280 --script tools/screenshots.gd -- reports/<step>` (saves at 720x1280). Use a portrait
  Weston: the container's `wayland-0` is 1920x1080 landscape (shots come out 2275x1280) and
  crashed once. Start `weston --backend=headless --renderer=gl --shell=kiosk-shell.so --no-config
  --width=1080 --height=1920 --socket=wayland-1 --idle-time=0` in the background and run with
  `WAYLAND_DISPLAY=wayland-1` (see `reports/phase1.md`, `reports/phase2.md`).

## Architecture

- `GameState` (autoload): levels (`data/levels/levels.tres`, a `LevelList`), current level,
  balancing, last result, unlocking, scene changes ("Spielen" = `start_playing()`: the tutorial
  until it was seen, then the level select). `SaveManager` (autoload): best score/stars per
  level id and `tutorial_seen` in `user://save.json` (`{"version": 1, "levels": {...},
  "tutorial_seen": true}`; files without the key load with it false); broken files mean a fresh
  start. `SoundManager` (autoload): `play(name)`, silent when `assets/sounds/<name>.(ogg|wav|mp3)`
  is missing.
- All tuning values: `data/balancing.tres` (`Balancing`), including blackhead, deep one and boss.
  Per-level values (id, images, counts per type, ripening factor, twitch, zones, time, star
  thresholds): `data/levels/*.tres` (`LevelData`). No numbers for these in code. A new level is a
  .tres plus one entry in `levels.tres`, no code.
- Thumb distances (rest, green zone, red, hold still, grip) are px in the 720 × 1280 base
  resolution; zone edges are inclusive at the low end and exclusive at the high end ("unter 15",
  "ab 85"). Keep them as floats, never packed in a `Vector2` (float32).
- `Game` drives everything through `advance(delta)` (called from `_process`); `Pimple` and the
  `Character` twitch have no clock of their own. Input goes through `Game.handle_touch(index,
  pressed, pos)`/`Game.handle_drag(index, pos)` (touch: two-thumb grip, one-finger blackhead
  swipe, a finger landing on a sore spot) and `Game.handle_mouse_button(pressed, pos)`/
  `handle_mouse_motion(pos)` (mouse: blackhead swipe; a click on another pimple only shows "Zwei
  Daumen am Handy!"). Tests use the same calls.
- Touch and mouse are separate: "emulate touch from mouse" is off (the project default, so not in
  `project.godot`); `Game._unhandled_input` ignores mouse events with
  `device == InputEvent.DEVICE_ID_EMULATION` (made up from touches for the buttons). The Web
  build calls `preventDefault` on touch events, so the browser sends no extra mouse events.
- `Pimple` knows no input details and owns the rules of a pimple: its step sequence
  (`step_thumbs`, `step_motions`; motions from the type, `Balancing.deep_motions`/`boss_motions`,
  or the level's `steps_per_pimple`), progress, mistakes, phase (`STEP`/`RETURN`) and look. The
  game measures each thumb's travel from where it was when the grip formed, along the line to
  the pimple, in screen space (so shake and twitch are no travel), and hands it over with
  `set_travel(left, right, angle)`; the dwell time runs in `Pimple.advance`. Lifting the thumbs
  is `release()`/`cancel_press()` and keeps steps and mistakes.
- `ThumbBar` (`%ThumbBar` in `game.tscn`) only draws: `Game._update_bar()` hands it the gripped
  pimple and the travel (`show_grip`) or nothing (`show_idle`) every frame; `Game.advance` moves
  its animations (`advance`), steps and mistakes flash it (`flash`). It has a fixed place
  (`ThumbBar.TOP`, under the HUD panel) and is always visible. The figure sits low enough that
  no spawn zone (plus a touch radius) lies under HUD and bar at 720 × 1280 or taller
  (`test_thumbs.gd` checks it). Floating texts start at the pimple and never rise into that area.
- `Style` (`scripts/style.gd`): shared colours, rounded panel style boxes, outlined text and the
  thumb symbol; bar, HUD, hints, pimples and tutorial use it. No image files for any of it.
- Pacing: a round starts with `LevelData.pimples_at_start` (1); a new pimple comes when fewer
  than `max_pimples_on_screen` are active and `refill_delay` has passed since the last one
  appeared or left. Unripe pimples cannot be gripped (`Pimple.ripe`; "Noch nicht reif!", no
  penalty).
- Tutorial (`scenes/tutorial.tscn`, `Tutorial`): instantiates the real `game.tscn` with
  `Game.practice = true` (no clock, score, Aua, end, spawning or HUD) and places frozen pimples
  (`Pimple.frozen`) itself; `Tutorial.advance(delta)` drives game and steps like `Game.advance`.
- Pimple types are one class (`Pimple.kind`: `SQUEEZE`, `PULL`, `BLACKHEAD`, `DEEP`, `BOSS`), not
  subclasses. Signals: `popped(clean)`, `failed(reason)`, `burst`, `crushed`, `step_done(done)`.
  `BURST` and `CRUSHED` leave a sore spot (`is_sore()`, 15 s). `GameState.uses_mouse` (last
  press was a real mouse) picks the first-appearance hints.
- Names that clash with Godot globals do not work as enum names (`Side` is a global enum; the
  thumb enum is `Pimple.Thumb`).
- Pimple positions are normalized (0 to 1) relative to the character image
  (`Character.image_rect()`). The rig (image + pimples) moves by shake offset + twitch offset.

## Reports

Write each step's report to `reports/<step>.md`, with the `## Progress` block at the top.
`tools/serve_phone.sh` exports, patches only `build/web/index.html` for plain http on the LAN and
serves it on port 8000 (phone tests).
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
