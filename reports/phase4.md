# Report: phase4 (PLAN.md Abschnitt 4, Phase 4 – Daumenarbeit)

## Progress

Status: done
- [x] Balancing + level data: old pressure values out, thumb values in
- [x] Pimple: step sequence, progress, mistakes, crush, sore spot, look
- [x] Game: per-thumb travel, grip, steps, rest, mistakes, sore spots, blackhead-under-thumb, mouse hint
- [x] Thumb bar (ThumbBar node): halves, zones, markers, dots, word cue, "Zurück!" state
- [x] Character: forced cry (scream); SoundManager "scream"
- [x] Tests rewritten: test_pimples, test_game, test_thumbs (was test_gestures), test_flow; 2182 checks green
- [x] Bot simulation (5 bots × 3 levels × 30 seeds): counts 5+5 kept, intervals 6.0/5.0/4.8 s, thresholds 25/50/75 %
- [x] Screenshots (37) looked at; fixed: bar overflow, bar dots over the pimple, 3-step face shots, pop text anchor, arrow gap
- [x] README.md, CLAUDE.md, assets/README.md; mutation check 14/14 caught
- [x] Exit checks (tools/checks.sh --clean 7/7, curl) + report

Now: fertig, tools/checks.sh --clean grün (7/7), 2182 Logik-Checks grün

## Report for revision 1

Task: PLAN.md section 4, Phase 4 "Daumenarbeit", with the notes from the prompt. Prompt-driven
task, no plan file. PLAN.md was already changed in the working tree when I started (Phase 4 added,
Politur moved to Phase 5); I did not edit it. Nothing committed.

Counts: before (`reports/phase3.md`) 7 checks in `tools/checks.sh`, 953 logic/flow checks. After:
still 7 checks in `tools/checks.sh`, **2182 logic/flow checks**, all passing (pimples 1206, game
618, thumbs 254, flow 103, plus 1 for the real save file). Most of the pimple count is the step
sequence check over 40 seeds per type.

### What was built

| Area | Files |
|---|---|
| Old mechanic removed: pressure, ring, perfect zones, boss zone lists, time fill, mouse hold, gesture choice, wrong-gesture hint, their values and tests | `scripts/pimple.gd`, `scripts/game.gd`, `scripts/resources/balancing.gd`, `data/balancing.tres`, all tests |
| New values (thumb steps, mistakes, sore spots, points) | `scripts/resources/balancing.gd`, `data/balancing.tres` |
| Squeeze and pull pimples instead of "normal", steps per pimple per level, new counts, intervals, thresholds | `scripts/resources/level_data.gd`, `data/levels/*.tres` |
| Pimple: step sequence, STEP/RETURN phases, dwell, mistakes, crush, unripe, sore spot, look | `scripts/pimple.gd` |
| Game: thumb travel, grip with left/right, squeeze room, steps through the pimple, mistakes, sore spot touches, blackhead under a thumb, mouse hint, points | `scripts/game.gd` |
| The thumb bar | `scripts/thumb_bar.gd` (new), `scenes/game.tscn` (`%ThumbBar`) |
| Scream: forced cry image, stronger shake | `scripts/character.gd` |
| Sound name `scream` | `scripts/autoload/sound_manager.gd` (doc), `assets/README.md` |
| Tests | `tests/test_base.gd`, `test_pimples.gd`, `test_game.gd`, `test_thumbs.gd` (new, replaces the untracked phase 3 `test_gestures.gd`), `test_flow.gd`, `test_suite.gd` |
| Screenshots | `tools/screenshots.gd` |
| Docs | `README.md`, `CLAUDE.md`, `assets/README.md` |

How it works:

- **Types.** `Pimple.Kind` is now `SQUEEZE, PULL, BLACKHEAD, DEEP, BOSS`. A squeeze or pull pimple
  has `LevelData.steps_per_pimple` steps (2 face, 3 back and chest), all of its motion; the deep
  one and the boss take their motions from `Balancing.deep_motions` (squeeze, squeeze, pull, pull)
  and `boss_motions` (3 × squeeze, 3 × pull). Every step except the last is rolled left or right
  at random (`Pimple.Thumb`), the last is always `BOTH`.
- **Grip.** As in phase 3 (two fingers, midpoint within 90 px, boss 120 px, at least 100 px
  apart, only when a finger goes down). New: the finger further left on the screen is the left
  thumb; if the pimple's current step is a squeeze and the fingers are less than 280 px apart,
  there is no grip and "Weiter außen ansetzen!" shows (no penalty).
- **Travel.** When the grip forms, the game stores for each thumb where it is and the unit vector
  from there to the pimple. Travel is the finger's movement from that point along that vector, in
  screen space: toward the pimple counts for squeeze steps, away from it for pull steps (sign
  flips with the current step's motion). The figure moving under the thumbs (shake, back twitch)
  changes nothing, because neither the start point nor the direction follows it.
  `Pimple.set_travel(left, right, angle)` gets the two numbers on every drag.
- **Steps (in `Pimple`).** In `STEP`: a thumb that should move and reaches ≥ 85 px (boss ≥ 80) is
  "zu fest"; a thumb that should hold still at |travel| ≥ 30 px is "falscher Daumen"; when every
  active marker is in green (45 ≤ t < 85, boss 55 ≤ t < 80) the dwell time runs in `advance()`,
  and after 0.12 s the step is done ("Knack!", `step_done`) or, for the last step, it pops. After
  a step and after a mistake the phase is `RETURN`: nothing is judged until both thumbs are under
  15 px, then the next step (or the same one again) is due. Mistakes keep the steps done.
- **Mistakes.** Each gives its Aua (12 / 6), breaks the combo, flashes the pimple red and makes it
  redder with a bigger halo. The third mistake on a pimple crushes it instead (−50, Aua +15, sore
  spot); the boss is never crushed and keeps taking Aua.
- **Lifting** either thumb lets go with no judging; steps and mistakes stay, the pimple ripens on.
  A new grip starts with both thumbs at rest and the due step.
- **Unripe.** A finished step on an unripe pimple gives "Aua! Noch nicht reif" (Aua +10, combo
  reset), no progress and no mistake; the thumbs have to go back as after a step.
- **Points.** Clean pop: base × combo, combo +1 (squeeze/pull 100, deep 200, boss 500). Pop after
  mistakes: half the base, no multiplier, combo untouched. Steps give no points. Burst −50,
  crushed −50, sore spot −100, score never below 0. Blackhead 75 flat.
- **Sore spots.** A burst or crushed pimple stays as a sore spot for 15 s (raw red patch with a
  pulsing ring as wide as its touch radius, 48 px; it fades in its last 3 s and is gone at 15 s).
  A finger going down within 48 px: "AUAAA!", sound `scream`, −100, Aua +20, combo reset, the cry
  image for 1.5 s whatever the Aua meter says (`Character.scream`), a shake 2.4 × as strong. That
  finger is not tracked at all, so it never counts for a grip and its drags do nothing; only a
  new touch hurts again. New pimples keep the level's distance to sore spots (in both placement
  passes, not only the first).
- **Blackhead under a thumb.** A finger on a blackhead starts the swipe as before. If a second
  finger then forms a grip on another pimple, the swipe is cancelled silently and the grip wins.
  The swipe clock (0.6 s) now starts only once the finger has moved 15 px, so a thumb resting on a
  blackhead while the other one is still on its way is never punished. If no grip forms, the
  second finger is ignored and the swipe goes on.
- **Mouse.** Menus and the blackhead swipe as before. A click on any other pimple shows "Zwei
  Daumen am Handy!" and nothing else. Mouse players get only the "Wischen!" first-appearance hint.
- **Hints (touch).** First appearance: "Daumen nach innen!", "Daumen nach außen!", "Wischen!",
  "Erst quetschen, / dann ziehen!", "Boss! / Erst quetschen, dann ziehen!". One finger resting on
  a pimple: "Zwei Daumen!" (was "Zwei Finger!").
- **The bar** (`ThumbBar`, drawn in code, 680 px wide at most, 10 px from the edges):
  - Placed above the pimple's touch area (+12 px) and at least 90 px above the higher thumb
    contact point; during a grip it only ever moves up (when a thumb comes up toward it), and it
    is clamped to the screen. Floating texts about the gripped pimple start above it.
  - Middle: a small icon of the pimple type. Left half = left thumb, right half = right thumb.
    Squeeze: a marker starts at the outer end and moves to the middle; pull: it starts next to
    the middle and moves out. The track shows travel up to 1.4 × the green end, and 12 % of that
    the wrong way at the rest end.
  - Due half: cream, thick yellow frame, grey rest band, faint chevrons in the direction to move,
    green zone, red zone behind it; marker turns green/red with the zone.
  - Other half: grey, hatched, "STILL", light band for the 30 px it may wiggle.
  - Between steps: both halves light blue, chevrons pointing back to rest, rest band blue (green
    once that thumb is back), word "Zurück!" (always, not only for the first pimples).
  - Under the track: one dot per step (green done, yellow ring = now), then three crosses that
    fill red per mistake (not for the boss).
  - Word cue "Links!" / "Rechts!" / "Beide!" over the due half for the first 3 pimples gripped in
    a round (`cue_pimples`).
- **Look of the pimple** (code, constants in `pimple.gd` like the old drawing): squeeze = round
  red bump with a white head, yellow arrows inward; pull = wide flat lilac oval with a dark core
  line and no head, blue arrows outward; deep = bigger and darker (lighter once its pull steps
  are due); boss = big with brows. Per step done it grows (up to +50 %), the head bulges and it
  wobbles more; a short swell punch on "Knack!". With the last step due it shivers. While a step
  is worked it deforms along the thumb axis (squeeze narrow/tall, pull wide/flat), shifted away
  from (squeeze) or toward (pull) the thumb that works, so a one-thumb step looks one-sided.
  Mistakes: colour toward an angry red and a red halo, both by mistakes/3; a red ring flash. Clean
  pop: 46 light + 14 yellow particles at 1.5 × speed and a widening splash ring; messy pop: 10
  small pale particles and the harmless red spot (4 s + 2 s fade, as before). Dots under each
  pimple show its steps when it is not held.

### Final values

`data/balancing.tres` (new or changed; ripening, Aua max/decay/moods, combo, blackhead distance
and time, spots unchanged):

| Key | Value | Meaning |
|---|---|---|
| `grip_max_center_distance` / `_boss` | 90 / 120 px | unchanged from phase 3 |
| `grip_min_finger_distance` | 100 px | unchanged |
| `squeeze_min_finger_distance` | 280 px | thumbs apart for a squeeze step |
| `rest_travel` | 15 px | back at rest below this |
| `green_min` / `green_max` | 45 / 85 px | green from 45 (incl.), red from 85 (incl.) |
| `boss_green_min` / `boss_green_max` | 55 / 80 px | the boss's zone |
| `still_travel` | 30 px | holding still means below this, either way |
| `step_dwell_time` | 0.12 s | time in green for a step |
| `deep_motions` | squeeze, squeeze, pull, pull | 2 + 2 |
| `boss_motions` | 3 × squeeze, 3 × pull | 3 + 3 |
| `cue_pimples` | 3 | pimples with the word cue per round |
| `aua_too_hard` / `aua_wrong_thumb` | 12 / 6 | mistakes |
| `mistakes_to_crush` | 3 | the third crushes (not the boss) |
| `points_crush` / `aua_crush` | −50 / 15 | crushed |
| `sore_spot_time` / `sore_spot_radius` | 15 s / 48 px | sore spot |
| `points_sore` / `aua_sore` | −100 / 20 | sore spot touched |
| `scream_time` | 1.5 s | forced cry image |
| `points_clean` / `points_deep` / `points_boss` | 100 / 200 / 500 | × combo when clean |
| `messy_points_factor` | 0.5 | pop after mistakes |
| `aua_unripe` | 10 | step on an unripe pimple (unchanged value) |
| `blackhead_swipe_start` | 15 px | movement that starts the 0.6 s swipe clock |

Removed: `pressure_fill_time`, `perfect_min/max`, `aua_too_weak`, `points_perfect`,
`points_too_hard`, `deep_presses`, `points_deep_hit/pop`, `boss_perfect_min/max`,
`points_boss_phase`, `gesture_decide_distance`, `squeeze_full_fraction`, `pull_full_distance`,
`gesture_min_pressure`, `deep_gestures`, `boss_gestures`; `Balancing.Outcome`, `Gesture`,
`judge`, `judge_in`, `gesture_pressure`, `gesture_at`, `boss_phases`.

Levels:

| | Gesicht | Rücken | Brust |
|---|---|---|---|
| Squeeze / pull / blackhead / deep / boss | 5 / 5 / 2 / 0 / 1 | 5 / 5 / 3 / 2 / 1 | 5 / 5 / 3 / 3 / 1 |
| `steps_per_pimple` | 2 | 3 | 3 |
| `spawn_interval` (was) | 6.0 s (5.8) | 5.0 s (4.8) | 4.8 s (4.5) |
| Maximum score | 5100 | 6775 | 7575 |
| Star thresholds (was) | 1300 / 2550 / 3850 (1250 / 2450 / 3700) | 1700 / 3400 / 5100 (1700 / 3450 / 5150) | 1900 / 3800 / 5700 (2000 / 4000 / 5950) |

Maximum score as in phase 2: every pimple clean, the combo never broken, the cheapest first while
the multiplier ramps up, blackheads flat, the boss last. Thresholds = 25 / 50 / 75 % of it rounded
to 50 (the test computes this from the level and balancing files, so a changed count or value
shows up as a failing check until the thresholds follow).

### Bot simulation (scratch scripts, not in the repo)

Real `Game` through `advance()`, `handle_touch()` and `handle_drag()`, 60 steps per second, 30
seeds per bot and level, final level files. Bots put the thumbs left and right of the pimple
(midpoint up to 15 px sideways and 0–40 px below it, axis within ±0.25 rad of horizontal), read
`current_thumb()`/`phase` from the pimple, move each thumb toward a target travel at a constant
speed along the line to the pimple, and pick a new target whenever steps, mistakes or phase
change: the due thumbs aim into their range, a thumb that should hold still drifts with some
probability, and in `RETURN` both aim for 0. They give up on a pimple after 8 s.

| Bot | Reaction after ripe | Speed | Target travel | Still thumb drifts | Spread squeeze / pull | Other |
|---|---|---|---|---|---|---|
| *gut* | 0.4 s | 250 px/s | 60–70 | never | 300–360 / 160–240 | avoids sore spots, swipes 100 px in 0.25 s, 0.4 s pause |
| *gemütlich* | 1.0 s | 110–160 | 55–76 | 5 %, 10–32 px | 285–360 / 160–260 | 0.9 s pause, avoids sore spots 90 % |
| *langsam* | 1.5 s | 70–110 | 55–76 | 10 %, 10–34 px | 285–360 / 160–260 | 1.2 s pause (a first-time player) |
| *gelegentlich* | 1.5 s | 150–250 | 50–92 | 15 %, 15–40 px | 240–360 / 140–260 | avoids sore spots 50 %, swipes 60–130 px in 0.3–0.8 s |
| *hektisch* | none, grips unripe ones | 300–450 | 50–110 | 40 %, 15–45 px | 220–340 / 120–240 | never avoids sore spots, taps blackheads |

| Level | Bot | Duration (s) | Points | Stars 0/1/2/3 | End | Mistakes / crushed / sore touched / burst / too close |
|---|---|---|---|---|---|---|
| Gesicht | gut | 63/63/64 | 5100/5100/5100 | 0/0/0/30 | 30 DONE | 0 / 0 / 0 / 0 / 0 |
| | gemütlich | 65/67/68 | 3200/5100/5100 | 0/0/4/26 | 30 DONE | 4 / 0 / 0 / 0 / 0 |
| | langsam | 66/69/73 | 2950/5100/5100 | 0/0/9/21 | 30 DONE | 8 / 0 / 0 / 4 / 0 |
| | gelegentlich | 58/73/90 | 1375/2350/5100 | 1/19/5/5 | 27 DONE, 2 TIME_UP, 1 FLED | 97 / 1 / 4 / 4 / 115 |
| | hektisch | 4/11/17 | 0/0/250 | 30/0/0/0 | 30 FLED | 106 / 38 / 0 / 0 / 57 |
| Rücken | gut | 68/70/70 | 6225/6575/6775 | 0/0/0/30 | 30 DONE | 0 / 0 / 0 / 0 / 0 |
| | gemütlich | 70/73/74 | 4725/6575/6775 | 0/0/3/27 | 30 DONE | 4 / 0 / 0 / 0 / 0 |
| | langsam | 72/74/77 | 3175/5575/6725 | 0/2/10/18 | 30 DONE | 7 / 0 / 0 / 24 / 0 |
| | gelegentlich | 70/81/90 | 1425/2575/4925 | 1/21/8/0 | 24 DONE, 6 TIME_UP | 122 / 0 / 3 / 4 / 131 |
| | hektisch | 4/9/17 | 0/0/150 | 30/0/0/0 | 30 FLED | 115 / 42 / 0 / 5 / 54 |
| Brust | gut | 70/71/72 | 7025/7375/7575 | 0/0/0/30 | 30 DONE | 0 / 0 / 0 / 0 / 0 |
| | gemütlich | 72/75/77 | 3775/7375/7575 | 0/1/2/27 | 30 DONE | 3 / 0 / 2 / 8 / 0 |
| | langsam | 74/75/80 | 3125/5325/7575 | 0/3/17/10 | 30 DONE | 9 / 0 / 1 / 33 / 0 |
| | gelegentlich | 72/80/90 | 1775/2975/7325 | 2/23/4/1 | 27 DONE, 3 TIME_UP | 152 / 3 / 0 / 15 / 139 |
| | hektisch | 4/10/16 | 0/0/100 | 30/0/0/0 | 30 FLED | 103 / 39 / 2 / 6 / 30 |

(min/median/max; the counts are summed over the 30 rounds.) Every round a bot does not flee from
lasts 63–90 s (the one 58 s round is the one *gelegentlich* fled). With the old intervals the
counts 5 + 5 already gave 61–90 s; *gut* ended at 61 s on the face, so I lengthened the intervals
a little (5.8 → 6.0, 4.8 → 5.0, 4.5 → 4.8) for margin and slightly fewer bursts for slow players
(*langsam* on Brust: 40 → 33 bursts in 30 rounds). The pimple counts per level stay as in phase
3 (normal split into 5 squeeze + 5 pull; Rücken and Brust were 9 normal, now 10). Star spread:
fast and careful bots 3 stars, the slow one mostly 2–3, the sloppy one mostly 1, the hectic one
flees with 0 within 4–17 s (as in phases 2 and 3).

### Verification

**Tests** (2182 checks; all new or rewritten):

- `test_pimples.gd`: step sequences for every type with 2 and 3 steps over 40 seeds (motions,
  length, last step `BOTH`, the others one thumb, left and right both rolled), the levels' step
  counts, no steps on a blackhead; dwell (0.11 s no, 0.13 s yes, leaving green resets it, below
  green forever does nothing); green and red edges for squeeze, pull and boss (44.9 / 45 / 84.9 /
  85, boss 54.9 / 55 / 79.9 / 80) and red at once without dwelling; return to rest (15 px not
  back, 14.9 / −14.9 back, nothing judged while returning, one thumb out is not enough); both
  thumbs (one in green is not enough, together for 0.12 s, either one red); wrong thumb at 29.9 /
  30 / −30 for the left and for the right thumb; repeat after a mistake with progress kept; the
  third mistake crushes (also by wrong thumbs, no wrong thumb on a both step), the boss takes six
  mistakes and still pops (messy); lifting keeps steps and mistakes, ripening goes on, a new grip
  is at rest with the same step; ripening pauses while held; unripe steps hurt every time, no
  progress, then works once ripe; clean and messy pops; ripening of every type; combo multiplier;
  blackhead rules incl. the new swipe clock (resting 2 s is fine, 0.6 s after moving 15 px
  fails); ripen factor; sore spots from burst and crush (sore at 14.9 s, healed and gone at
  15 s, messy pop is not sore); spot fading; progress/inflammation/shiver values; every look
  drawn once (all types, stages, held and not, crushed, popped boss).
- `test_thumbs.gd` (new): grip limits (90/91, diagonal, boss 120/121, pull 100/98 px, moving into
  place does not grip, a finger going down again does, no grip on blackheads); nearest pimple wins;
  squeeze room (279 px: hint, no grip, no Aua; 280 px grip; pull at 120 px; deep one needs room
  for its squeeze steps, not its pull steps); the finger on the left is the left thumb whatever
  its index; travel along the slanted line to the pimple (40 toward = 40, across = 0, away =
  negative; pull counts outward); a full squeeze pimple on the back (three steps, "Knack!", pop,
  100 points, bar gone) and a pull pimple (100 × 1.5); no step without going back to rest;
  lifting and re-gripping elsewhere (no Aua, progress kept, at rest, messy 50); unripe in the game;
  bar placement over 120 grips on all three levels (on the screen, never lower than 90 px above
  the thumbs unless clamped at the top, above the pimple; pushed up by a thumb, never down);
  bar states (markers per half and direction, travel handed over, "Zurück!", next word; markers
  stay on the track for −50 / 0 / 200 px); word cue for the first three pimples gripped, also when
  gripped again; "Zwei Daumen!"; a third finger counts for nothing; blackhead under a thumb
  (resting 1 s, then a grip: no swipe, no fail, no Aua, no text; the step counts; without a grip
  the second finger is ignored and the swipe works); swipe, tap and slow swipe; mouse on every
  other type ("Zwei Daumen am Handy!", nothing pressed, no penalty) and mouse swipe; level end
  during a grip.
- `test_game.gd`: clean pops ramping to ×4, messy 50 with the combo untouched, burst; points per
  type clean and messy (100/100/200/500, 50/50/100/250, ×2 checks, texts); mistakes in the game
  (Aua 12 and 6, combo reset, texts, still held, finished messy); crushing (Aua 15 only, −50 not
  below 0, text, grip ends, sore spot; deep crushed; boss four mistakes = 4 × 12, never crushed);
  Aua and moods; one pimple in work (thumbs vs. third finger vs. mouse); sore spot touch (−100,
  Aua 20, combo, "AUAAA!", cry while the mood is neutral, once per touch, cry until 1.5 s, the
  finger is no thumb, a new touch hurts again, 1 px outside nothing, healed after 15 s, never
  below 0); new pimples keep their distance to two sore spots (60 trials); hints for touch and
  mouse (width, two lines); spawning, spacing, all end reasons and titles; stars at exactly 25/50/
  75 % of the computed maximum; level composition (counts, squeeze ≈ pull, pull count in the spawn
  order); every level played through by `_work`; the back twitch with the boss gripped (40 px
  twitch and a 40 px shake: travel stays (0, 20), no mistake, no step, then the step counts);
  chest ripening; all sound names incl. `scream` silent.
- `test_flow.gd` with real `InputEventScreenTouch`/`ScreenDrag` through `Input.parse_input_event`:
  one finger presses nothing; a full squeeze pimple with indices 0/1 (bar shows, left step, back,
  both, pop, 100, bar gone); a full pull pimple with indices 5/3 on a slant (right step, back,
  both, pop); a finger (index 2) on a sore spot (−100, "AUAAA!", cry, once per touch); a real
  mouse click on a deep one (hint, no penalty) and a real mouse swipe of a blackhead; the scene
  flow as before.

**Mutation check** (scratch copy of the project, one change at a time, full suite): dwell not
needed, rest at `<=` 15, one thumb back enough, red at `>` 85, left still at `>` 30, boss
crushable, lifting loses steps, travel follows the moving pimple, a sore-spot finger counts for a
grip, the blackhead swipe not cancelled by a grip, squeeze room ignored, messy pop with
multiplier, scream not forcing the cry image, last step not both, unripe steps progress → each
caught (1 to 261 failures). The left-thumb "still" edge was missed at first; I added the check.

**Screenshots** (`tools/screenshots.gd`, portrait Weston on `wayland-1`, saved at 720×1280; grey
circles mark where the thumbs are, captions only in the side-by-side shots), all looked at:

| File | Shows |
|---|---|
| `reports/phase4_squeeze_left.png` / `_right.png` / `_both.png` / `_back.png` | the bar on a squeeze pimple: left half lit with green/red and "Links!", right "STILL"; the mirror image with "Rechts!"; both halves lit with "Beide!"; blue "Zurück!" with arrows back to rest, one thumb back (green), one not (blue) |
| `reports/phase4_pull_left.png` / `_right.png` / `_both.png` / `_back.png` | the same on a pull pimple: markers start next to the middle and move out, red at the ends |
| `reports/phase4_types.png` | squeeze, pull, deep one, boss, blackhead side by side; squeeze and pull pimples unripe, ripe, overripe |
| `reports/phase4_progress_mistakes.png` (`_b`: 0.03 s later, for the shiver) | squeeze and pull at 0/3, 1/3, 2/3 steps (growing, bigger head/core), and with 0, 1, 2 mistakes (redder, halo) |
| `reports/phase4_last_step.png` | last step due, gripped: "Beide!", two green dots, deformed pimple |
| `reports/phase4_pop_clean.png` / `_pop_messy.png` | big splash with ring and "Plopp! +100" vs. small pale puff, red spot, "Plopp +50" |
| `reports/phase4_crushed.png` / `_sore_spot.png` / `_scream.png` | "Zerquetscht! -50" with red splatter on the new sore spot; the sore spot with its ring next to a harmless spot; a finger on it: cry image, "AUAAA!", Aua bar |
| `reports/phase4_too_close.png` / `_two_thumbs.png` / `_mouse_hint.png` | "Weiter außen ansetzen!", "Zwei Daumen!", "Zwei Daumen am Handy!" |
| `reports/phase4_face_hint.png`, `_back_hints.png`, `_blackhead_swipe.png`, `_face_*`, `_back_*`, `_chest*`, `_menu.png`, `_level_select.png`, `_result_*.png`, `_face_zones.png` | hints, swipe, moods, twitch, zones, menus and results (unchanged screens) |

Fixed after looking: the rest band for slightly negative travel ran past the bar's ends (the
track now includes that part); the bar's step dots sat on the pimple when the thumbs were level
with it (the bar now stays above the pimple's touch area); on the face (2 steps) there was no
"right" step to show, so the screenshot tool gives those pimples 3 steps; pop points rose from
the bar (which disappears with the pop) into the HUD, they now rise from the pimple; arrows sat
on swollen pull pimples (they now follow the swell, gap 12 px); the types shot had stray start
pimples in it. Known: at the start of a round up to three first-appearance hints show at once and
can overlap (as in phases 2 and 3; `back_hints` shows it with 8 pimples at once, more than a real
start); texts about the gripped pimple start above the bar and, with the bar high up, rise
through the HUD's combo line while fading.

**Web export and static server**: `tools/checks.sh` exports to `build/web/`; the pack contains no
`res://tests/` and no `test_thumbs`, and does contain `thumb_bar`. `python3 -m http.server 8765` in
`build/web`, curl:

```
/ 200 text/html 5442
/index.html 200 text/html 5442
/index.wasm 200 application/wasm 39514754
/index.pck 200 application/octet-stream 454244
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
test_pimples.gd: 1206 checks, 0 failed
test_game.gd: 618 checks, 0 failed
test_thumbs.gd: 254 checks, 0 failed
test_flow.gd: 103 checks, 0 failed
2182 checks, 0 failed
--- PASS: Logic and flow tests (tests/run_tests.gd)
=== gdlint ===
Success: no problems found
--- PASS: gdlint
=== gdformat --check ===
24 files would be left unchanged
--- PASS: gdformat --check
=== Web export ===
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org
build/web/index.html: 5442 bytes
build/web/index.wasm: 39514754 bytes
build/web/index.pck: 454244 bytes
build/web/index.js: 279815 bytes
--- PASS: Web export
All checks passed.
```

### What changed that the prompt did not say

- `tests/test_gestures.gd` (phase 3, never committed) is replaced by `tests/test_thumbs.gd`; the
  old file is gone from the tree.
- `tests/test_suite.gd` takes suite file names as user arguments (`-- test_thumbs.gd`) to run
  only those; without arguments it runs all, as `tools/checks.sh` does.
- gdlint allows 20 public methods per class. To stay under it: `Game.spawn_queue()` (unused) is
  gone, `grip_target`/`base_points` are private, the bar is reached as `%ThumbBar` (no
  `Game.thumb_bar()`), and the pimple's green zone is two read-only properties
  (`pimple.green_min`, `pimple.green_max`). `Pimple` sits at exactly 20.
- New public API: `Game.gripped()`, `thumb_travel()`, `sore_spot_at()`; `Pimple.set_travel()`,
  `set_thumbs()`, `current_thumb()`, `current_motion()`, `is_active()`, `steps_total()`,
  `is_sore()`, `progress()`, `inflammation()`, `is_trembling()`; `Character.scream()`,
  `shown_mood()`, `shake(strength)`. `Pimple.setup` got a `step_count` parameter.
- The pimple enum for thumbs is `Pimple.Thumb`, not `Side`: `Side` is a Godot global enum and an
  own `Side` silently resolves to it in signatures.
- The blackhead's swipe clock starts with the first 15 px of movement (`blackhead_swipe_start`),
  not at touch-down (see "decided myself"). A tap and a too-slow swipe still hurt.
- The phase 2/3 deep-one and boss signal `hit` is gone (`step_done` instead); steps give no points.

### What did not hold up

- **"From where it went down"** for the first thumb: I measure from where it is when the grip
  forms (the second finger going down). For the second thumb that is the same point; the first
  may have slid while the second was on its way, and measuring from its touch-down point would
  then count that slide as travel and could make a mistake before the bar even shows.
- **The 280 px squeeze start is often missed by a sloppy hand.** *gelegentlich* puts the thumbs
  240–360 px apart and got "Weiter außen ansetzen!" on about a third of its squeeze grips (115 to
  165 per 30 rounds). It costs only time, but on the phone it may feel like the grip "does not
  work". It is the plan's value; see the phone list.
- **Durations are spawn-driven for good players.** As in phase 3 the round of a good player ends
  shortly after the last spawn, so the intervals set the length; only slow or sloppy players run
  into the 90 s limit.

### Open for the planner

1. The 280 px squeeze start vs. the 100 px grip and 90 px midpoint (above). If the phone test
   shows many "Weiter außen ansetzen!", lower `squeeze_min_finger_distance` (with `green_max`
   85 px per thumb, 2 × 85 + some room ≈ 200 px would still work).
2. Bursts for slow players on Brust (about one per round for *langsam*): if the phone test agrees,
   raise `ripen_time_factor` there or the interval further.
3. Up to three first-appearance hints overlap at a round's start (old, unchanged).
4. Fled rounds still save their score as best score (phase 2/3 rule).

### Not verifiable here (needs a real phone)

- All distances and feel (the list below).
- Whether the bar is really out of the thumbs' way for every hand and grip, and readable at a
  glance while both thumbs work.
- Two simultaneous touches in Android Chrome / iOS Safari as two indices, no page zoom or scroll
  while both thumbs move (unchanged from phase 3).
- Sound (no files yet; `scream` is silent until `assets/sounds/scream.*` exists).

### Summary

**What was built:** Phase 4 from PLAN section 4. The pressure mechanic is gone. Two thumbs grip a
pimple (finger on the left = left thumb; squeeze steps need 280 px between the thumbs); the game
measures each thumb's travel from its grip point along the line to the pimple, in screen space,
and the pimple runs its rolled step sequence (left/right, last always both; 2 steps on the face,
3 on back and chest, deep 2 squeeze + 2 pull, boss 3 + 3): marker in green for 0.12 s = step,
then both thumbs back under 15 px before the next one. Red (≥ 85 px, boss ≥ 80) and a moving
"still" thumb (≥ 30 px) are mistakes (Aua 12 / 6, combo gone, redder pimple, step repeated);
the third crushes it (−50, Aua 15, sore spot), never the boss. Lifting keeps everything. Clean
pops score 100 / 200 / 500 × combo, messy ones half. Burst and crushed pimples leave sore spots
for 15 s; a finger landing on one makes him scream (−100, Aua 20, cry image 1.5 s, strong shake,
sound `scream`). A thumb on a blackhead gives way to a grip without penalty. The mouse only
swipes blackheads and says "Zwei Daumen am Handy!". A new thumb bar shows all of this above the
pimple. Pimples are drawn as round squeeze and flat pull types, swell per step, shiver before the
last one, redden per mistake and pop big when clean. Rounds last 63–90 s for every bot that does
not flee; 2182 headless checks, 7/7 `tools/checks.sh --clean`, Web build served and fetched.

**Final values:** see the two tables above. In short: rest 15, green 45–85 (boss 55–80), still
30, dwell 0.12 s, squeeze start 280 px, 3 mistakes crush, sore spot 15 s / 48 px; levels 5 + 5
squeeze/pull, intervals 6.0 / 5.0 / 4.8 s, thresholds 1300/2550/3850, 1700/3400/5100,
1900/3800/5700.

**What I decided myself** (simplest reading where the plan leaves it open):

1. Every step but the last is one thumb (left or right at random); `BOTH` only as the last step.
2. The boss's "3 + 3" is three squeeze steps then three pull steps (like the deep one's 2 + 2);
   both orders are data (`deep_motions`, `boss_motions`).
3. Travel is the projection on the line from the grip point to the pimple, for the active and
   the still thumb alike (so the bar shows exactly what is judged); "still" means |travel| < 30
   either way. The first thumb's start point is where it is when the grip forms.
4. Zone edges: rest < 15, green 45 ≤ t < 85, red ≥ 85, still < 30 ("unter"/"ab" read literally).
5. Red is judged at once; the dwell only counts while every due thumb is in green and restarts
   when one leaves. Nothing is judged while returning to rest.
6. The third mistake gives the crush values (−50, Aua 15) instead of its own Aua, not both.
7. A pop after mistakes leaves the combo as it is (the mistake already reset it); steps score
   nothing.
8. Unripe: each finished step gives the unripe Aua (10) and counts as no step and no mistake;
   the thumbs go back as after a step.
9. Ripening pauses while the thumbs hold a pimple (the phase 1 rule), so a held overripe pimple
   does not burst under the thumbs.
10. The squeeze room check uses the step that is due when the grip forms (a deep one in its pull
    steps can be gripped close).
11. Sore spots: 48 px touch radius; any finger going down on one triggers it, even a third
    finger during a grip; the mouse does not (it is not a finger). Burst ones now last 15 s
    instead of the 6 s red spot. New pimples keep the level's minimum distance to them.
12. Word cue for the first three pimples gripped in a round (also when gripped again); "Zurück!"
    is always shown, since nothing happens until the thumbs are back.
13. Bar: full screen width at most 680 px, above the pimple's touch area and 90 px above the
    higher thumb, only moves up during a grip, clamped to the screen; texts about the held pimple
    rise from above it, pop texts from the pimple.
14. Blackhead: the 0.6 s swipe clock starts after 15 px of movement, so a resting thumb is never
    punished while the grip forms; without a grip the second finger is ignored.
15. Hints: "Zwei Finger!" became "Zwei Daumen!"; mouse players only get "Wischen!".
16. Intervals 6.0 / 5.0 / 4.8 s (a little longer than before) for margin above 60 s; counts kept.

**Please try on the phone and report back** (720 base px are the phone's width, so on a usual
phone 10 px ≈ 1 mm):

1. **Grip and squeeze room.** Put both thumbs left and right of a squeeze pimple (yellow arrows)
   as feels natural. How often does "Weiter außen ansetzen!" come? It needs about 3 cm between
   the thumb centres. Say roughly how far apart your thumbs land naturally.
2. **Green zone.** For a "Links!"/"Rechts!" step: is moving the thumb 4.5–8.5 mm and holding it
   there a moment easy, too easy, or does it keep jumping into red? Count roughly green vs. "Zu
   fest!" over ten steps, separately for squeeze and pull.
3. **Holding still.** How often does "Falscher Daumen!" come although you meant to hold the other
   thumb still (it allows 3 mm)? Does it happen more on squeeze or on pull?
4. **Going back.** Is "Zurück!" clear? Does the next step come quickly once you relax both thumbs,
   or do you have to search for the rest point (1.5 mm)?
5. **The bar.** Is it ever under a thumb or hard to read? Can you tell at a glance which half is
   due, where green ends and red begins, and that the grey half says hold still? Do the dots and
   crosses help?
6. **The pimple.** Do squeeze and pull pimples look different enough without the arrows? Do you
   see it swell, shiver before the last step, get redder after mistakes? Is the clean pop clearly
   nicer than a messy one?
7. **Sore spots.** Do you land on them by accident while gripping a neighbour? Is the scream
   funny or annoying?
8. **Blackheads next to a pimple.** Does a thumb on a blackhead ever start a swipe or a "Wischen!"
   when you meant to grip the pimple next to it?
9. **Length and difficulty.** Do rounds feel like 60–90 s? Do pimples burst before you get to
   them, especially on Brust?

With your numbers for 1–4 I can set `squeeze_min_finger_distance`, `green_min`/`green_max`,
`still_travel`, `rest_travel` and `step_dwell_time` in `data/balancing.tres` without code changes.
