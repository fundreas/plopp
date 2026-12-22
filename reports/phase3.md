# Report: phase3 (PLAN.md Abschnitt 4, Phase 3 – Quetschen und Ziehen)

## Progress

Status: done
- [x] Input split: touch vs. mouse (emulate touch off, emulated mouse ignored)
- [x] Gesture grip in Game (pairing, direction, pressure, release, wrong gesture, lone finger)
- [x] Pimple: gesture press, required gesture, deformation, arrows
- [x] Hints (new texts, wrapping), fled = 0 stars, spots fade
- [x] Balancing values in data/balancing.tres
- [x] Tests: 953 checks (logic, gestures, routed touch + mouse)
- [x] Bot simulation with gestures (60–90 s held, intervals unchanged); mutation check 7/7 caught
- [x] Screenshots looked at (finger marks added, boss hint broken after "Boss!")
- [x] README.md, CLAUDE.md, assets/README.md
- [x] Exit checks (tools/checks.sh --clean 7/7, curl) + report

Now: fertig, tools/checks.sh --clean grün (7/7), 953 Logik-Checks grün

## Report for revision 1

Task: PLAN.md section 4, the new Phase 3 "Quetschen und Ziehen" (two-finger squeeze and pull on a
touchscreen, hold with the mouse), including its two small items (0 stars for a fled round, red
spots fade), with the notes from the prompt. Prompt-driven task, no plan file. Phase 4 (Politur)
untouched. PLAN.md was already changed in the working tree when I started (the new phase); I did
not edit it.

Counts: before (`reports/phase2.md`) 7 checks in `tools/checks.sh`, 710 logic/flow checks. After:
still 7 checks in `tools/checks.sh` (the new tests run inside the logic/flow step), **953
logic/flow checks**, all passing (pimples 161, game 533, gestures 155 in the new suite, flow 103,
plus 1 for the real save file).

### What was built

| Area | Files |
|---|---|
| Touch and mouse apart: "emulate touch from mouse" off, emulated mouse events ignored, mouse handled directly | `project.godot`, `scripts/game.gd` (`_unhandled_input`) |
| Finger tracking, pairing, gesture decision, pressure, release, wrong gesture, "Zwei Finger!", swipe, mouse hold | `scripts/game.gd` |
| Gesture pressure formula, gesture order of deep one and boss, all new values | `scripts/resources/balancing.gd`, `data/balancing.tres` |
| Gesture press (pressure set from outside, only up, auto "zu fest" at 1.0), required gesture, deformation along the finger axis, arrows, fading spots | `scripts/pimple.gd` |
| New hints (touch) and the old ones for the mouse, word wrap of floating texts | `scripts/game.gd`, `scripts/autoload/game_state.gd` (`uses_mouse`) |
| Fled round: 0 stars, no unlock | `scripts/game.gd` (`end_level`) |
| Tests: new suite for gestures, routed touch + mouse, adapted old tests | `tests/test_gestures.gd` (new), `tests/test_base.gd`, `test_pimples.gd`, `test_game.gd`, `test_flow.gd`, `test_suite.gd` |
| Screenshots of the phase 3 states (with finger marks) | `tools/screenshots.gd` |
| Docs | `README.md`, `CLAUDE.md`, `assets/README.md` |

How it works:

- **Input split.** `input_devices/pointing/emulate_touch_from_mouse` is off (the project default,
  so the line is gone from `project.godot`). A real mouse arrives as `InputEventMouseButton`/
  `MouseMotion` and goes to `Game.handle_mouse_button(pressed, pos)`/`handle_mouse_motion(pos)`.
  A touch arrives as `InputEventScreenTouch`/`ScreenDrag` and goes to `Game.handle_touch`/
  `handle_drag` as before; Godot still makes up mouse events from the first touch
  (`emulate_mouse_from_touch` stays on), which is what lets the buttons work with touch. `Game`
  ignores those (`event.device == InputEvent.DEVICE_ID_EMULATION`). Checked for the Web build: the
  4.7.2 template's `index.js` calls `preventDefault()` on `touchstart/move/end`, so the browser
  sends no compatibility mouse events after a touch, and `index.html` has `touch-action: none`
  and `user-scalable=no`. Buttons work with both (routed tests: taps and real clicks).
- **Fingers.** `Game` tracks at most two fingers. While a pimple is in work (grip, swipe or mouse
  hold) a new finger is ignored and not tracked; a third finger is always ignored.
  - First finger down: on a blackhead it starts the swipe (unchanged). On another pressable pimple
    it starts the 0.5 s timer for "Zwei Finger!" (no penalty, once per finger).
  - Second finger down: if the fingers are at least 100 px apart, the pressable non-blackhead
    pimple nearest to their midpoint within 90 px (boss 120 px) is gripped
    (`Pimple.begin_press(mid, false)`: no time fill). If no grip forms and the finger landed on a
    blackhead, it swipes; otherwise nothing.
  - The grip remembers the start distance. Once the distance changed by 20 px, the gesture is
    decided (smaller: squeeze, bigger: pull) and stays for this grip. A pimple that needs the
    other gesture lets go at once (`cancel_press`) and shows "Quetschen!"/"Ziehen!" (the gesture
    it needs), no penalty. Otherwise `Balancing.gesture_pressure()` gives the pressure
    (squeeze: shrink / (0.45 × start), pull: growth / 160 px) and `Pimple.raise_pressure()` keeps
    the maximum; at 1.0 the pimple releases itself ("zu fest", or Aua if unripe).
  - One of the two fingers up: below 0.1 it is a cancel (nothing happens), from 0.1 up the usual
    `release()` judges it (zones, unripe, boss phases, deep reset, all shared code).
  - After any end of a grip the fingers stay down, but a new grip needs a finger to go down again.
- **Mouse.** Press on any pressable pimple: the old hold (pressure over 1.5 s, auto "zu fest" at
  1.0, release judges, also below 0.1), whatever gesture the pimple wants; a held blackhead is
  swiped by moving the mouse.
- **Pimple** stays free of input: it gets a pressure, a gesture and the finger axis angle (only
  for the look). `required_gesture()` comes from `Balancing.deep_gestures` (squeeze, pull) and
  `boss_gestures` (squeeze, pull, squeeze) by `hits_done`, so "zu schwach" on the deep one (which
  already reset `hits_done`) brings back the squeeze.
- **Look.** While a gesture presses it, the body is scaled along the finger axis: squeeze
  narrower (× 1 − 0.45 p) and taller (× 1 + 0.5 p), pull wider (× 1 + 0.6 p) and flatter
  (× 1 − 0.35 p); the ring stays round. The mouse hold keeps the old uniform growth. Deep ones and
  the boss show two arrows left and right while not pressed: yellow, pointing at the pimple for a
  squeeze; blue, pointing away for a pull (36 px long, 18 px heads, dark outline). They switch
  with `hits_done`.
- **Hints.** First appearance, touch: "Quetschen oder ziehen!" (normal), "Wischen!", "Erst
  quetschen, dann ziehen!", "Boss!" + line break + "Quetschen, ziehen, quetschen!". With a mouse
  (`GameState.uses_mouse`, set by the last real click or touch) the phase 2 hints stay
  ("Zweimal!", "Boss! Dreimal!", none for normal pimples). All floating texts are wrapped between
  words to `min(screen width, 720) − 16` px (`Game.text_width()`), so no text is wider than
  704 px; the longest hint is two lines.
- **Fled = 0 stars.** `end_level` gives 0 stars for `FLED`; the score is still handed on and saved
  as best score (as in phase 2), the stars are not, so nothing unlocks.
- **Spots fade.** The red spot of a "zu fest" pop or a burst stays 4 s, fades over 2 s, then the
  node is freed (which also frees the space for new spawns).

### Final gesture values (`data/balancing.tres`, all as in the plan)

| Key | Value | Meaning |
|---|---|---|
| `grip_max_center_distance` | 90 px | midpoint of the fingers to the pimple, inclusive |
| `grip_max_center_distance_boss` | 120 px | the same for the boss |
| `grip_min_finger_distance` | 100 px | fingers at least this far apart, inclusive |
| `gesture_decide_distance` | 20 px | distance change that decides squeeze/pull, inclusive |
| `squeeze_full_fraction` | 0.45 | squeeze: full pressure at 45 % of the start distance |
| `pull_full_distance` | 160 px | pull: full pressure at 160 px more |
| `gesture_min_pressure` | 0.1 | below: lifting does nothing |
| `lone_finger_hint_time` | 0.5 s | "Zwei Finger!" |
| `deep_gestures` | squeeze, pull | per perfect press |
| `boss_gestures` | squeeze, pull, squeeze | per phase |
| `spot_time` / `spot_fade_time` | 4 s / 2 s | red spots |

Everything from phase 1 and 2 is unchanged (zones, points, Aua, ripening, levels, intervals).
`pressure_fill_time` 1.5 s now only applies to the mouse.

What these values mean in pixels (useful for the phone test; 720 base px are the phone's width,
about 10 px per mm on a typical phone):

| | Start 100 px | Start 150 px | Start 200 px | Start 300 px |
|---|---|---|---|---|
| Squeeze: pressure right at the 20 px decision | 0.44 | 0.30 | 0.22 | 0.15 |
| Squeeze: perfect zone 0.60–0.85 (shrink in px) | 27–38 (11 wide) | 41–57 (17) | 54–77 (23) | 81–115 (34) |
| Squeeze: boss phase 3, 0.70–0.80 | 31.5–36 (4.5) | 47–54 (7) | 63–72 (9) | 95–108 (13.5) |
| Pull (any start): pressure at the decision 0.125; perfect 96–136 px (40 wide); boss phase 3 112–128 px (16 wide) | | | | |

### Bot simulation (scratch script, not in the repo)

Real `Game` through `advance()`, `handle_touch()` and `handle_drag()`, 60 steps per second,
30 seeds per bot and level. Bots grip with two fingers: start distance 180–260 px, finger axis
within ±0.4 rad of horizontal, midpoint up to 25 px off the pimple; they move one finger at a
constant speed and lift it once the ring shows their target pressure. New for all bots: 0.4 s
pause between two actions (lifting, finding the next pimple, putting fingers down); without it
*hektisch* fled after 2–5 s, because a gesture takes 0.2–0.4 s instead of the 0.75–1.4 s fill.

- *gut*: 0.4 s after a pimple becomes ripe (blackhead/boss: after spawn or the last try), the
  gesture the pimple needs (squeeze when any is fine), 250 px/s, target 0.70–0.72 (overshoot one
  step at most, still inside the boss's 0.70–0.80), swipes 100 px in 0.25 s.
- *gelegentlich*: 1.5 s reaction, 150–300 px/s, target 0.55–0.90, the wrong gesture in 15 % of
  the grips on deep ones and the boss (then tries again), random gesture on normal ones, swipes
  60–130 px in 0.3–0.8 s.
- *hektisch*: grips anything at once (unripe too), random gesture, 200–400 px/s, target
  0.5–0.95, taps blackheads.

| Level | Bot | Duration (s) | Points | Stars 0/1/2/3 | End | Grips / wrong gesture |
|---|---|---|---|---|---|---|
| Gesicht | gut | 60/60/61 | 4900/4900/4900 | 0/0/0/30 | 30 DONE | 390 / 0 |
| | gelegentlich | 64/73/90 | 1550/2075/3400 | 0/24/6/0 | 29 DONE, 1 TIME_UP | 600 / 48 |
| | hektisch | 9/10/13 | 50/300/450 | 30/0/0/0 | 30 FLED | 372 / 0 |
| Rücken | gut | 60/60/62 | 6450/6550/6600 | 0/0/0/30 | 30 DONE | 480 / 0 |
| | gelegentlich | 63/73/90 | 1775/2650/5375 | 0/23/6/1 | 29 DONE, 1 TIME_UP | 677 / 53 |
| | hektisch | 9/12/18 | 0/200/550 | 30/0/0/0 | 30 FLED | 410 / 62 |
| Brust | gut | 61/61/62 | 7450/7550/7600 | 0/0/0/30 | 30 DONE | 540 / 0 |
| | gelegentlich | 65/72/90 | 2000/3150/4825 | 0/27/3/0 | 29 DONE, 1 TIME_UP | 736 / 59 |
| | hektisch | 8/14/17 | 100/350/825 | 30/0/0/0 | 30 FLED | 469 / 87 |

(Durations and points as min/median/max.) Every round a bot does not flee from lasts 60–90 s, so
the spawn intervals stay as they are (5.8 / 4.8 / 4.5 s). *gut* now ends at 60–62 s (phase 2:
62–64 s) because a gesture is quicker than the hold; it is at the lower edge, still inside. The
star spread is the same picture as in phase 2: *gut* always 3, *gelegentlich* mostly 1, *hektisch*
flees with 0 (which now is 0 by rule anyway). Wrong gestures cost nothing, so the 15 % mistakes of
*gelegentlich* cost only time.

### Verification

**Tests** (953 checks; new or changed):

- `test_pimples.gd`: both pressure formulas at exact values (squeeze 200→155 = 0.5, 400→292 =
  0.6, 100→82 = 0.4, capped at 1, wrong direction 0; pull 200→280 = 0.5, 120→216 = 0.6, 300→436
  = 0.85, capped, wrong direction 0, undecided 0); required gesture per type and stage (normal
  any; deep squeeze, pull, back to squeeze after "zu schwach"; boss squeeze, pull, squeeze; list
  lengths match `deep_presses` and the boss phases); gesture press: no time fill, pressure never
  drops, 0.99 goes on, 1.0 releases "zu fest", cancel resets the gesture, a blackhead takes no
  pressure; spots of "zu fest" and burst still there at 3.9 s and 5.9 s, gone after 6 s.
- `test_gestures.gd` (new): pairing limits (midpoint 90 px below, left and diagonal grip, 91 px
  not; boss 120 px yes, 121 px no; fingers 100 px yes, 98 px no; nothing grips by moving fingers
  into place, a finger going down again does; popped pimples and blackheads are never gripped;
  the nearer of two pimples in range wins); direction (19 px either way undecided with pressure 0,
  20 px squeeze = 20/90, 20 px pull = 20/160, a squeeze stays a squeeze, a diagonal grip and its
  axis angle); pressure never drops when fingers move back; release at 0.089 and 0.098 does
  nothing (no Aua, combo kept, no text), at exactly 0.1 "Zu schwach"; unripe undecided free,
  unripe at 0.3 Aua +10; every judging edge through a gesture, squeeze and pull, on quarter-pixel
  steps around 0.60 and 0.85 (also overripe), and the same for every boss phase with its own
  gesture and zone (below → TOO_WEAK, at min/max → hit or pop, above → TOO_HARD); full pressure
  (pull 0.99 holds, 1.0 pops at once, nothing after; unripe squeezed to 1.0 gives Aua); deep one by
  gesture (50, then 200 × 1.5; "zu schwach" pull resets to squeeze with Aua +5; too hard pops);
  boss by squeeze/pull/squeeze (150, 225, 300); wrong gesture on the deep one in both stages and on
  each boss phase (grip ends, needed-gesture hint, no Aua/points/combo change, phase kept, same
  fingers do not grip again); "Zwei Finger!" (not at 0.45 s, at 0.55 s, once, no penalty; not
  when a second finger comes; not next to the pimple); a third finger (no effect while gripping,
  never pairs when two fingers are down without a grip); the swipe unchanged with a second finger
  ignored, a tap still "Wischen!" with Aua +5; the mouse hold on normal, deep, boss (each popped
  by holding 0.75 × 1.5 s, texts "Perfekt! +100", "Perfekt! +200", "Boss erledigt! +150"),
  held to 1.0 "zu fest", a short click judged "zu schwach" as before, mouse swipe of a
  blackhead; level end during a grip lets go.
- `test_game.gd`: the old "first touch wins" became "one pimple in work": the mouse holds one,
  two fingers on another are ignored, and the other way round; hints for touch and mouse, every
  hint at most 704 px wide and at most two lines; fled with a three-star score gives 0 stars,
  keeps the score, saves no stars, Rücken stays locked, banner "Er ist geflüchtet!"; the back
  twitch test now squeezes the boss with two fingers before the twitch and checks that the twitch
  does not change the pressure (it only depends on the finger distance) and that the squeeze is
  judged normally afterwards. The rest of the old tests now use the mouse hold
  (`_pop_with_mouse`).
- `test_flow.gd`: real `InputEventScreenTouch`/`ScreenDrag` with two touch indices through
  `Input.parse_input_event`: one finger presses nothing (and the mouse event Godot makes up from
  it does not either, `uses_mouse` turns false); a squeeze with indices 0/1 (pressure 0.72 ± 0.01,
  pop, 100 points); a vertical pull with indices 3/5 (0.69, pop); a deep one squeezed loose, a
  wrong squeeze ("Ziehen!"), then pulled out (50 + 300). Real `InputEventMouseButton`/
  `MouseMotion`: two holds pop a deep one (same points as the gestures), a mouse drag swipes a
  blackhead, `uses_mouse` turns true. The scene flow now presses "Nochmal", "Menü" and "Zurück"
  with real mouse clicks and the other buttons with touches. The old single-touch press test was
  removed.

**Mutation check** (scratch copy of the project, all changes at once, then the min-pressure one
alone): emulated mouse not ignored, squeeze formula divided by the current instead of the start
distance, decision at `<=` 20 px, fled keeps its stars, spots never fade, release threshold
`<=` 0.1, midpoint limit exclusive → 60 checks failed, each mutation caught by at least one
(the threshold alone: 3 failures).

**Screenshots** (`tools/screenshots.gd`, windowed on a portrait Weston `wayland-1`, saved at
720×1280), all looked at. In the gesture shots the tool draws grey circles where the fingers are
(only in the screenshots; there are no thumbs on a screenshot):

| File | Shows |
|---|---|
| `reports/phase3_squeeze.png` | squeeze in progress at 0.72: pimple narrow and tall between the two finger marks, ring with marker in the green zone |
| `reports/phase3_pull.png` | pull on a slant at 0.7 on an overripe pimple: wide and flat along the finger axis, ring |
| `reports/phase3_back_hints.png` | "Boss!" / "Quetschen, ziehen, quetschen!", "Erst quetschen, dann ziehen!", "Quetschen oder ziehen!", "Wischen!", arrows on deep ones and boss |
| `reports/phase3_arrows.png` | deep one in stage 1 (yellow arrows inward, two white pips) and stage 2 (blue arrows outward, one green pip), boss with squeeze arrows |
| `reports/phase3_wrong_gesture.png` | "Quetschen!" over the tight deep one that was pulled, "Ziehen!" over the loose one that was squeezed, nothing else changed |
| `reports/phase3_boss_arrows_pull.png` | boss after phase 1: blue arrows outward, first pip green |
| `reports/phase3_boss_arrows_squeeze.png` | boss after phase 2: yellow arrows inward again |
| `reports/phase3_boss_narrow_ring.png` | boss phase 3 squeezed at 0.74: narrow green zone, deformed boss, finger marks |
| `reports/phase3_two_fingers.png` | "Zwei Finger!" over a pimple a single finger rests on |
| `reports/phase3_spots_fading.png` | Brust: a fresh red spot and older ones fading |
| `reports/phase3_result_fled.png` | "Er ist geflüchtet!", 3000 points, 0 stars |
| `reports/phase3_face_hint.png`, `_blackhead_swipe.png`, `_face_*`, `_back_*`, `_chest*`, `_menu.png`, `_level_select.png`, `_result_next.png`, `_result_nix.png`, `_face_zones.png` | the phase 2 states, unchanged in look |

Fixed after looking: the boss hint first wrapped as "Boss! Quetschen, ziehen," / "quetschen!";
it now has an explicit break after "Boss!" (the wrapper keeps given breaks). Without finger marks
the squeeze and pull shots did not show where the fingers were; the tool draws them now. Known
and unchanged from phase 2: at the start of a round up to three hints appear at once and can
overlap (three pimples spawn together); floating texts in later shots are leftovers.

**Web export and static server**: `tools/checks.sh` exports to `build/web/`; the pack contains no
`tests/` (no `test_gestures`, no `res://tests/` in `index.pck`). `python3 -m http.server 8765` in
`build/web`, curl:

```
/ 200 text/html 5442
/index.html 200 text/html 5442
/index.wasm 200 application/wasm 39514754
/index.pck 200 application/octet-stream 437456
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
test_pimples.gd: 161 checks, 0 failed
test_game.gd: 533 checks, 0 failed
test_gestures.gd: 155 checks, 0 failed
test_flow.gd: 103 checks, 0 failed
953 checks, 0 failed
--- PASS: Logic and flow tests (tests/run_tests.gd)
=== gdlint ===
Success: no problems found
--- PASS: gdlint
=== gdformat --check ===
23 files would be left unchanged
--- PASS: gdformat --check
=== Web export ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
build/web/index.html: 5442 bytes
build/web/index.wasm: 39514754 bytes
build/web/index.pck: 437456 bytes
build/web/index.js: 279815 bytes
--- PASS: Web export
All checks passed.
```

### What changed that the prompt did not say

- `GameState.uses_mouse` (set in `GameState._input` by the last real click or touch) chooses the
  first-appearance hints: a mouse player would otherwise be told to squeeze and pull, which the
  mouse cannot. Touch is the default, so a phone never sees the mouse hints.
- New public calls on `Game`: `handle_mouse_button`, `handle_mouse_motion`, `grip_target`,
  `is_holding`, `text_width`; on `Pimple`: `required_gesture`, `accepts_gesture`, `set_gesture`,
  `raise_pressure`, `fill_by_time`, `gesture`, `gesture_angle`, and `begin_press` got a second
  parameter (`by_time`, default true). On `Balancing`: `enum Gesture`, `gesture_pressure`,
  `gesture_at`.
- The gesture order of the deep one and the boss is data (`deep_gestures`, `boss_gestures` in
  `balancing.tres`), not code, so it can be changed after the phone test like the numbers.
- Visual constants in code, not balancing (drawing, like the ring in phase 1): deformation
  factors 0.45/0.5 (squeeze) and 0.6/0.35 (pull), arrow sizes and colours, text margin 8 px.
- `project.godot` lost its `[input_devices]` section: "emulate touch from mouse" off is the
  default, and the editor would drop an explicit `false`.
- `tests/test_gestures.gd` is a new suite (`test_game.gd` is at 576 lines, the gesture tests
  would have pushed it near gdlint's 1000-line cap).
- `tools/screenshots.gd` draws finger marks in the gesture shots, and adds a fled result shot.

### What did not hold up

- **"Below 0.1 nothing happens" almost never applies to a squeeze.** The pressure is 0 until the
  gesture is decided at 20 px, and at that moment a squeeze already has 20 / (0.45 × start): 0.44
  from 100 px, 0.22 from 200 px. It only drops under 0.1 for start distances over 444 px. So in
  practice "nothing happens" means "lifted before the 20 px decision" (pressure 0). Pull is
  0.125 at the decision, also above 0.1. Tested as specified (including a 500 px squeeze); it
  works, but the threshold has little effect with these numbers.
- **The squeeze's perfect window shrinks with the start distance**: 11 px wide from 100 px apart,
  4.5 px for the boss's last phase. The pull's window is fixed (40 px, boss last phase 16 px).
  Close thumbs make squeezing much harder than pulling. See the table above; to be judged on the
  phone.
- Weston: as in phase 2, `wayland-0` is landscape; I started a portrait Weston on `wayland-1` for
  the screenshots and stopped it afterwards. My `pkill -f` once more matched its own shell
  (exit 144, harmless; the server was stopped).

### Open for the planner

1. The two points above (0.1 threshold vs. 20 px decision; squeeze window depends on the start
   distance). Possible levers if the phone test agrees: a smaller `gesture_decide_distance`, or a
   fixed squeeze distance like the pull's 160 px instead of 45 % of the start.
2. A finger that goes down on a blackhead swipes at once, also when the player meant to put a
   thumb next to a neighbouring pimple (pimples are at least 132 px apart, thumbs can be 100 px
   from the pimple they grip). For the second finger, pairing is tried first, so this only hits
   the first finger. Watch on the phone whether stray swipes happen.
3. *gut* ends at 60–62 s now (lower edge of 60–90 s). Not changed, since it is inside.
4. Fled rounds still save their score as best score (phase 2 rule); only the stars are 0.

### Not verifiable here (needs a real phone)

- Two simultaneous touches in Android Chrome and iOS Safari reaching Godot as two indices, and no
  pinch-zoom or page scroll while two thumbs move (`touch-action: none` and `user-scalable=no`
  are in the exported `index.html`; iOS Safari has its own `gesturestart` handling that may still
  zoom).
- Everything about distances and feel (see the last section of the summary).
- That the arrows are readable under the thumbs (they hide while pressing) and that the
  deformation is visible around the thumbs.
- Everything from the phase 1/2 lists (save in IndexedDB, wasm load time, audio unlock).

### Summary

**What was built:** Phase 3 from PLAN section 4. On a touchscreen a pimple is gripped by two
fingers around it (midpoint ≤ 90 px, boss 120 px; fingers ≥ 100 px apart) and squeezed or pulled;
the gesture is decided after 20 px, the pressure comes from the finger distance (squeeze: 45 % of
the start distance, pull: 160 px), only goes up, pops "zu fest" at 1.0 and is judged with the old
zones when a finger lifts (below 0.1: nothing). Normal pimples take either gesture; the deep one
wants squeeze then pull, the boss squeeze, pull, squeeze, shown by arrows that switch with the
stage; a wrong gesture ends the grip with "Quetschen!"/"Ziehen!" and no penalty. One finger on a
pimple shows "Zwei Finger!" after 0.5 s; the blackhead swipe is unchanged; extra fingers are
ignored. The pimple deforms along the finger axis while the ring shows the pressure. The mouse
keeps the hold-to-fill mechanic for every pimple; touch and mouse are told apart, buttons work
with both. New hints wrap to the screen width. A fled round gives 0 stars and unlocks nothing,
red spots fade after 4 + 2 s. 953 headless checks (pairing, direction, formulas, every judging
edge through a gesture, wrong gestures, routed two-finger touch and real mouse events), all
`tools/checks.sh --clean` steps green, Web export served and fetched, bots 60–90 s per round.

**Final gesture values:** as in the plan, unchanged: 90 / 120 px midpoint, 100 px finger
distance, 20 px decision, squeeze 45 % of the start, pull 160 px, 0.1 minimum, 0.5 s hint;
deep squeeze → pull, boss squeeze → pull → squeeze; spots 4 s + 2 s fade (table above).

**What I decided myself** (simplest reading where the plan leaves it open):

1. Pairing happens only when a finger goes down (second finger, or a new finger next to one
   still resting), never by moving fingers into place. All limits are inclusive.
2. A second finger first tries to pair; only if that fails and it is on a blackhead does it
   swipe. A first finger on a blackhead always swipes.
3. While a pimple is in work (grip, swipe, mouse hold) new fingers are ignored and not counted
   later either; never more than two fingers count, also when the two did not form a grip.
4. The pressure stays 0 until the gesture is decided; the decision includes the first 20 px
   (squeeze from 200 px starts at 0.22). The gesture is fixed for the grip; moving back neither
   lowers the pressure nor flips the gesture.
5. Wrong gesture: the hint names the gesture the pimple needs. Combo, Aua and points unchanged.
6. The 0.1 rule is for touch only; the mouse keeps judging every release as in phase 1/2.
7. "Zwei Finger!": only for a finger that goes down alone on a pressable non-blackhead pimple
   (within its touch radius), once per finger, cancelled by a second finger or by a grip.
8. Unripe pimples can be gripped; from 0.1 up the release gives the usual Aua, at 1.0 too.
9. Mouse players get the phase 2 hints, touch players the new ones (`GameState.uses_mouse`).
   The arrows show in both cases (they also tell the stage).
10. Arrows: horizontal on both sides (thumbs left and right), yellow inward for squeeze, blue
    outward for pull, hidden while the pimple is pressed, also on an unripe deep one.
11. Deformation factors and the rotation along the finger axis; the ring stays round.
12. Floating texts wrap between words at `min(width, 720) − 16` px; the boss hint has a fixed
    break after "Boss!".
13. Fled: 0 stars, score still counts as best score; spots: 4 s visible, 2 s fade, then removed.
14. Bots: 0.4 s pause between actions (see above).

**What can only be judged on a real phone — please try with two thumbs and report back:**

Distances in base pixels; 720 px are the width of the phone, so on a usual phone about 10 px are
1 mm (100 px ≈ 1 cm).

1. **Grip.** Put both thumbs left and right of a normal pimple, as feels natural. Does the ring
   appear right away? If it often does not: were the thumbs very close together (needs ≥ 100 px ≈
   1 cm between the touch centres) or off to one side (midpoint ≤ 90 px ≈ 9 mm from the pimple)?
   Report roughly how far apart your thumbs naturally land (e.g. "a finger's width between them"
   or in mm), and whether the boss grip (12 mm) feels different.
2. **Accidental decision.** When you only put the thumbs down and lift them again without moving,
   does it ever say "Zu schwach" or "Quetschen!"/"Ziehen!"? That means thumbs wobble more than
   20 px (2 mm) when landing; say how often.
3. **Squeeze vs. pull feel.** Squeeze 10 normal pimples and pull 10. Count roughly how many end in
   green, how many "Zu schwach", how many "Zu fest". Is the squeeze too sensitive (jumps into red)
   when the thumbs start close? Is the pull too long (needs 160 px ≈ 1.6 cm more for full)?
4. **Deep one and boss.** Can you read the arrows before your thumbs cover them? Does "erst
   quetschen, dann ziehen" make sense from the arrows alone? Is the boss's last squeeze (green
   zone 0.70–0.80) possible, and in how many tries?
5. **Single finger and blackheads.** Does "Zwei Finger!" pop up when you did not mean to (e.g.
   while placing the second thumb slowly, > 0.5 s)? Does a thumb ever start a blackhead swipe by
   accident when you meant to grip the pimple next to it?
6. **Browser.** Does the page zoom, scroll or show anything (selection, menu) when two thumbs move
   on the game (especially in iOS Safari)? Do the buttons react to a single tap?
7. **Length.** Do rounds still feel like 60–90 s?

With the start distance you report (point 1) and the green/red counts (point 3) I can set
`squeeze_full_fraction`, `pull_full_distance`, `gesture_decide_distance` and the grip limits in
`data/balancing.tres` without code changes.
