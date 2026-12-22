# Report: phase1 (PLAN.md Abschnitt 8, Schritte 2 bis 7, Phase 1 MVP)

## Progress

Status: done
- [x] Balancing + LevelData resources, data/*.tres
- [x] Placeholder assets (3 Gesichter SVG) + assets/README.md
- [x] Pimple scene (Zustandsautomat, Druckring)
- [x] Game scene: Figur, Spawn-Zonen, HUD, Punkte/Combo/Aua, Debug-Overlay
- [x] SoundManager autoload
- [x] Result screen + Szenenwechsel (Menü, Nochmal)
- [x] Effekte (Partikel, Wackeln, fliegende Punkte)
- [x] tests/run_tests.gd + checks.sh (125 Checks grün, Negativtest ok)
- [x] Screenshots (tools/screenshots.gd) angesehen und korrigiert
- [x] README.md, CLAUDE.md, Web-Export + curl
- [x] Exit checks + Report

Now: fertig, tools/checks.sh --clean grün (7/7), 125 Logik-Checks grün

## Report for revision 1

Task: PLAN.md section 8, steps 2 to 7 (Phase 1 MVP), with the answers and starting values from the
prompt. Prompt-driven task, no plan file.

Counts: before (reports/setup.md) there were no tests, `tools/checks.sh` had 6 checks. After: 7
checks in `tools/checks.sh`, the new one runs 125 headless logic and flow checks, all passing.

### What was built

| Area | Files |
|---|---|
| Balancing (all numbers from PLAN 3.5 + prompt) | `scripts/resources/balancing.gd` (`Balancing`), `data/balancing.tres` |
| Level data (zones, counts, time, stars) | `scripts/resources/level_data.gd` (`LevelData`), `data/levels/face.tres` |
| Placeholder face, three expressions (600×800, 3:4) | `assets/character/face_neutral.svg`, `face_twitch.svg`, `face_cry.svg` |
| Asset swap guide (PLAN 5.4) | `assets/README.md` |
| Theme (font colour, 40 px default text, buttons) | `assets/ui/theme.tres`, set as `gui/theme/custom` |
| Pimple: state machine, pressure ring, particles, marks | `scenes/pimple.tscn`, `scripts/pimple.gd` (`Pimple`) |
| Game: spawning, score, combo, Aua, time, touch, end | `scenes/game.tscn`, `scripts/game.gd` (`Game`) |
| Character: expressions, shake, debug overlay (key D) | node `Character` in `game.tscn`, `scripts/character.gd` (`Character`) |
| HUD: Aua bar, points, time, combo, end banner | `scenes/hud.tscn`, `scripts/hud.gd` (`Hud`) |
| Result: reason, points, 1–3 stars, "Nochmal", "Menü" | `scenes/result.tscn`, `scripts/result.gd` |
| Menu: "Spielen" starts the game | `scripts/main_menu.gd` |
| Scene changes, last result | `scripts/autoload/game_state.gd` (`GameState`) |
| Sounds by name, silent without files | `scripts/autoload/sound_manager.gd` (`SoundManager`, new autoload) |
| Headless tests | `tests/run_tests.gd` (launcher), `tests/test_suite.gd` |
| Screenshot tool | `tools/screenshots.gd` |
| Docs | `README.md`, `CLAUDE.md` updated |

How it fits together:

- `Game.advance(delta)` is the only clock. `_process` calls it; it moves time, Aua decay, every
  pimple (`Pimple.advance`), spawning and the end check. Tests and screenshots call it directly.
- Touch: `Game._unhandled_input` takes only `InputEventScreenTouch` (mouse arrives as touch through
  "emulate touch from mouse") and passes it to `Game.handle_touch(index, pressed, pos)`. The first
  touch on a pressable pimple wins; other fingers are ignored until it is released. Hit radius
  64 px (128 px across).
- `Pimple` has the states from PLAN 6 (`UNRIPE`, `RIPE`, `OVERRIPE`, `PRESSING`, `POPPED`,
  `BURST`) and the signals `popped(quality)`, `failed(reason)`, `burst`. While `PRESSING` it keeps
  the underlying stage in `stage`; its stage timer does not run. `Game` reacts to the signals with
  points, combo, Aua, floating text and sounds.
- Effects: `CPUParticles2D` burst (light for a pop, red for "zu fest", yellow for a burst), shake
  of the face on every Aua increase (tween on the `Rig` node, pimples shake with it), floating
  text ("Perfekt! +150", "Zu fest! +50", "Zu schwach", "Aua! Noch nicht reif", "Geplatzt! -50").
  "Zu fest" and a burst leave a red spot that stays; a perfect pop leaves a pink dot that fades.
- Level end: Aua at 100 → "Er ist geflüchtet!", all 10 spawned and resolved → "Geschafft!", time
  at 0 → "Zeit um!". A banner shows for 1.4 s, then the result screen. Stars by
  `LevelData.stars_for(score)`.

### Final balancing values

Nothing was changed against the prompt's values. `data/balancing.tres`:

| Key | Value |
|---|---|
| `pressure_fill_time` | 1.5 s (linear 0 → 1) |
| `perfect_min` / `perfect_max` | 0.6 / 0.85, both inclusive |
| `unripe_time_min` / `_max` | 3 / 5 s |
| `ripe_time_min` / `_max` | 5 / 7 s |
| `overripe_time` | 3 s, then it bursts |
| `aua_max` | 100 |
| `aua_too_weak` / `aua_too_hard` / `aua_unripe` / `aua_burst` | 5 / 15 / 10 / 8 |
| `aua_decay_per_second` | 2 |
| `aua_twitch_from` / `aua_cry_from` | 35 / 70 |
| `points_perfect` / `points_too_hard` / `points_burst` | 100 / 50 / −50 |
| `combo_step` / `combo_max` | 0.5 / 4 (multiplier = min(1 + 0.5 × streak, 4)) |
| `debug_overlay` | false |

`data/levels/face.tres`: `pimple_total` 10, `pimples_at_start` 3, `spawn_interval` 6 s,
`max_pimples_on_screen` 4, `time_limit` 75 s, `star_thresholds` 800 / 1500 / 2200,
`min_pimple_distance` 0.12 (of image width), spawn zones (normalized x, y, w, h):
Stirn (0.33, 0.29, 0.34, 0.055), Linke Wange (0.2, 0.6, 0.16, 0.12), Rechte Wange
(0.64, 0.6, 0.16, 0.12), Nase (0.46, 0.55, 0.08, 0.06), Kinn (0.4, 0.82, 0.2, 0.06).

Values the prompt did not fix and that I chose (all in data or named constants):

- Spawn zones and `min_pimple_distance` 0.12 (above). The forehead zone first was
  (0.33, 0.28, 0.34, 0.08); in the screenshots pimples sat on the eyebrows, so it moved up and got
  lower.
- Spawn timer: when the interval is up but 4 are on screen, the next pimple comes as soon as a
  slot frees up; the timer restarts at that spawn.
- Zones are picked weighted by area. If no point with the minimum distance is found in 30 tries,
  the candidate farthest from the others is used.
- Score never goes below 0 (a burst at 0 points stays at 0).
- Every mistake resets the combo: too weak, too hard, unripe press and a burst. The prompt only
  defined the reset for too weak / too hard (PLAN table); for unripe and burst it was open.
- Sounds: perfect pop `pop`; too hard `pop` + `ouch_big`; too weak and unripe `ouch_small`; burst
  `pop` + `ouch_small`; level end `win` with at least one star, otherwise and when fled `fail`.
- Visual constants in code, not in the balancing file (they are drawing, not balancing): touch
  radius 64 px, ring radius 76 px, pimple sizes, shake 0.3 s / 14 px, result delay 1.4 s.

### Balancing check by simulation (scratch script, not in the repo)

Three bot players, 20 seeds each, on the real `Game` through `advance()` and `handle_touch()`:

| Bot | Behaviour | Duration (min/median/max) | Points (min/median/max) | Stars 0/1/2/3 | End |
|---|---|---|---|---|---|
| gut | presses 0.4 s after ripe, releases at 0.70–0.72 | 47/48/49 s | 2950/2950/2950 | 0/0/0/20 | all DONE |
| gelegentlich | presses 1.5 s after ripe, releases at 0.55–0.90 | 48/49/50 s | 950/1550/2950 | 0/9/7/4 | all DONE |
| hektisch | presses anything at once, releases at 0.5–0.95 | 13/13/14 s | 0/0/0 | 20/0/0/0 | all FLED |

Reading: the star thresholds spread a sloppy player nicely over 1–3 stars; mashing unripe pimples
makes him flee fast, which is the intended lesson. Nothing played clearly badly, so no value was
changed. One point for the planner: see "Open for the planner", level length.

### Verification

**tools/checks.sh** now also runs `godot --headless --path . --script res://tests/run_tests.gd`.
The 125 checks cover:

- Judging edges: 0.59 too weak, 0.60 perfect, 0.85 perfect, 0.86 too hard, 1.0 too hard; the same
  on ripe and overripe pimples through `begin_press()`/`release()`; a too-weak pimple stays ripe.
- Auto-trigger: holding a ripe and an overripe pimple pops "too hard" exactly when pressure reaches
  1.0 (after 1.5 s ± 1 frame).
- Unripe never pops: release at 0.0, 0.3, 0.59, 0.60, 0.7, 0.85, 0.86, 0.99 and auto-trigger at 1.0
  all give `failed(UNRIPE)`, the pimple stays unripe.
- Ripening pauses while pressing; a pimple runs through all stages and bursts on its own.
- Combo: multiplier sequence 1, 1.5, … 4, 4, 4; in the game 9 perfect pops score
  100, 150, 200, 250, 300, 350, 400, 400, 400; reset by too weak, too hard, unripe and burst, the
  next perfect pop scores 100 again; too hard scores a flat 50; a burst costs 50.
- Aua per event (5 / 15 / 10 / 8 / 0 for perfect), decay 2 per second, expression edges
  (34.9 neutral, 35 twitch, 69.9 twitch, 70 cry, back to neutral).
- First touch wins, a second finger is ignored.
- Spawning: 3 at start, 4 after 6 s, never more than 4 active, all 10 spawned, untouched level ends.
- The three level ends: all resolved → DONE (result score 450 handed to `GameState`), time up →
  TIME_UP, ten unripe presses → FLED (not after nine).
- Stars at 0, 799, 800, 1499, 1500, 2199, 2200, 2950.
- SoundManager: no file for any name, `play()` stays silent without errors.
- Flow on the real scene tree: menu → "Spielen" → game → (end) → result "Geschafft!" → "Nochmal"
  → new game at 0 points → (end, fled) → result "Er ist geflüchtet!" → "Menü" → menu. Any engine
  error or warning in this run fails the check.

Negative test (scratch copy): making the perfect zone's upper edge exclusive and setting
`combo_max = 5` made 5 checks fail with exit code 1.

**Screenshots** (`tools/screenshots.gd`, windowed on Weston, Compatibility renderer, saved at
720×1280 base resolution), all looked at:

| File | Shows |
|---|---|
| `reports/phase1_menu.png` | title, "Spielen" (420×140 px) |
| `reports/phase1_game_stages.png` | unripe (small red, nose), ripe (pink with white head, forehead and left cheek), overripe (big yellow, right cheek) |
| `reports/phase1_pressure_ring.png` | ring while pressing at 0.72: grey (too weak), green (perfect), red (too hard), dark fill, white marker |
| `reports/phase1_pop_perfect.png` | particles, "Perfekt! +100", combo now ×1.5 |
| `reports/phase1_weak_hard_burst.png` | "Zu schwach" (pimple stays), "Zu fest! +50" with red spot, "Geplatzt! -50" with red/yellow spot |
| `reports/phase1_face_neutral.png`, `_twitch.png`, `_cry.png` | the three expressions at Aua 0 / 50 / 85 |
| `reports/phase1_debug_overlay.png` | spawn zones with names and the image frame |
| `reports/phase1_result.png` | "Geschafft!", 1850 points, 2 of 3 stars, "Nochmal" and "Menü" (420×130 px each) |

Fixed after looking at the first round: the pressure fill was white on a light grey ring (hard to
see; now a dark inner arc); particles were tiny squares (now round, larger); the combo read
"×1.0" (now "×1"); the forehead zone overlapped the eyebrows; the face got bigger
(660×880 → 696×928) because there was empty space above and below. Smallest text is 26 px (zone
names in the debug overlay), game text is 40–44 px, buttons 130–140 px high.

The screenshot run first hung in `quit()` after the last picture (all pictures were saved). Cause:
the script continued from inside the `frame_post_draw` emission. Fixed in `tools/screenshots.gd`
(back to the main loop with `await process_frame` after each shot, `quit.call_deferred()`); the
final run ended cleanly with exit code 0.

The floating texts in the later shots (moods, overlay) are leftovers from the pops a few frames
earlier; the shots are taken faster than the texts fade. Not a bug.

**Web export**: `tools/checks.sh` exports to `build/web/`; `tests/` is excluded through the
preset's `exclude_filter="tests/*"` (checked in the pack list: no `tests/`, `tools/`, `reports/`
or `.md` files). Static server `python3 -m http.server 8765` in `build/web`, curl:

```
/ 200 text/html 5442
/index.html 200 text/html 5442
/index.wasm 200 application/wasm 39514754
/index.pck 200 application/octet-stream 152348
/index.js 200 text/javascript 279815
```

### Full output of the final run (`tools/checks.sh --clean`, exit code 0)

Progress lines (`[ 33% ] …`, `[ DONE ] …`) and empty lines filtered out; nothing else removed.

```
=== Godot version matches .godot-version ===
pinned: 4.7.2.stable, running: 4.7.2.stable.official.ed1daf0bf
--- PASS: Godot version matches .godot-version
=== Import (godot --headless --import) ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
--- PASS: Import (godot --headless --import)
=== Main scene starts and quits headless ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
--- PASS: Main scene starts and quits headless
=== Logic and flow tests (tests/run_tests.gd) ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
125 checks, 0 failed
--- PASS: Logic and flow tests (tests/run_tests.gd)
=== gdlint ===
Success: no problems found
--- PASS: gdlint
=== gdformat --check ===
13 files would be left unchanged
--- PASS: gdformat --check
=== Web export ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
build/web/index.html: 5442 bytes
build/web/index.wasm: 39514754 bytes
build/web/index.pck: 152348 bytes
build/web/index.js: 279815 bytes
--- PASS: Web export
All checks passed.
```

### What changed that the prompt did not say

- `Game.EndReason` lives in `Game`, not `GameState`: an autoload name cannot be used as a type in
  other scripts' annotations reliably, a `class_name` enum can.
- `GameState` loads `balancing.tres` and `face.tres` with `load()` in the variable initializers,
  not `preload()`. With `preload` a fresh import (`checks.sh --clean`) printed "Failed loading
  resource" for the SVGs, because the editor compiles autoloads before it imports the images.
- `tests/` is excluded from the Web export (`export_presets.cfg` `exclude_filter`).
- Theme `assets/ui/theme.tres` set as project theme (dark text, pink buttons with outline).
- All scenes and resources got fixed UIDs and reference each other by `uid` + `path`, as the
  editor would write them; `load_steps` dropped from headers (4.7 no longer writes it).
- The enum for the face expression is `Character.Mood`; `Expression` is a native Godot class.

### What did not hold up

- **Weston crashed.** During the first screenshot run the container's Weston on `wayland-0`
  died (now a zombie process); Godot got "Wayland client error code 104" and then crashed with
  signal 4. Cause unclear; the request was a 720×1280 window on a 1920×1080 output in kiosk
  shell. I started a second Weston (`--socket=wayland-1 --width=1080 --height=1920`, otherwise
  the same flags) and ran the screenshots there with `WAYLAND_DISPLAY=wayland-1`; it works and
  is still running. Kiosk shell maximizes the window to 1080×1920 (same 9:16), the script
  scales the image back to 720×1280.
- **Autoloads in `--script` runs.** A `--script` main loop is compiled before the autoloads are
  registered, so any script referencing `GameState`/`SoundManager` (or a class that does) fails to
  compile there. Hence the launcher `tests/run_tests.gd` loads `tests/test_suite.gd` only after the
  first frame, and `tools/screenshots.gd` uses untyped access to game objects. Noted in CLAUDE.md.

### Open for the planner

1. **Level length:** with 3 at start, one every 6 s and 10 in total, the last pimple spawns at
   about 42 s, so every player who does not flee finishes in 47–50 s. PLAN 1 says 60–90 s, and the
   75 s limit never comes into play. Options if wanted: `spawn_interval` 7.5 (≈ 57 s) or
   `pimple_total` 12 (with thresholds raised). Not changed, because it does not play badly and the
   prompt fixed these numbers.
2. A good player always reaches the maximum 2950 (3 stars) in the simulation. Fine for a gift; if
   it should be harder, the ripe window (5–7 s) is the lever.
3. Combo reset on unripe press and on burst was my decision (see above).
4. The debug overlay key `D` only exists with a keyboard; on a phone there is the
   `debug_overlay` flag in `balancing.tres`.

### Not verifiable here (needs a real phone)

- Touch on Android Chrome / iOS Safari: real `InputEventScreenTouch`, that a long press does not
  open the browser's context menu or text selection, no page scroll/zoom while holding.
- That the hold-and-release timing feels right with a thumb (1.5 s fill, green zone 25 % of it),
  and that 128 px hit areas are big enough on a small screen.
- Layout on tall phones (aspect `expand` adds space; tested only at 9:16), notches, and
  landscape (the orientation setting has no effect in a browser).
- Performance and load time of the 39.5 MB wasm on mobile data; WebGL2 on older phones.
- Audio unlock after "Spielen" (no sound files yet, so nothing audible anyway).
- That `user://`/IndexedDB is not needed yet (no save in phase 1).

### Summary (PLAN.md section 8)

**What was built:** Phase 1 as in PLAN section 4: main menu with "Spielen"; one face level with
10 pimples of one type, spawning over time in five zones; the hold-and-release mechanic with the
pressure ring (green perfect zone), three outcomes and auto-trigger at full pressure; three
ripeness stages that look different and burst on their own; Aua meter with decay, three
expressions and shake, "Er ist geflüchtet!" at 100; points with combo up to ×4; HUD with points,
combo, Aua and time; result screen with reason, points, 1–3 stars, "Nochmal" and "Menü"; plop
particles, red spots, floating points; debug overlay for the spawn zones (key D); a silent-capable
SoundManager; Web export with a local static-server check. Touch and mouse go through the same
path.

**Final balancing values:** unchanged from the prompt, see the tables above (`data/balancing.tres`,
`data/levels/face.tres`).

**Swapping in the real face** (no code change):

1. Draw three versions of the face, all in **3:4 portrait** with exactly the same size and
   position of the head (e.g. 1200×1600 px, transparent background): neutral, twitching (squeezed
   eyes), crying (open mouth).
2. As SVG: overwrite `assets/character/face_neutral.svg`, `face_twitch.svg`, `face_cry.svg`.
   As PNG: put `face_neutral.png` etc. next to them and, in Godot, open `data/levels/face.tres` and
   drag the three PNGs into *Face Neutral*, *Face Twitch*, *Face Cry* (then the SVGs can go).
3. Start the game (F5), press **D**: the spawn zones appear over the new face. Where a zone is off
   (e.g. forehead on the hair), change its numbers in `data/levels/face.tres` → *Spawn Zones*
   (x, y, width, height as fractions of the image), restart, check with D again.
4. Run `tools/checks.sh`, then export (`godot --headless --export-release "Web"
   build/web/index.html`) and test.

Details in `assets/README.md`.
