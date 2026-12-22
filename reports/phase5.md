# Report: phase5 (PLAN.md Abschnitt 4, Phase 5 – Ruhiger, klarer, hübscher)

## Progress

Status: done
- [x] Values: balancing + levels (ripening, zones, time 120 s, counts, caps, refill, thresholds)
- [x] Spawning: refill with per-level cap, one pimple at start, delay after last appeared/left
- [x] Unripe: not grippable, hint only; old penalty, value and tests removed
- [x] Ripeness look, ripe pop-up, overripe countdown ring, gripped ring, target circles
- [x] Bar: fixed under HUD, idle state, new look; HUD restyled; figure moved down
- [x] Texts at the pimple; first-appearance hints only deep/boss, one at a time
- [x] Tutorial scene (real Game in practice mode), save "seen", first start, "So geht's"
- [x] tools/serve_phone.sh (run once, page fetched from the LAN address)
- [x] Tests: all suites updated, new tests/test_tutorial.gd (incl. routed run); 2442 green
- [x] Bot simulation (unhurried + slow player) with on-screen counts; face/back pacing raised
- [x] Screenshots (61) + bar iteration
- [x] Docs (README, CLAUDE.md, assets/README.md)
- [x] Exit checks: tools/checks.sh --clean 7/7, then 7/7 again after the last fix

Now: fertig, tools/checks.sh grün (7/7), 2442 Logik-Checks grün

## Report for revision 1

Task: PLAN.md section 4, Phase 5, with the notes from the prompt. Prompt-driven, no plan file.
PLAN.md was already changed in the working tree (Phase 5 added, Politur moved to Phase 6); I did
not edit it. Nothing committed.

Counts: before (`reports/phase4.md`) 7 checks in `tools/checks.sh`, 2182 logic/flow checks.
After: 7 checks in `tools/checks.sh`, **2442 logic/flow checks**, all passing (pimples 1296,
game 636, thumbs 246, flow 120, tutorial 143, plus 1 for the real save file).

### What was built

| Area | Files |
|---|---|
| Values: ripening 2–3 / 12–16 / 5 s, rest 20, green 35–90, still 45, boss 45–85, squeeze 240 px; `aua_unripe` and `cue_pimples` removed | `scripts/resources/balancing.gd`, `data/balancing.tres` |
| Pacing: `spawn_interval` removed; `pimples_at_start` 1, `max_pimples_on_screen` 2/3/3, new `refill_delay`; time 120 s; counts; star thresholds | `scripts/resources/level_data.gd`, `data/levels/*.tres` |
| Refill spawning, unripe = no grip ("Noch nicht reif!"), target circles, fixed bar, texts at the pimple and out of the top area, hints only deep/boss one at a time, `practice` mode | `scripts/game.gd` |
| Ripeness look, ripe pop-up, overripe countdown ring, soft shadow, gripped ring, target circles, `frozen`, `ripe`, `dwell_fraction`, `target_offset`, `shows_grip_ring`; `FailReason.UNRIPE` gone | `scripts/pimple.gd` |
| The bar, rewritten | `scripts/thumb_bar.gd` |
| Shared look (colours, rounded panels with shadow, outlined text, thumb symbol) | `scripts/style.gd` (new) |
| HUD as a rounded panel (Aua row, then Punkte / Combo / Zeit in one row); figure 60 px lower | `scenes/hud.tscn`, `scenes/game.tscn` |
| Tutorial | `scenes/tutorial.tscn`, `scripts/tutorial.gd` (new) |
| "So geht's"; "Spielen" → tutorial the first time; `tutorial_seen` in the save | `scenes/main_menu.tscn`, `scripts/main_menu.gd`, `scripts/autoload/game_state.gd`, `scripts/autoload/save_manager.gd` |
| Phone serving | `tools/serve_phone.sh` (new) |
| Tests | all suites; `tests/test_tutorial.gd` (new, in `SUITES`) |
| Screenshots | `tools/screenshots.gd` |
| Docs | `README.md`, `CLAUDE.md`, `assets/README.md` |

How it works:

- **Pacing.** A round starts with one pimple. A new one comes when fewer than the level's cap are
  active (blackheads and the boss count) and `refill_delay` has passed since the last one appeared
  **or** went away (popped, burst, crushed, swiped). The wait counts from the frame after a
  departure, so the delay is exact. Boss still last.
- **Unripe.** Two thumbs around an unripe pimple: "Noch nicht reif!" (blue hint bubble), no grip,
  no Aua, combo and score untouched. One finger resting on it 0.5 s says the same instead of
  "Zwei Daumen!". `Pimple.begin_press` refuses unripe pimples.
- **Ripeness without text.** Unripe: radius 14, pale skin pink (pull: pale lilac), flattened to
  1.25 × 0.7, faint outline, no arrows, no step dots. Ripe: radius 22, strong red with white head /
  strong purple with dark core, arrows and dots, a 0.35 s pop-up (+45 %) at the moment it ripens.
  Overripe: yellowish, shakes, an orange ring around it runs out over its 5 s.
- **Grip ring.** The gripped pimple draws a white ring with a pulsing yellow glow.
- **Target circles.** Thumbs too close for a squeeze ("Weiter außen ansetzen!"), or one finger
  resting 0.5 s on a ripe pimple whose step is a squeeze ("Zwei Daumen!"): two pale pulsing circles
  at ± 140 px (half of 240 + 40) for 2 s; a grip clears them.
- **The bar.** A cream rounded panel (button style, thick bottom border, soft shadow) at y 166,
  696 × 196 px, centered, always visible, never moves. Rows: word, track, footer.
  - Idle: greyish panel, muted thumbs, empty track, muted "Zwei Daumen an einen reifen Pickel".
  - Grip: thumb symbols "L" and "R" at the ends. The due thumb glows yellow and bobs in its
    direction. The other thumb is grey with a padlock; its half is a grey pill saying "still".
  - Due half: white pill with a yellow outline, grey rest spot at its start, green zone (pulses
    while the marker is not in it; once in, it turns light and fills with strong green as the
    dwell runs), red right behind it. A big arrow (orange for squeeze, blue for pull, the colours
    of the pimple's own arrows) glides from just ahead of the marker into the green, until the
    marker gets there.
  - "Zurück!" (blue word): both halves light blue, rest spots pulse blue and turn green once that
    thumb is home; a blue arrow points home for a thumb still out.
  - The word stands big in the middle, always: "Links!", "Rechts!", "Beide!", "Zurück!".
  - Markers are round knobs that glide (exponential follow, 22/s): white, green in green, red in
    red (or for the still thumb past its limit).
  - Footer: one dot per step (green done, yellow halo = now); on the right three plaster slots
    that fill per mistake (boss: only the plasters it has, no slots).
  - "Knack!" flashes the panel green; a mistake flashes it red and shakes it for 0.4 s.
- **Texts.** Everything about a pimple rises from the pimple ("Knack!", "Zu fest!", pops). No
  floating text enters the HUD/bar area: a text starts at least 30 px under the bar and rises less
  if needed. Hints get a cream bubble in the same style.
- **Figure.** 60 px lower (image 296–1224 at 720 × 1280). The highest zone (face "Stirn") starts at
  y 565, 135 px below bar + touch radius; on taller screens it moves further down.
- **Tutorial** (`Tutorial`, own scene): instantiates the real `game.tscn` with `practice = true`
  (no clock, score, Aua, end, own spawning or HUD) on the face; it places its own pimples (frozen:
  no bursting, no healing) and watches their state. Texts sit in a panel where the HUD would be,
  the real bar under it. Steps:
  1. Three squeeze pimples side by side, labelled "Noch nicht reif", "Reif!", "Platzt gleich!";
     after 2 s the unripe one ripens in front of the eyes (with its pop-up) and its label turns to
     "Reif!"; text "Pickel werden reif. Nur reife Pickel gehen auf."; the overripe ring keeps
     running out and starting again. "Weiter" once it has ripened.
  2. "Leg beide Daumen links und rechts neben den Pickel." Target circles; ghost thumbs come up
     into them. Goes on when gripped.
  3. Same pimple, the grip goes on: left step ("Die Leiste sagt, welcher Daumen dran ist. Schieb
     ihn ins Grün."), "Zurück! Lass beide Daumen locker.", "Beide! Drück bis zum Plopp." Goes on at
     the pop. Lifted: "Leg beide Daumen wieder neben den Pickel."
  4. Pull pimple: "Flache lila Pickel ziehst du auseinander.", then the same texts outward.
  5. Three-step squeeze pimple: "Nicht ins Rote! Der andere Daumen hält still."; after a mistake
     "Fehler kosten hier nichts. Drei Fehler, und er ist zerquetscht." Goes on when it pops or is
     crushed. (In steps 3 and 4 a crushed pimple is replaced and the step repeats.)
  6. Blackhead: "Mit einem Finger wegwischen." A ghost finger swipes. Goes on when swiped.
  7. A sore spot: "Nicht anfassen, das tut weh!" Touching it: scream and cry image, no points, no
     Aua. "Weiter".
  8. A deep one on the face: "Später kommen dicke Brocken: erst quetschen, dann ziehen. Los
     geht's!" Button "Los geht's!" → level select.
  Ghost thumbs show the due motion (the grip, the due thumb pushing or pulling 60 px, going back);
  while the real thumbs hold the pimple they demonstrate 180 px above it. "Überspringen" is always
  at the bottom left; "Weiter" at the bottom right on steps 1, 7 and 8, and on every step for a
  mouse player. Finishing or skipping writes `"tutorial_seen": true`.
- **Save.** `{"version": 1, "levels": {...}, "tutorial_seen": true}`. Version stays 1; files
  without the key (every save before this phase) load as before, tutorial not seen; a non-bool
  value counts as not seen.
- **First-appearance hints.** Only deep one and boss; a new one replaces one still showing; none
  for mouse players.
- **serve_phone.sh.** Exports to `build/web`, patches `index.html` (the missing-features call
  gets `.filter((m) => !m.startsWith("Secure Context"))`, `"args":[]` becomes
  `["--audio-driver","Dummy"]`), exits with a message if a target is not found exactly once, prints
  `http://<LAN-IP>:<port>` and serves `build/web` on 0.0.0.0 (port 8000 or the first argument).

### Final values

`data/balancing.tres` (changed): `unripe_time` 2–3 s, `ripe_time` 12–16 s, `overripe_time` 5 s,
`rest_travel` 20, `green_min`/`green_max` 35/90, `boss_green_min`/`_max` 45/85, `still_travel`
45, `squeeze_min_finger_distance` 240. Removed: `aua_unripe`, `cue_pimples`. Unchanged: dwell
0.12 s, Aua values, points, sore spots, blackhead.

| | Gesicht | Rücken | Brust |
|---|---|---|---|
| Squeeze / pull / blackhead / deep / boss | **5 / 5** / 2 / 0 / 1 (plan: 4 / 4) | 5 / 5 / 2 / 1 / 1 | 5 / 5 / 3 / 2 / 1 |
| At most on screen | 2 | 3 | 3 |
| At the start | 1 | 1 | 1 |
| `refill_delay` | **3.5 s** (plan: 2) | **3.0 s** (plan: 2) | 2.0 s |
| Time limit | 120 s | 120 s | 120 s |
| Ripen factor | 1.0 | 1.0 | 0.75 |
| Maximum score | 5100 | 5900 | 6775 |
| Stars (25/50/75 %, rounded to 50) | 1300 / 2550 / 3850 | 1500 / 2950 / 4450 | 1700 / 3400 / 5100 |

Removed from `LevelData`: `spawn_interval`. New: `refill_delay`.

### Bot simulation (scratch script, not in the repo)

Real `Game` through `advance()`/`handle_touch()`/`handle_drag()` at 60 fps, 30 seeds per level.
**Unhurried bot** (the prompt's player): picks the overripe pimple first, else any ripe one, takes
1.5 s (± 20 %) after each pimple to find and grip the next, thumbs 280–350 px apart for squeeze
steps and 140–220 px for pull steps, each step 1.0 s (0.4 s out to the middle of green ± 12 px,
0.2 s hold, 0.4 s back), the other thumb wiggles ± 6 px; 8 % of steps are a mistake (red at 96 px
or the still thumb at 52 px); blackheads swiped 110 px in 0.35 s. A **slow bot** for comparison:
2.5 s to find, 1.4 s per step, 15 % mistakes.

With the plan's start values (4 + 4 on the face, refill 2 s everywhere) the unhurried bot finished
the face in **44 / 47 / 51 s** (min/median/max), back 56 / 60 / 68, chest 63 / 67 / 74: the face
far under 60 s, the back partly. Face variants tried (median): refill 3 → 55, refill 4 → 65 (screen
empty 22 % of the time), 3 steps → 53, 5 + 5 → 58, 5 + 5 with refill 3 → 65, 5 + 5 with refill
3.5 → 70. Back: refill 2.5 → 63, 3.0 → 66. Final values as in the table:

| Level | Bot | Duration s | Points | Stars 0/1/2/3 | End | Mistakes / crushed / bursts (30 rounds) | On screen 0 / 1 / 2 / 3 (share of time) | Ripe and waiting 0 / 1 / 2 / 3 |
|---|---|---|---|---|---|---|---|---|
| Gesicht | unhurried | 63 / 70 / 80 | 2150 / 5100 / 5100 | 0/4/9/17 | 30 DONE | 25 / 0 / 0 | 19 / 64 / 16 / 0 % | 69 / 30 / 1 / 0 % |
| Rücken | unhurried | 61 / 66 / 71 | 2050 / 4450 / 5900 | 0/7/8/15 | 30 DONE | 30 / 0 / 0 | 4 / 35 / 50 / 12 % | 36 / 54 / 10 / 0 % |
| Brust | unhurried | 63 / 67 / 74 | 2775 / 4675 / 6725 | 0/3/18/9 | 30 DONE | 42 / 0 / 4 | 2 / 18 / 48 / 32 % | 18 / 46 / 36 / 0 % |
| Gesicht | slow | 72 / 77 / 83 | 3050 / 5100 / 5100 | 0/0/6/24 | 30 DONE | 9 / 0 / 0 | 8 / 64 / 29 / 0 % | 49 / 50 / 1 / 0 % |
| Rücken | slow | 78 / 85 / 91 | 2300 / 4150 / 5900 | 0/3/14/13 | 30 DONE | 21 / 0 / 10 | 2 / 22 / 48 / 29 % | 19 / 45 / 36 / 0 % |
| Brust | slow | 73 / 87 / 95 | 1825 / 3325 / 6775 | 0/16/7/7 | 30 DONE | 21 / 0 / 43 | 0 / 10 / 38 / 51 % | 8 / 28 / 63 / 2 % |

"On screen" counts every active pimple (the held one too); "ripe and waiting" counts ripe or
overripe pimples not held, i.e. what waits for the player besides the one in the thumbs. The
unhurried bot never had more than 2 waiting, saw no burst on face and back and 4 on the chest in 30
rounds each. On-screen count every 5 s of one round (seed 0, unhurried): face `2111110111111`,
back `231222211111`, chest `3332323332211`. (The face's star spread was computed with the final
thresholds; the stars column of the variant runs is not comparable.)

### Verification

**Tests** (2442 checks, all green). New or rewritten for this phase:

- `test_pimples.gd`: new zone edges (green 34.9 / 35 / 89.9 / 90 for squeeze, pull and deep; boss
  44.9 / 45 / 84.9 / 85; rest 20 and −20 not back, 19.9 back; still ± 44.9 fine, ± 45 mistake) and
  every other value-dependent travel moved to the new zones; unripe cannot be pressed, travel does
  nothing, no `FailReason.UNRIPE`, no `aua_unripe`; ripe and overripe pressable; ripening times
  2–3 / 12–16 / 5 s over 30 seeds and rolled per pimple; it turns ripe by itself; `frozen` (no
  burst, no ripening, set back to unripe it ripens in 2–3 s, steps still work, a sore spot never
  heals); target circles run out after 2 s and sit ≥ 240 px apart; `dwell_fraction`.
- `test_game.gd`: refill per level (cap 2 / 3 / 3 never exceeded, one at the start, spawns exactly
  `refill_delay` apart while nothing leaves, none before the delay after one leaves, one right when
  it is over; no `spawn_interval`); an untouched face round never above 2 and ends on time; hints
  only for deep one and boss, at most one at a time, none for the mouse; counts, time 120 s; fled
  test now via boss mistakes; star thresholds from the computed maximum.
- `test_thumbs.gd`: squeeze room at 239 / 240 px with hint and target circles (gone after 2 s and
  on a grip; none for pull); unripe in the game (no grip, "Noch nicht reif!", bar idle, no Aua,
  combo, points or steps; one finger says the same, no circles; gripped once ripe); bar at
  `ThumbBar.TOP`, under the HUD panel, centered, on the screen, identical over 60 grips on all
  levels and with a thumb moving up toward it, idle after lifting; **no spawn zone (+ touch radius)
  under HUD and bar** for every level at 720 × 1280, 720 × 1560 and 1280 × 1280, figure on the
  screen; bar states (idle word, markers per half and direction, word every step, idle after
  lifting); words for every pimple; green flash on "Knack!", red on a mistake, texts below the bar;
  grip ring only on the gripped pimple (not a neighbour, not a swiped blackhead, not after
  lifting); one finger: "Zwei Daumen!" + circles for squeeze, no circles for pull.
- `test_flow.gd`: first "Spielen" → tutorial → "Überspringen" → level select, seen. Save
  compatibility: a phase 4 file (no key) loads scores, stars and unlocks with the tutorial not
  seen; `set_tutorial_seen` writes and keeps the levels; a new result keeps it; version stays 1;
  "yes", 1, false and version 2 count as not seen.
- `test_tutorial.gd` (new): stages side by side; no "Weiter" before the unripe one ripened, then
  it ripens and "Weiter" shows; nothing bursts in 20 s; the grip step waits (30 s, one finger) and
  goes on only on a grip, circles gone then; squeeze texts per phase, lifting and gripping again;
  pull; mistakes text, wrong thumb, the crush goes on; a blackhead tap does not count, a swipe
  does; the sore spot never heals, "Weiter"; end text and "Los geht's!". Nothing to lose: no HUD,
  no clock, mistakes / crush / sore spot give no Aua and no points, a crush in step 3 gives a
  fresh pimple and repeats the step, never ends in 200 s. Ghost modes per state. Mouse: "Weiter" on
  all eight steps. Every tutorial text on at most two lines and above the bar. Start: fresh save →
  tutorial, seen → level select, "So geht's" by touch and by mouse. Skip in the middle → level
  select, seen in the file. **The whole tutorial with real touch events** (`Input.parse_input_event`:
  "Weiter" taps, grips, drags, a mistake, swipe, sore spot, "Los geht's!") and the whole tutorial
  with real mouse clicks on "Weiter".
- Routed game pimple: `test_flow.gd` still plays a full squeeze and a full pull pimple with real
  touch events (now checking the bar's grip and idle states).

**Screenshots** (61, `reports/phase5_*.png`, portrait Weston, 720 × 1280; grey circles mark the
fingers):

| Files | Shows |
|---|---|
| `face_game`, `back_game`, `chest_game` | each level 6 s into a round: HUD panel, idle bar, pimples |
| `bar_idle` | the idle bar |
| `squeeze_left`, `_left_green`, `_back`, `_right`, `_mistake`, `_both`; the same `pull_*` | every bar state: on the way (arrow), in green (filling), going back, the other thumb, a mistake (red flash, shake, plaster), both |
| `ripeness` (no captions), `ripe_pop`, `types` (captions) | the three stages of squeeze and pull side by side; the pop-up on ripening |
| `grip_ring`, `targets_too_close`, `targets_one_thumb`, `unripe_hint` | ring, target circles, "Noch nicht reif!" |
| `tutorial_1_ripeness` … `tutorial_8_done` (13 shots) | every tutorial step, some in two states |
| `pop_clean`, `pop_messy`, `crushed`, `sore_spot`, `scream`, moods, zones, menus, results | as before, in the new layout |

Fixed after looking: the direction arrow was hidden under the marker (now drawn on top, starting
ahead of the marker); the "still" half had a pale red zone that read as danger (now a plain grey
pill with "still"); the lock sat on the thumb's letter (moved up); empty plaster slots looked like
paper clips (now faint filled plasters); the unripe pimple was nearly invisible (radius 12 → 14,
stronger outline); the tutorial text wrapped to three lines and pushed its panel into the bar
(font 36 → 31, a test checks every text); the target circles stayed 1 s after the tutorial grip.

The ripeness shot judged as a first-time player: the unripe ones look like small flat bumps that
are "not there yet", the ripe ones are the obvious targets (strong colour, head/core, arrows,
dots), the overripe ones look different and alarming (yellow, ring running out). The unripe pull
pimple is the weakest: a pale lilac sliver, faint on the pink blush.

**The bar compared with `reports/phase4_squeeze_left.png`:** the old bar was a hard-edged rectangle
that jumped to the pimple, with a hatched grey "STILL" half, faint chevrons, the word only over the
due half and only for the first three pimples, and crosses outside under the bar. The new one stays
put under the HUD, is one rounded panel in the buttons' style with a soft shadow, says which thumb
three ways at once (big centered word, glowing bobbing thumb symbol, outlined half) and which not
(grey thumb with a lock, "still"), shows the direction with a big moving arrow in the colour of the
pimple's own arrows, where to stop with a pulsing green zone that fills while held and red right
behind it, and keeps steps and mistakes inside the panel. Whether it reads in under a second at
arm's length can only be told on the phone.

**Phone serving**: `tools/serve_phone.sh` run once: export, patch ("patched build/web/index.html
for plain http (no Secure Context check, audio driver Dummy)"), printed `On the phone (same
Wi-Fi): http://192.168.178.58:8000`. Fetched from that address:

```
/ 200 text/html 5513
/index.html 200 text/html 5513
/index.wasm 200 application/wasm 39514754
/index.pck 200 application/octet-stream 478876
/index.js 200 text/javascript 279815
```

The served `index.html` contained both patches; `export_presets.cfg` unchanged; the server was
stopped afterwards, and `tools/checks.sh` exported an unpatched build again. The first two runs
failed: the real export spreads `getMissingFeatures({…})` over three lines (the script stopped with
its own message, as intended), and `ip` is not installed in the container (the LAN address now
comes from Python).

### Full output of the final run (`tools/checks.sh`, exit code 0)

Progress lines and empty lines filtered out. A `tools/checks.sh --clean` run before the last small
fix (target circles in the tutorial, one line in `scripts/tutorial.gd` and one test) also passed
7/7 with 2441 checks.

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
test_pimples.gd: 1296 checks, 0 failed
test_game.gd: 636 checks, 0 failed
test_thumbs.gd: 246 checks, 0 failed
test_flow.gd: 120 checks, 0 failed
test_tutorial.gd: 143 checks, 0 failed
2442 checks, 0 failed
--- PASS: Logic and flow tests (tests/run_tests.gd)
=== gdlint ===
Success: no problems found
--- PASS: gdlint
=== gdformat --check ===
27 files would be left unchanged
--- PASS: gdformat --check
=== Web export ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
build/web/index.html: 5442 bytes
build/web/index.wasm: 39514754 bytes
build/web/index.pck: 478924 bytes
build/web/index.js: 279815 bytes
--- PASS: Web export
All checks passed.
```

### What changed that the prompt did not say

- `scripts/style.gd` (`Style`) is new: shared colours and drawing helpers.
- `Game.practice` (tutorial mode) and `Tutorial.advance()` follow the existing "no own clock"
  pattern; tutorial pimples are made with `Game.spawn_pimple` and then moved.
- `Pimple` stays at 20 public methods: new things are read-only properties (`ripe`,
  `dwell_fraction`, `target_offset`, `shows_grip_ring`) and vars (`frozen`, `targets_left`).
  `set_stage(UNRIPE)` now restores the unripe time (it kept the old stage's time before).
- HUD: one cream panel, the combo moved into the score/time row to make room for the bar.
- `tests/test_base.gd`: `_wait_for_scene` prints the scene it found when it times out.
- The face keeps the phase 4 counts and face/back wait longer for refills (below).

### What did not hold up

- **The plan's start values give too short rounds.** With 4 + 4 on the face and a 2 s refill the
  unhurried player is done in 44–51 s. I raised the face to 5 + 5 (phase 4's count, so the face
  has as many as before, not fewer) and the refill delay to 3.5 s on the face and 3.0 s on the back
  ("frühestens 2 s" allows more). The alternative, 4 + 4 with a 4 s refill, gives 57–72 s but an
  empty screen 22 % of the time.
- The refill delay counts from the last spawn as well as from the last departure; counting only
  from departures would put the second pimple on screen at once and make "one pimple at the start"
  meaningless.

### Open for the planner

1. Chest for a slow player: about 1.4 bursts per round (slow bot), 0.13 for the unhurried one. If
   the phone test agrees, raise the chest's `ripen_time_factor` (0.75) or its refill delay.
2. The unripe pull pimple is faint on the pink blush. A stronger outline would help if the phone
   test says so.
3. Tutorial step 5 goes on when the pimple pops **or** is crushed; it does not insist on a mistake.
4. Fled rounds still save their score as best score (old rule, unchanged).

### Not verifiable here (needs a real phone)

Readability of the bar at arm's length while both thumbs work, whether the ghost thumbs and target
circles are understood, the feel of the new zones, the pacing with a real person, sound (none yet).

### Summary

**What was built:** Phase 5. Rounds start with one pimple and refill only when there is room
(face 2, back and chest 3) and after a pause; pimples ripen more slowly; unripe ones cannot be
gripped (hint only; the old penalty and its value are gone) and the three stages look clearly
different (pop-up on ripening, countdown ring when overripe). The thumb bar sits fixed under a
restyled HUD, always visible with an idle state, as a rounded panel with thumb symbols, lock, big
word, moving arrow, pulsing and filling green zone, gliding markers, flashes, dots and plasters.
The gripped pimple gets a ring; target circles show where the thumbs go. Texts appear at the
pimple. A tutorial on the real game (8 steps, ghost thumbs, "Überspringen", "Weiter" for the
mouse) runs on the first start and from "So geht's"; "seen" is saved compatibly.
`tools/serve_phone.sh` serves a patched build on the LAN. 2442 headless checks, 7/7
`tools/checks.sh`.

**Final values:** rest 20, green 35–90, still 45, boss 45–85, squeeze 240 px; ripening 2–3 /
12–16 / 5 s; at most 2 / 3 / 3 on screen; refill 3.5 / 3.0 / 2.0 s; 120 s; face 5 / 5 / 2 / 0 / 1,
back 5 / 5 / 2 / 1 / 1, chest 5 / 5 / 3 / 2 / 1; stars 1300/2550/3850, 1500/2950/4450,
1700/3400/5100.

**What I decided myself:**

1. The refill delay counts from the last spawn or departure, whichever is later.
2. Face 5 + 5 pimples and refill 3.5 s, back refill 3.0 s (bot durations above).
3. One finger on an unripe pimple says "Noch nicht reif!" instead of "Zwei Daumen!".
4. Target circles: only for squeeze steps, 2 s, at ± 140 px; the one-thumb case comes with the
   0.5 s "Zwei Daumen!" hint for a finger on the pimple.
5. "Weiter" for touch players only on steps with nothing to do (1, 7, 8); for the mouse on all.
6. Tutorial pimples are frozen; the overripe one in step 1 keeps restarting its ring.
7. Tutorial texts beyond the plan's: "Reif oder nicht? So sehen Pickel aus.", "Schieb ihn ins
   Grün.", "Zurück! Lass beide Daumen locker.", "Beide! Drück/Zieh bis zum Plopp.", "Zieh den
   Daumen nach außen, ins Grün.", "Leg beide Daumen wieder neben den Pickel.", "Fehler kosten hier
   nichts."
8. Old saves: the tutorial counts as not seen, so an existing player gets it once.
9. Mouse players get no first-appearance hints at all.

**Please try on the phone and report back** (`tools/serve_phone.sh`, then open the printed address):

1. **Tutorial:** does each step make sense without help? Are the ghost thumbs understood? Is
   anything too slow or too wordy?
2. **The bar at a glance:** while working, can you tell within a second which thumb, which way and
   where to stop? Do you look at the bar or at the pimple?
3. **Ripeness:** without the tutorial's labels, can you tell unripe, ripe and about to burst? Is
   the pale unripe pull pimple visible enough?
4. **Pacing:** does a round feel calm? Ever more than one pimple you feel you must hurry for?
   Roughly how long are rounds on each level? Any bursts on Brust?
5. **Zones:** green 3.5–9 mm, still 4.5 mm, back under 2 mm, squeeze start 2.4 cm apart: how
   often "Zu fest!", "Falscher Daumen!", "Weiter außen ansetzen!"?
6. **Target circles and ring:** do the circles help when a grip fails? Is it always clear which
   pimple the bar belongs to?
