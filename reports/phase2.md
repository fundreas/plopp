# Report: phase2 (PLAN.md Abschnitt 4, Phase 2 – Mehr Tiefe)

## Progress

Status: done
- [x] Step 0: title, ring (115 px, rotated), spacing, routed-input tests
- [x] Step 1: pimple types (blackhead, deep, boss, hints)
- [x] Step 2: regions (LevelData, back/chest SVGs, twitch, chest factor)
- [x] Step 3: contents, bot simulation (3 runs), thresholds 25/50/75 %
- [x] Step 4: level select, unlocking, SaveManager
- [x] Tests extended (710 checks green, suite split into 3 files)
- [x] Screenshots looked at (blackhead particles made light)
- [x] README.md, CLAUDE.md, assets/README.md
- [x] Exit checks (tools/checks.sh --clean 7/7, curl) + report

Now: fertig, tools/checks.sh --clean grün (7/7), 710 Logik-Checks grün

## Report for revision 1

Task: PLAN.md section 4, Phase 2 ("Mehr Tiefe"), on top of the committed Phase 1, with the five
steps of the prompt (0: review fixes, 1: pimple types, 2: body regions, 3: level contents and
length, 4: level select and saving). Prompt-driven task, no plan file. Nothing from Phase 3.

Counts: before (`reports/phase1.md`) 7 checks in `tools/checks.sh`, 125 logic/flow checks. After:
still 7 checks in `tools/checks.sh` (no new kind of check; the new tests run inside the logic/flow
step), **710 logic/flow checks**, all passing (pimples 116, game 513, flow 80, plus 1 for the real
save file).

### What was built

| Area | Files |
|---|---|
| Pimple types as variants of one class (`Pimple.kind`) | `scripts/pimple.gd` |
| Balancing for blackhead, deep one, boss | `scripts/resources/balancing.gd`, `data/balancing.tres` |
| Level data: id, images, counts per type, ripening factor, twitch | `scripts/resources/level_data.gd` |
| Level list (play order) | `scripts/resources/level_list.gd` (`LevelList`), `data/levels/levels.tres` |
| Levels | `data/levels/face.tres` (updated), `back.tres`, `chest.tres` (new) |
| Placeholder back and chest, three reactions each, 600×800 | `assets/character/back_*.svg`, `chest_*.svg` |
| Twitch (back), shake and twitch added up | `scripts/character.gd` |
| Spawn order, hints, swipe input, points per type, spacing | `scripts/game.gd` |
| Level select (generated from the level list) | `scenes/level_select.tscn`, `scripts/level_select.gd`, `scenes/level_button.tscn`, `scripts/level_button.gd` |
| Star row (result + level select) | `scripts/stars_view.gd` (`StarsView`) |
| Result: "Das war nix!", "Weiter", "Menü" → level select | `scripts/result.gd`, `scenes/result.tscn` |
| Save file | `scripts/autoload/save_manager.gd` (autoload `SaveManager`) |
| Levels, unlocking, scene changes | `scripts/autoload/game_state.gd` |
| Disabled button style (locked level) | `assets/ui/theme.tres` |
| Tests, split (gdlint caps files at 1000 lines) | `tests/test_suite.gd` (runner), `test_base.gd`, `test_pimples.gd`, `test_game.gd`, `test_flow.gd` |
| Screenshots | `tools/screenshots.gd` (rewritten for phase 2, own save file) |
| Docs | `README.md`, `CLAUDE.md`, `assets/README.md` |

#### Step 0: fixes from the Phase 1 review

- **a. Title.** `Game.end_title(reason, stars)` is the one place for the title; banner and result
  screen both use it. A finished level (`DONE`) with 0 stars says **"Das war nix!"**; "Zeit um!" and
  "Er ist geflüchtet!" stay as they are.
- **b. Ring.** Radius 76 → **115 px**, width 16 → 22 px. `Pimple.ring_angle(value)` turns the ring
  so that `(perfect_min() + perfect_max()) / 2` is at the top; both come from the balancing or the
  current boss phase, so the ring follows the data (tested with a changed balancing and with each
  boss phase). The ring starts (pressure 0) on the right side and runs clockwise up to the green
  zone at the top, red follows on the upper right.
- **c. Spacing.** `min_pimple_distance` 0.12 → **0.19** of the image width (132 px ≥ 2 × 64). The
  required distance between two pimples is `max(min_pimple_distance × width, radius_a + radius_b)`,
  so the boss (touch radius 100) keeps 164 px. Spawning tries 30 random points against every pimple
  (marks of popped ones included), then 30 against the active ones only, then takes the point with
  the most room. Measured with 3000 layouts of 4 pimples (half of them with the boss) per level:
  the first zones for Rücken and Brust gave 1 and 3 overlaps in 3000, so those zones were
  enlarged; now **0 of 3000** on all three levels (worst gap 0.0 px). The test suite checks 150
  layouts per level. Touch radius unchanged (64 px).
- **d. Level length.** See step 3.
- **e. Routed input.** `test_flow.gd` sends real `InputEventScreenTouch`/`InputEventScreenDrag`
  through `Input.parse_input_event` (in window coordinates, like the browser does): a press and
  release on a ripe pimple, a swipe on a blackhead in three drag events, and the whole scene flow
  (Spielen, level buttons incl. a locked one, Nochmal, Weiter, Menü, Zurück) is now tapped with
  touch events; the buttons react through Godot's mouse emulation, as in the browser. Headless
  the window is 64×64 and the visible rect 1280×1280; the helper converts with
  `root.get_final_transform()`.

#### Step 1: pimple types

One class, `Pimple`, with `kind` (`NORMAL`, `BLACKHEAD`, `DEEP`, `BOSS`). The types differ only
in `ripens()`, `hits_needed()`, `perfect_min()/perfect_max()`, `touch_radius()`, the swipe and the
drawing; the state machine, pressure, judging, particles and signals are shared. New signal
`hit(done)` for a perfect press that does not pop yet. `Game` keeps the points, combo and Aua.

| Type | Look | Rules as built |
|---|---|---|
| Blackhead | small dark dot on a skin-coloured bump; while held: a white circle of 90 px radius and the plug following the finger | never ripens or bursts; touch down and move ≥ 90 px (straight line from the touch point, any direction) while held ≤ 0.6 s → out, 75 points flat, combo unchanged. Release without a swipe, or held > 0.6 s (fails at that moment) → "Wischen!", Aua +5, combo reset. No ring, no pressure. |
| Deep one | 1.3× bigger, darker colours, two pips below; after the first hit lighter pink, bigger white head, first pip green | ripens and bursts like a normal one. 1st perfect: 50 × multiplier, combo +1, "Nochmal! +50", back to ripe with a fresh ripe timer (also from overripe). 2nd perfect: pop, 200 × multiplier, combo +1. Too weak: back to needing two, normal too-weak penalties. Too hard (also auto at 1.0): normal "zu fest" pop. Burst: normal burst penalties. |
| Boss | radius 54 px, shrinking by 8 px per cleared phase, angry brows, three pips; touch radius 100 px | never ripens or bursts; spawns last (end of the spawn queue). Perfect zones 0.60–0.85, 0.65–0.83, 0.70–0.80. Each cleared phase 150 × multiplier, combo +1 ("Noch 2! +150", …, "Boss erledigt! +X"); the third pops it. Too weak / too hard (also auto at 1.0): usual Aua (5 / 15), combo reset, no points, no pop, phase stays. Counts toward "all resolved". |

Hints: the first blackhead, deep one and boss of a round get a blue floating text at spawn
("Wischen!", "Zweimal!", "Boss! Dreimal!"), shown 1.8 s instead of 0.9 s. Still one pimple in
work at a time, first touch wins; drags of other fingers are ignored.

#### Step 2: body regions

- `LevelData` new fields: `id`, `image_neutral/_twitch/_cry` (renamed from `face_*`),
  `normal_count`, `blackhead_count`, `deep_count`, `boss_count`, `ripen_time_factor`,
  `twitch_interval_min/_max` (0 = off), `twitch_distance`, `twitch_duration`; `pimple_total`
  became a function. `data/levels/levels.tres` (`LevelList`) holds the order. A fourth level is a
  new .tres plus one entry there; the level select, unlocking, "Weiter" and the save file pick it
  up without code (described in `assets/README.md`).
- Placeholders `back_*` and `chest_*` (600×800, 3:4), same style as the face. Back: neutral; twitch
  with red ears, sweat drops and tension lines; cry with tears flying off, trembling outline and a
  pain star. Chest: torso with the head at the top; the face reacts like the face level (squeezed
  eyes and teeth, then crying with open mouth), plus tension/trembling lines.
- Twitch (Rücken): `Character.advance(delta)` (called from `Game.advance`) waits 8–12 s, then
  moves the rig (image and pimples) 40 px left or right and back on a sine arc in 0.6 s, then waits
  8–12 s again. The shake now goes through a tweened offset, so shake and twitch add up. A held
  press continues; the swipe is measured from the finger, not the pimple.
- Chest: `ripen_time_factor = 0.75` scales unripe, ripe and overripe times.

#### Step 3: level contents and length

Spawn order per round: all non-boss pimples shuffled with the round's RNG, the boss appended.
3 at the start, then one per `spawn_interval` while fewer than 4 are active.

**Bot simulation** (scratch script, not in the repo; real `Game` through `advance()`,
`handle_touch()`, `handle_drag()`, 30 seeds per bot and level, 60 steps per second):

- *gut*: presses 0.4 s after a pimple becomes ripe (blackhead/boss: 0.4 s after spawn or after
  the last try), releases at 0.70–0.72 (inside all zones, also the narrowest boss zone), swipes
  blackheads 100 px in 0.25 s, never presses unripe.
- *gelegentlich*: 1.5 s reaction, releases at 0.55–0.90, swipes 60–130 px in 0.3–0.8 s (so some
  swipes are too short or too slow).
- *hektisch*: presses anything at once (unripe too), releases at 0.5–0.95, taps blackheads without
  swiping.

Final run (durations in s and points as min/median/max, stars as count of rounds with 0/1/2/3):

| Level | Bot | Duration | Points | Stars 0/1/2/3 | End |
|---|---|---|---|---|---|
| Gesicht | gut | 63/63/63 | 4900/4900/4900 | 0/0/0/30 | 30 DONE |
| | gelegentlich | 66/77/90 | 1450/2100/4450 | 0/21/7/2 | 26 DONE, 4 TIME_UP |
| | hektisch | 10/16/21 | 0/300/550 | 30/0/0/0 | 30 FLED |
| Rücken | gut | 62/62/64 | 6475/6550/6600 | 0/0/0/30 | 30 DONE |
| | gelegentlich | 66/75/90 | 1800/2825/5200 | 0/23/6/1 | 26 DONE, 4 TIME_UP |
| | hektisch | 10/16/23 | 0/350/825 | 30/0/0/0 | 30 FLED |
| Brust | gut | 63/63/64 | 7475/7575/7600 | 0/0/0/30 | 30 DONE |
| | gelegentlich | 66/76/90 | 2050/3100/4950 | 0/25/5/0 | 28 DONE, 2 TIME_UP |
| | hektisch | 12/17/33 | 100/375/1650 | 30/0/0/0 | 30 FLED |

Every round a bot does not flee from lasts 62–90 s. The first run (intervals 5.5 / 4.5 / 4.2) gave
59–60 s for *gut*, just under 60, hence the final intervals. The *gelegentlich* rounds that hit
90 s are ones where it keeps missing the boss's narrow third zone; they end "Zeit um!".

**Maximum score** (all presses perfect, combo never broken, cheapest presses first while the
multiplier ramps up; blackheads 75 flat; boss always last at ×4):

- Gesicht: 4900 (10 × 100 ramping, boss 3 × 150 × 4, 2 × 75)
- Rücken: 6850
- Brust: 7950

Star thresholds = 25 / 50 / 75 % of that, rounded to the nearest 50 (halves up).

### Final values per level

| | Gesicht (`face`) | Rücken (`back`) | Brust (`chest`) |
|---|---|---|---|
| Normal / blackheads / deep / boss | 10 / 2 / 0 / 1 | 9 / 3 / 2 / 1 | 9 / 3 / 3 / 1 |
| Total | 13 | 15 | 16 |
| `pimples_at_start` / `max_pimples_on_screen` | 3 / 4 | 3 / 4 | 3 / 4 |
| `spawn_interval` | 5.8 s | 4.8 s | 4.5 s |
| `time_limit` | 90 s | 90 s | 90 s |
| `ripen_time_factor` | 1.0 | 1.0 | 0.75 |
| Twitch | off | every 8–12 s, 40 px, 0.6 s | off |
| `min_pimple_distance` | 0.19 | 0.19 | 0.19 |
| Maximum score | 4900 | 6850 | 7950 |
| Star thresholds | 1250 / 2450 / 3700 | 1700 / 3450 / 5150 | 2000 / 4000 / 5950 |

Spawn zones (normalized x, y, w, h):

- Gesicht: unchanged from Phase 1 (Stirn, Linke/Rechte Wange, Nase, Kinn).
- Rücken: Schultern (0.22, 0.42, 0.56, 0.05), Linkes Schulterblatt (0.2, 0.49, 0.22, 0.15),
  Rechtes Schulterblatt (0.58, 0.49, 0.22, 0.15), Unterer Rücken (0.22, 0.7, 0.56, 0.21).
- Brust: Oberbrust (0.24, 0.44, 0.52, 0.07), Linke Brust (0.18, 0.53, 0.25, 0.12), Rechte Brust
  (0.57, 0.53, 0.25, 0.12), Bauch (0.22, 0.7, 0.56, 0.21).

New in `data/balancing.tres`: `blackhead_swipe_distance` 90, `blackhead_swipe_time` 0.6,
`points_blackhead` 75, `aua_no_swipe` 5, `deep_presses` 2, `points_deep_hit` 50,
`points_deep_pop` 200, `boss_perfect_min` (0.60, 0.65, 0.70), `boss_perfect_max`
(0.85, 0.83, 0.80), `points_boss_phase` 150. Everything from Phase 1 unchanged.

#### Step 4: level select and saving

- "Spielen" → level select ("Wo ploppt es?"): one 640×190 px button per level with name, best
  stars and "Bestwert N" (or "Noch nicht gespielt"); locked levels are disabled, greyed out
  (grey style + tint) and show a drawn padlock instead of stars. "Zurück" goes to the main menu.
- Unlocking: level 0 always; level i when level i−1 has best stars ≥ 1 (`GameState.is_unlocked`).
- Result: "Nochmal", "Weiter" (only if a next level exists and is unlocked), "Menü" (→ level
  select).
- `SaveManager` (autoload): `user://save.json` =
  `{"version": 1, "levels": {"<id>": {"best_score": N, "best_stars": N}}}`. Written at every level
  end whose score beats the best score or whose stars beat the best stars (both maxima kept).
  Read lazily on first access. Missing, empty, unparsable, wrong-shaped or other-version files
  give a fresh start without any engine output (checks.sh would fail on an ERROR/WARNING line);
  a partly broken file keeps the valid levels. `save_path` is a plain variable; the test runner
  points it to `user://test_save.json` before the first access, deletes that file after each
  suite and checks at the end that `user://save.json` was not created or changed.
  `tools/screenshots.gd` uses `user://screenshot_save.json` and deletes it.

### Verification

**Tests** (all through the public calls, except where noted):

- `test_pimples.gd`: Phase 1 judging/ripening/auto-trigger checks; ring radius and rotation
  (normal zone, a changed balancing, each boss phase); blackhead: no ripening in 120 s, 89 px no
  swipe, 90 px at 0.59 s pops, diagonal 90.5 px pops, release without swipe fails, held 0.59 s
  fine, 0.61 s fails, late swipe ignored, no pressure, swipe ignored by a normal pimple; deep:
  full ripening cycle, unripe, two perfect pop, too weak resets to two, too hard pops (before and
  after a hit), overripe → hit → ripe with a fresh timer → overripe → burst, auto-trigger; boss: no
  ripening in 120 s, bigger touch radius, every phase edge (min − 0.01, min, max, max + 0.01),
  phase stays and no pop after a miss, three perfect pop, misses in between, auto-trigger does
  not pop; ripening factor 0.75 for all three stages (same seed, ratio within one frame).
- `test_game.gd`: Phase 1 combo/Aua/spawning/end checks (spawning on the real face level now ends
  TIME_UP because blackheads and the boss stay); blackhead in game (75 flat, streak and Aua
  unchanged, tap: Aua +5, streak 0, "Wischen!", held too long, other finger's drag ignored); deep
  in game (50, then 200 × 1.5 = 300, too weak, too hard 50 flat, burst −50); boss in game (touch
  edge at radius ± 4, too hard: Aua 15, no points, no pop; phases 150 / 225 / 300; counts toward
  all resolved); hints once per type; spacing (min distance ≥ 128 px, 150 four-pimple layouts per
  level without overlapping touch areas); titles incl. "Das war nix!" on the banner; star
  thresholds per level (edges and rounding to 50); level composition per level (order, titles,
  counts, 3 at start, max 4, time ≤ 90, 3:4 images, boss last and once in 20 shuffles, types
  mixed); a full round per level with the boss spawned last and the level ending DONE; back
  twitch (first after 8–12 s, 40 px ± 1, 0.6 s ± 1 frame, pimples move with it, back to 0, a press
  of the boss started 0.3 s before goes on through it and is judged normally, next twitch after
  8–12 s; face never twitches in 30 s); chest burst after 0.75 × 3 s.
- `test_flow.gd`: save round trip (missing → 0, write, worse not written, equal not written, more
  stars written, reload, JSON content); 10 broken files (empty, invalid JSON, array, null, missing
  or wrong or string version, wrong `levels`, wrong entries) → fresh start, back locked, then a
  valid write; partly broken file keeps the valid level; unlocking sequence and "Weiter" logic;
  routed press, routed swipe; the scene flow tapped with touch events (incl. locked level does not
  start, "Das war nix!", Weiter hidden/shown, Weiter opens Rücken, level select shows saved stars
  and score, Rücken open and Brust locked afterwards, Zurück).

Negative test (scratch copy of the project): boss phase 3 upper edge 0.81, blackhead 80 points
and the swipe distance made exclusive (`>` instead of `>=`) → 7 checks failed, exit code 1.

**Screenshots** (`tools/screenshots.gd`, windowed, Compatibility renderer, saved at 720×1280),
all looked at:

| File | Shows |
|---|---|
| `reports/phase2_level_select.png` | Gesicht 2 stars "Bestwert 2350", Rücken unlocked "Noch nicht gespielt", Brust locked (grey, padlock), "Zurück" |
| `reports/phase2_face_hint.png` | Gesicht in play, hint "Wischen!" at the first blackhead (nose), ripe, overripe, unripe ones |
| `reports/phase2_ring.png` | the new ring: 115 px, green zone at the top, red upper right, marker at 0.72 |
| `reports/phase2_blackhead_swipe.png`, `_blackhead_out.png` | swipe in progress (90 px circle, plug follows the finger), then "Raus! +75" with combo unchanged |
| `reports/phase2_back_hints.png` | Rücken in play, hints "Zweimal!", "Wischen!", "Boss! Dreimal!" |
| `reports/phase2_back_types.png` | deep one unripe (dark), ripe (two empty pips), after the first hit (light, one green pip, "Nochmal! +50"); boss; blackhead |
| `reports/phase2_boss_narrow_ring.png` | boss in phase 3 (smaller, two green pips) while pressing: narrow green zone 0.70–0.80 at the top |
| `reports/phase2_back_twitch.png` | figure mid-twitch, shifted left, pimples with it |
| `reports/phase2_chest.png` | Brust in play after 10 s |
| `reports/phase2_face_twitch.png`, `_face_cry.png`, `_back_twitch_mood.png`, `_back_cry.png`, `_chest_twitch.png`, `_chest_cry.png` | the three reaction steps per region (neutral is in the other shots) |
| `reports/phase2_face_zones.png` | debug overlay of the face zones |
| `reports/phase2_result_next.png` | "Geschafft!", 2350 points, 2 stars, "Nochmal", "Weiter", "Menü" |
| `reports/phase2_result_nix.png` | "Das war nix!", 450 points, 0 stars |
| `reports/phase2_menu.png` | main menu (unchanged) |

Fixed after looking: the swiped blackhead first sprayed dark particles, which looked like dirt
specks all over the face; it now uses the light pop particles. The first screenshot run was on
the container's landscape Weston (`wayland-0`, 1920×1080), which gave 2275×1280 images; the
final run used a second, portrait Weston on `wayland-1` (1080×1920) as in Phase 1. Floating texts
in the later shots are leftovers from the actions a few frames before.

**Web export and static server**: `tools/checks.sh` exports to `build/web/`. The pack contains
no `tests/`, `tools/`, `reports/` or `.md` files (searched `index.pck`), but the new levels,
images, scenes and the SaveManager. `python3 -m http.server 8765` in `build/web`, curl:

```
/ 200 text/html 5442
/index.html 200 text/html 5442
/index.wasm 200 application/wasm 39514754
/index.pck 200 application/octet-stream 427216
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
test_pimples.gd: 116 checks, 0 failed
test_game.gd: 513 checks, 0 failed
test_flow.gd: 80 checks, 0 failed
710 checks, 0 failed
--- PASS: Logic and flow tests (tests/run_tests.gd)
=== gdlint ===
Success: no problems found
--- PASS: gdlint
=== gdformat --check ===
22 files would be left unchanged
--- PASS: gdformat --check
=== Web export ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
build/web/index.html: 5442 bytes
build/web/index.wasm: 39514754 bytes
build/web/index.pck: 427216 bytes
build/web/index.js: 279815 bytes
--- PASS: Web export
All checks passed.
```

### What changed that the prompt did not say

- `LevelData.face_neutral/_twitch/_cry` renamed to `image_neutral/_twitch/_cry` (they now hold
  back and chest images too); `pimple_total` became the function `pimple_total()`.
- Boss zones are two `PackedFloat64Array`s (`boss_perfect_min`, `boss_perfect_max`) instead of a
  list of pairs. My first version used `Vector2`; float32 stores 0.60 as 0.6000000238, and a
  release at exactly 0.60 was judged too weak (the existing edge test caught it). The same rule
  is noted in CLAUDE.md.
- Level select has a "Zurück" button to the main menu (otherwise the main menu is unreachable
  after "Spielen"), and a title "Wo ploppt es?".
- The star drawing moved from `result.gd` into `StarsView` (`scripts/stars_view.gd`), used by the
  result screen and the level buttons.
- Theme got a disabled button style (grey) for locked levels.
- `Game` got the signal `pimple_spawned(pimple)` (tests use it to see the spawn order) and
  `spawn_pimple(kind)` takes a kind; the spawn order is a queue (`spawn_queue()`), and "all
  resolved" means the queue is empty and nothing is active.
- `Character.next_twitch_in()` exists for the twitch test and the screenshot tool.
- `Game.set_seed()` also rebuilds the spawn order and resets the twitch timer when the round has
  not started yet, so a seed gives a repeatable round.
- Test suite split into a runner and three suites (gdlint's 1000-line limit).
- `tools/screenshots.gd` rewritten for the phase 2 states; it writes its own save file and
  deletes it.

### What did not hold up

- The Phase 1 note in CLAUDE.md that the container's Weston on `wayland-0` crashed: this time it
  did not crash, but it is a 1920×1080 landscape output, so the first screenshots came out
  2275×1280. A portrait Weston (`--socket=wayland-1 --width=1080 --height=1920`, otherwise the
  same flags as the running one) gave correct 720×1280 shots; it is still running in this
  container.
- Twice my `pkill -f <pattern>` matched the shell that ran it and killed the command (exit 144);
  no harm, but worth knowing in this container.

### Open for the planner

1. **Stars for a sloppy player:** *gelegentlich* gets 1 star in about 75 % of the rounds on every
   level, 2–3 stars rarely; *gut* always gets 3. With thresholds at 25/50/75 % of a perfect run
   that is expected; if 2 stars should come easier, lower the middle threshold, not the rules.
2. **Boss and the time limit:** a player who keeps missing the boss's third zone ends with "Zeit
   um!" at 90 s (4 of 30 *gelegentlich* rounds). Intended as I read the prompt (the boss never
   bursts), but it is the main source of time-ups.
3. **Fled or timed-out rounds are saved too** (their score counts as a best score, and their
   stars can unlock the next level). Simplest reading of "written when a level ends with a better
   score or more stars"; say if only DONE rounds should count.
4. The face zones were not changed; with 0.19 spacing the face has the least room (nose and
   cheeks), but the 3000-layout check found no overlap.

### Not verifiable here (needs a real phone)

- **Swipe on a real touchscreen:** whether Android Chrome / iOS Safari deliver the drag as
  `InputEventScreenDrag` without the page scrolling or the browser taking the gesture (back
  swipe from the screen edge on iOS, pull-to-refresh on Android when swiping downwards), and
  whether 90 px in 0.6 s feels right with a thumb (90 base px are about 1.5 cm on a typical phone).
- That the 115 px ring is visible around a thumb, and the boss's narrow 0.70–0.80 zone (10 % of
  1.5 s = 0.15 s) is hard but fair.
- That the back twitch (40 px in 0.6 s) reads as a twitch and does not make a press feel unfair.
- **Saving in the browser:** that `user://save.json` lands in IndexedDB and survives closing the
  tab and reloading the page (Godot syncs the web filesystem after a write), also in iOS Safari,
  and what happens in a private tab (expected: works for the session only, no error).
- Touch targets in the level select (640×190 px) and result (420×130 px) on a small phone, and the
  layout on taller phones (tested at 9:16 only).
- Everything from the Phase 1 list (context menu on long press, wasm load time, WebGL2, audio).

### Summary

**What was built:** Phase 2 from PLAN section 4: three pimple types as variants of the one
`Pimple` class (blackhead swiped out, deep one popped by two perfect presses, a boss per level
with three narrowing zones) with first-appearance hints; three body regions as data-driven levels
(Gesicht, Rücken with a sideways twitch, Brust with faster ripening) with their own placeholder
images and spawn zones; a level select with best stars and best score, locks, unlocking by one
star; a save file with version number that survives broken input; result screen with "Weiter";
plus the Phase 1 review fixes (title "Das war nix!", a 115 px ring turned so the perfect zone is
on top, non-overlapping touch areas, routed-input tests). 710 headless checks, all
`tools/checks.sh --clean` steps green, Web export served and fetched.

**Final values per level:** see the table under "Final values per level" (counts, interval
5.8 / 4.8 / 4.5 s, 90 s limit, maximum 4900 / 6850 / 7950, thresholds 1250/2450/3700,
1700/3450/5150, 2000/4000/5950) and the new balancing values below it.

**What I decided myself** (simplest reading where the prompt left a rule open):

1. Blackhead: the swipe distance is the straight line from where the finger went down, any
   direction, 90 px inclusive; "within 0.6 s" inclusive; holding past 0.6 s fails at that moment,
   not on release; after a fail the blackhead stays and can be tried again.
2. Deep one: a first perfect press on an overripe deep one makes it ripe again with a full ripe
   time; an unripe press gives the normal unripe penalty.
3. Boss: a miss gives no points (also "too hard", which gives 50 on a normal pimple), the
   auto-trigger at full pressure counts as too hard; it shrinks by 8 px per cleared phase; its
   touch radius is 100 px and it keeps 164 px from others.
4. Texts: blackhead out "Raus! +75", deep first hit "Nochmal! +N", boss phases "Noch 2! +N",
   "Noch 1! +N", last "Boss erledigt! +N", boss too hard "Zu fest!". Hints are blue and stay 1.8 s.
5. Chest: the factor 0.75 applies to all three stage times (unripe, ripe, overripe).
6. Twitch: the 8–12 s wait counts from the end of the previous twitch (the first from the round
   start); direction random; out and back on one sine arc.
7. "Das war nix!" only for a finished level (DONE) with 0 stars; time-up and fled keep their
   titles.
8. Save: written at every level end (also fled/time up) if score or stars beat the best; both
   maxima kept separately; unknown version = fresh start; a partly broken file keeps the valid
   levels.
9. "Weiter" also shows after a 0-star round when the next level was already unlocked earlier.
10. Maximum score: all perfect, combo unbroken, cheapest presses first; thresholds rounded to the
    nearest 50, halves up.
11. Spacing: required distance `max(0.19 × width, r_a + r_b)`; spawn tries all pimples first
    (marks included, so new pimples avoid old spots), then active ones only.
12. Placeholder looks of the new types and regions (sizes, colours, pips under deep one and boss,
    the swipe circle) and the level select layout.
13. Swiped blackhead particles are light, not dark (looked like dirt).

**What can only be checked on a real phone:** the swipe gesture in the browser (scroll, back
gesture, pull-to-refresh), the feel of 90 px / 0.6 s, the narrow boss zone and the twitch, ring
visibility around the thumb, and that the save survives reloading the page in Chrome and Safari
(details in "Not verifiable here").
