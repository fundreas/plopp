# Report: phase6 (PLAN.md Abschnitt 4, Phase 6 – Fingerspitzengefühl)

## Progress

Status: done
- [x] Values: balancing + levels (old step values out, side pressure values in)
- [x] Pimple rules: side pressure, progress, irritation, uneven growth, shifts, crush, clean/irritated
- [x] Game: travel hand-over, bar removed, Aua from irritation, hints, squint/relief, figure up
- [x] Look: two halves, head/core, colours, arrows, magnifier, springs, pops, shift sway
- [x] Tutorial rewritten; old saves see it once more
- [x] Tests rewritten (incl. routed input, frame-rate independence); 1415 checks green
- [x] Bot simulation (4 hands x 3 levels x 30 seeds), tuned: leads, shift time, boss shifts, counts; found and fixed 2 rule bugs
- [x] Screenshots of every state (59 in reports/phase6_*), judged, iterated (4 rounds)
- [x] Docs (README, CLAUDE.md, assets/README.md)
- [x] Exit checks: tools/checks.sh --clean 7/7 (1415 checks); serve_phone.sh run, page fetched

Now: fertig, tools/checks.sh --clean grün (7/7), 1415 Logik-Checks grün

## Report for revision 1

Task: PLAN.md section 4, Phase 6 "Fingerspitzengefühl", with the notes from the prompt.
Prompt-driven, no plan file. PLAN.md was already changed in the working tree (Phase 6 added,
Politur moved to Phase 7); I did not edit it. Nothing committed.

Counts: before (`reports/phase5.md`) 7 checks in `tools/checks.sh`, 2442 logic/flow checks.
After: 7 checks in `tools/checks.sh`, **1415 logic/flow checks** (see the final run below).
Fewer than before because the step-sequence checks over 40 seeds per type and all bar checks
went with the mechanic; every rule of the new one has its own checks.

### What was built

| Area | Files |
|---|---|
| Old mechanic removed: steps, step thumbs and motions, STEP/RETURN, dwell, green/red zones, rest and still limits, mistake counter, `ThumbBar` node and script, grip ring, their values and tests; `LevelData.steps_per_pimple`; `Pimple.Thumb`; `FailReason.TOO_HARD/WRONG_THUMB` | `scripts/thumb_bar.gd(.uid)` deleted, `scenes/game.tscn`, `scripts/pimple.gd`, `scripts/game.gd`, `scripts/resources/*.gd`, `data/*` |
| New values: full travel, balance limit, too hard margin, give times, sections, shifts, irritation, hints, figure | `scripts/resources/balancing.gd`, `data/balancing.tres` |
| Uneven growth per level (share, lead range); back/chest counts and star thresholds | `scripts/resources/level_data.gd`, `data/levels/*.tres` |
| Pimple rules: side pressure, progress, irritation, crush, clean/irritated, uneven lead, sections, shifts | `scripts/pimple.gd` (rewritten) |
| The look: halves, colours, head/pore/core, shine, droplet, halo, pale spots, anger mark, arrows, magnifier, springs, shift sway, squirt, crater, smear | `scripts/pimple_look.gd` (new, owned by `Pimple`) |
| Game: travel hand-over, re-measuring on the squeeze → pull switch, Aua from irritation, combo break at a third, "Schief!" / "Nicht so fest!", squint, relief, texts kept under the HUD | `scripts/game.gd` |
| Figure: squint and relief; back up and full width | `scripts/character.gd`, `scenes/game.tscn` |
| Tutorial rewritten (9 steps) | `scripts/tutorial.gd` |
| Tutorial version in the save (old saves see it once) | `scripts/autoload/save_manager.gd` |
| Sound name `relief` | `scripts/autoload/sound_manager.gd` (doc), `assets/README.md` |
| Tests | all suites rewritten or adapted |
| Screenshots | `tools/screenshots.gd` (rewritten for every state, thumbs drawn) |
| Docs | `README.md`, `CLAUDE.md`, `assets/README.md` |

### How it works

**Rules (`Pimple`, no clock of its own).**

- *Side pressure* per side, 0 to 1: the thumb's travel (px along the line from where it went down
  to the pimple, positive inward for squeeze, outward for pull) over the full travel (60 / 90 px),
  plus the thick side's `lead`, capped at 1. A thumb going the wrong way gives 0. Not held, only
  the lead remains (the halves spring back).
- *Progress* (per section): while the two pressures differ by at most the balance limit (0.3,
  boss 0.2) it rises at most 1/`give_time` per second (2 s; deep one 2.5 s, boss 3 s per section)
  up to the weaker side; it never falls. At 1 the section is done (deep one, boss: the head is out,
  now pull; the game measures travel anew from where the thumbs are) or it pops.
- *Excess*: lopsided = difference over the limit; too hard = a side over progress + 0.4. **Each
  excess counts at most as much as the travel of the thumb that causes it**, so the thick side of
  an uneven pimple resting under its thumb does not hurt; pushing it does.
- *Irritation* rises by excess × 1.5 per second, falls 0.1 per second when worked well and when
  not held. `peak_irritation` ≥ 1/3: no clean pop, `irritated` is sent once (the game breaks the
  combo then). At 1: crushed (not the boss; the boss stays at 1 and keeps sending `hurt`).
- *Uneven growth*: at spawn a squeeze/pull pimple gets a lead with the level's share and range,
  on a random side; deep ones and bosses always. *Shifts* (deep one at 70 % of the whole way, boss
  at 30 % and 75 %): the lead moves to the other side at a constant rate within 3 s; a shift never
  starts while one runs.
- Everything time-based runs in `advance`; all rates are linear in delta, so 30, 60 and 120 steps
  per second give the same result (tested within one 30 Hz frame of sampling difference).
- Edges compare with `EDGE` (1e-6) of rounding room; the pop is at progress ≥ 1 − EDGE.

**Game.** Hands each thumb's travel to the gripped pimple (`set_travel`), re-anchors the
measurement when the pimple switches from squeeze to pull, turns `hurt(amount)` into
`amount × 30` Aua (no shake: it is a steady ache, not a jolt), breaks the combo on `irritated`,
shows "Schief!" (lopsided 0.3 s in a row) or "Nicht so fest!" (too hard and not lopsided, 0.3 s)
the first two times per round each, one at a time, at the pimple. While any pimple's irritation
rises the figure squints (twitch image, or cry if the mood is cry) for at least 0.25 s; after a
clean pop it shows the neutral image and swells 2.5 % for 1.2 s, and 0.45 s after the pop "Aaah…"
appears 150 px beside the pop (away from "Plopp!") with the sound `relief`. Points: clean
100/200/500 × combo, irritated half, crushed −50 (+15 Aua on top of the irritation's), sore spot
−100. Floating texts stop at `Game.TOP_AREA` (154, the HUD's bottom). The figure is 720 × 960 at
y 236 (was 696 × 928 at 296).

**The look (`PimpleLook`).** Each half is a triangle fan (`canvas_item_add_triangle_array`) from
the middle with a colour per rim point, under an antialiased outline:

- *Shape*: each half follows its own spring (stiffness 220, damping 11, sub-stepped at 240 Hz, so
  it overshoots a little and settles). Squeezed: 22 % narrower, 45 % taller; pulled: 50 % wider,
  22 % flatter. The height leans toward the end of the taller half (`EGG` 2.4), so different
  pressures make an egg; the thick side of an uneven pimple is an egg at rest.
- *Head*: the white head with a yellow pus ring grows from 20 % to 60 % of the radius and rises;
  the highlight grows and brightens, a white shine arc appears from 40 %; from 80 % of the last
  section it trembles, from 85 % a yellow droplet grows on top. *Pull*: a dark pore opens along
  the axis and a yellow core (deep one / boss: the loosened white head) rises out of it, getting
  bigger and rounder.
- *Colour*: healthy rose pink (`f39aa0`), pull lilac. Red runs in from the loaded side's rim when
  lopsided (starting at 60 % of the limit as a warning, only while that side's thumb pushes), from
  both sides when too hard. The body turns toward red with the irritation; a soft red halo grows
  with it, from a third on with a pulsing ring, from about 0.45 with a comic anger mark. The skin
  between pimple and thumb turns pale with that thumb's push.
- *Arrows* (orange in, blue out): balanced both calm; when the sides differ by more than half the
  limit, the side behind gets a big pulsing, wiggling arrow (1.45×), the side ahead a small one
  pointing back (or a faint small one if its thumb does not push, i.e. a thick side at rest); a
  pushing side too far ahead of the progress gets the small back arrow. Gripped, the arrows rise
  above the axis (the thumbs sit on it).
- *Magnifier*: gripped it springs to 2× (pull 1.75×, deep 1.6×, boss 1.15×), back to 1× on release;
  the gripped one is drawn on top.
- *Shift*: the lead moves over in 3 s and the halves sway against each other (±0.12) meanwhile.
- *Pops*: clean: a thick creamy squirt along a parabola (drawn) plus a spray of particles in the
  same arc, the body falls in on itself in 0.2 s, a small crater fades over 2 s. Irritated: a few
  pinkish particles and a smeared red spot (4 s + 2 s fade). Crushed: red splat, sore spot as before.
- Unripe: small, pale, flat, no arrows; overripe: yellowish, shaking, countdown ring (as before).

**Tutorial** (same frame as phase 5: real game in practice mode, ghost thumbs, "Überspringen",
"Weiter" for the mouse):

1. Reif oder nicht (unchanged).
2. "Leg beide Daumen links und rechts neben den Pickel. Schau auf den Pickel." → on a grip.
3. "Drück mit beiden Daumen langsam und gleich fest. Warte, bis der Kopf kommt." Ghosts push both
   slowly. Lifted: "Leg beide Daumen wieder neben den Pickel." → on the pop (crushed: a fresh one).
4. An egg (left side 0.4 ahead): "Der ist schief. Zieh erst mit dem anderen Daumen nach, bis er
   rund ist." Ghosts: the right thumb first, then both. Once round: "Jetzt ist er rund. Jetzt beide
   gleich, bis er ploppt." → on the pop.
5. "Drück einmal absichtlich schief: nur mit einem Daumen." (ghost: one thumb) → after 0.4 s of
   lopsided with rising irritation: "Und jetzt einmal zu fest: beide Daumen schnell ganz rein."
   (ghosts: both fast) → after 0.4 s of too hard (not lopsided) with rising irritation: "Rot heißt:
   Es tut weh. Zu viel davon, und er ist zerquetscht." → 2.5 s later the next step. Until both were
   seen the pimple gives no further than 0.2, so pushing far always stays too hard; a crushed one is
   replaced, what was seen stays.
6. "Flache lila Pickel ziehst du auseinander. Langsam und gleich weit." → on the pop.
7. Mitesser, 8. wunde Stelle, 9. "Später kommen dicke Brocken: erst quetschen, dann ziehen. Los
   geht's!" (unchanged).

**Save.** `"tutorial_seen"` now holds the version seen (`SaveManager.TUTORIAL_VERSION` = 2). A
phase 5 file has `true` (read as 1), a phase 4 file none (0): both get the new tutorial once, with
scores, stars and unlocks kept. Finishing or skipping writes 2.

### Final values

`data/balancing.tres` (new; the old step and mistake values are gone):

| Key | Value | Plan |
|---|---|---|
| `squeeze_full_travel` / `pull_full_travel` | 60 / 90 px | same |
| `balance_limit` / `boss_balance_limit` | 0.3 / 0.2 | same |
| `too_hard_margin` | 0.4 | same |
| `give_time` / `deep_give_time` / `boss_give_time` | 2.0 / 2.5 / 3.0 s | same |
| `deep_sections` / `boss_sections` | squeeze, pull / squeeze, pull | (plan: like the deep one) |
| `deep_shifts` | [0.7] | "einmal" |
| `boss_shifts` | **[0.3, 0.75]** | "mehrmals" (I started with three) |
| `shift_time` | **3.0 s** | (not given; started with 1.0) |
| `irritation_rate` / `irritation_decay` | 1.5 / 0.1 per s | same |
| `clean_irritation` | 0.333333 | a third |
| `aua_full_irritation` / `aua_crush` / `points_crush` | 30 / 15 / −50 | 30 / (kept from phase 4) / −50 |
| `hint_count` / `hint_delay` | 2 / 0.3 s | "die ersten Male" |
| `relief_time` / `squint_hold` | 1.2 / 0.25 s | — |

Unchanged: grip, squeeze distance 240 px, ripening, Aua max/decay/moods, points, combo, sore
spots, blackhead, marks.

Levels (`uneven_share`, `uneven_lead_min/max` new; `steps_per_pimple` gone):

| | Gesicht | Rücken | Brust |
|---|---|---|---|
| Uneven share | 0.33 | 0.6 | 0.6 |
| Lead | **0.35–0.45** (plan 0.2–0.35) | **0.45–0.6** (plan 0.25–0.45) | **0.45–0.6** (plan 0.25–0.45) |
| Squeeze / pull / blackhead / deep / boss | 5 / 5 / 2 / 0 / 1 | **4 / 4** / 2 / 1 / 1 | **4 / 4** / 3 / 2 / 1 |
| Max score | 5100 | 5100 | 5975 |
| Stars (25/50/75 %) | 1300 / 2550 / 3850 | **1300 / 2550 / 3850** | **1500 / 3000 / 4500** |

Unchanged: caps 2/3/3, refill 3.5/3.0/2.0 s, 120 s, ripen factors, twitch, zones.

### Bot simulation (scratch script, not in the repo)

The real `Game` through `advance()` / `handle_touch()` / `handle_drag()` at 60 fps, 30 seeds per
level and hand. The hands:

- Thumbs are positions on the screen; each moves toward its commanded spot at a limited speed
  (calm 100 px/s, hurried 160, careless 260), the two thumbs at different speeds (one 0.8–1.2× the
  other), plus an Ornstein–Uhlenbeck noise per thumb (σ 6 px calm, 8 px otherwise, τ 0.25 s: wanders
  1–2 mm), thumbs land 260–330 px apart for squeeze and 160–220 px for pull, ±10° slant, ±8 px off.
- Reactions: a hand *looks* every 0.25–0.35 s at what the pimple shows (side pressures as shape,
  with ±0.03 perception noise; the progress as the head; too hard as red) and sets each thumb's
  target to "where it is + 0.8 × (aim − what that side shows)"; the thumbs start moving there
  **0.3 s later**. A side that reads too high while its thumb is at rest is left alone (pulling a
  thumb back past rest changes nothing).
- **calm**: aims 0.3 ahead of the progress (eases to +0.1 when it sees red), 1.3 s to find the
  next pimple. **hurried**: aims 0.45 ahead (just past the too hard margin), gain 1.0, 0.8 s.
  **even**: like calm but moves both thumbs by their average (ignores the egg). **careless**:
  pinches both thumbs fast to full and holds until it pops.
- Blackheads are swiped in 0.35 s; overripe pimples first, then blackheads, then ripe ones.

What the runs showed and what I changed (each run 30 seeds; numbers from the runs in order):

1. Plan values: calm popped 99–100 % of face pimples clean but the boss only 13–33 %; hurried
   fled in 23–67 % of rounds, careless always (7–60 s). Face leads (0.2–0.35) at or under the
   balance limit (0.3): moving both thumbs equally was mostly fine on the face, against the plan's
   "wer beide Daumen gleich bewegt, arbeitet schief". → leads raised above the limit (face
   0.35–0.45, back/chest 0.45–0.6, same spacing as the plan's).
2. The bigger leads made shifts unfollowable (deep 0 % clean, 50–61 % crushed; lead ±0.55 swings
   by 1.1 within 1 s). Tried shift times 1.5 / 2.0 / 2.5 / 3.0 / 3.5 s.
3. Two rule bugs found by traces (fixed, see below): pressures capped at 1 for the player but not
   in the rule, and a boss shift starting during a running one. With both fixed and 3 s shifts:
   calm deep 80 % clean, nobody calm or hurried flees; boss on back/chest still 6–10 % clean with
   three shifts → **two boss shifts** (0.3, 0.75): 43–56 %.
4. I had lowered Aua (20 per full irritation, crush 10) while the boss bug made hands flee; with
   the bugs fixed the plan's 30 / 15 are fine for calm and hurried (peak Aua ≤ 13) → kept 30 / 15.
5. Calm rounds on back 94 s and chest 100 s (median) → **4 + 4** squeeze/pull there; star
   thresholds recomputed.

Final values, 30 seeds per level and hand (clean / irritated / crushed / burst share of each type;
"t" = mean seconds from grip to pop of that type):

| Hand | Level | Squeeze | Pull | Deep | Boss | Round s (min/med/max) | Stars 0/1/2/3 | Ends |
|---|---|---|---|---|---|---|---|---|
| calm | Gesicht | 100/0/0/0 %, 4.1 s | 100/0/0/0 %, 3.8 s | – | 96/3/0/0 %, 11.7 s | 75 / 79 / 81 | 0/0/1/29 | 30 done |
| calm | Rücken | 100/0/0/0 %, 4.6 s | 100/0/0/0 %, 4.4 s | 86/13/0/0 %, 11.0 s | 50/50/0/0 %, 15.9 s | 73 / 80 / 89 | 0/3/13/14 | 30 done |
| calm | Brust | 90/0/0/10 %, 4.6 s | 92/0/0/7 %, 4.4 s | 78/15/0/6 %, 11.4 s | 66/33/0/0 %, 15.4 s | 77 / **92** / 96 | 1/7/17/5 | 30 done |
| hurried | Gesicht | 94/5/0/0 %, 3.6 s | 100/0/0/0 %, 3.0 s | – | 33/66/0/0 %, 11.4 s | 66 / 73 / 79 | 0/3/17/10 | 30 done |
| hurried | Rücken | 88/11/0/0 %, 4.0 s | 100/0/0/0 %, 3.6 s | 70/30/0/0 %, 9.5 s | 33/66/0/0 %, 12.6 s | 62 / 67 / 74 | 0/12/13/5 | 30 done |
| hurried | Brust | 95/3/0/0 %, 3.8 s | 97/0/0/1 %, 3.5 s | 71/28/0/0 %, 9.4 s | 36/63/0/0 %, 12.6 s | 70 / 74 / 81 | 0/11/14/5 | 30 done |
| even | Gesicht | 70/19/10/0 %, 5.2 s | 81/10/8/0 %, 5.0 s | – | 0/100/0/0 % (10 reached), 31.6 s | 37 / 109 / 120 | 15/13/2/0 | 10 done, 11 fled, 9 time |
| even | Rücken | 23/14/10/50 %, 11.3 s | 33/9/5/51 %, 13.7 s | 0/9/28/61 % | not reached | 120 | 30/0/0/0 | 30 time |
| even | Brust | 30/7/6/55 %, 11.5 s | 30/4/7/56 %, 10.1 s | 2/8/22/66 % | not reached | 82 / 120 / 120 | 29/1/0/0 | 28 time, 2 fled |
| careless | Gesicht | 0/100/0/0 %, 2.3 s | 8/92/0/0 %, 2.2 s | – | 0/100/0/0 %, 6.3 s | 55 / 66 / 75 | 30/0/0/0 | 26 done, 4 fled |
| careless | Rücken | 0/100/0/0 %, 2.3 s | 3/96/0/0 %, 2.3 s | 0/0/100/0 %, 3.1 s | not reached | 26 / 45 / 58 | 30/0/0/0 | 30 fled |
| careless | Brust | 0/100/0/0 %, 2.3 s | 1/98/0/0 %, 2.3 s | 0/0/100/0 %, 3.2 s | not reached | 14 / 24 / 38 | 30/0/0/0 | 30 fled |

Read: the calm hand pops nearly everything clean on the face (boss 96 %) and gets 3 stars in 29
of 30 face rounds; the boss is the hard part on back and chest (50–66 % clean). The hurried hand
is close behind on single pimples (it overshoots the margin a little) but loses the boss two times
in three. Moving both thumbs equally ("even") costs a lot: on the face 10–19 % irritated and
8–10 % crushed, and on back and chest the big leads stall it until other pimples burst. The
careless pinch never pops clean, gets 0 stars everywhere, and flees on back and chest within
14–58 s (every deep one is crushed). Calm round lengths: 79 / 80 / 92 s (median); the chest is
2 s over the plan's 90 s.

### Rule bugs the bots found (fixed)

1. Side pressures were capped at 1 for the look and the player but compared uncapped in the rule:
   at the top both halves looked full and even while the rule said lopsided, and a bot pushing
   "more" could never see why it hurt (a boss stuck at progress 0.99 with irritation 1 until he
   fled). Now the rule uses the same capped pressures it shows.
2. A boss shift could start while the previous one ran (it then flipped toward a mid-shift value).
   Now the next shift waits.

### Verification

**Tests** (1415 checks, all green; pimples 328, game 639, thumbs 171, flow 129, tutorial 147, plus
1 for the real save file):

- `test_pimples.gd`: values; side pressure following each thumb both ways for squeeze and pull
  (back = less, wrong way = 0, capped at 1, sides independent); progress at 1/give_time, up to the
  weaker side, never falling, not while lopsided, calm work pops clean in about the give time; the
  balance limit at its edge (0.3 balanced, 0.301 lopsided, mirrored; boss 0.2 / 0.201); too hard at
  its edge (0.4 vs 0.401 at progress 0, 0.9 vs 0.91 at 0.5, one side enough); irritation = excess ×
  1.5 per s for too hard and for lopsided, falling 0.1/s worked well and not held, never below 0,
  `hurt` adds up to it; crush at full irritation; boss never crushed and still hurting; clean vs
  irritated at the third (peak 0.3323 clean, 0.3333 not; falling again does not help); uneven:
  thick side shows at rest, resting thick side does not hurt, catching up pops clean (both sides),
  both thumbs equally gets irritated; per level share (600 pimples: 0.32 / 0.61 / 0.61) and lead
  range, both sides, deep/boss always uneven, blackheads never, face lead above the limit; deep one
  squeeze then pull (section signal, travel and progress anew, full travel switches), its shift at
  0.7, round half way through, the other side after 3 s, unfollowed it is lopsided and irritates,
  followed it pops clean; boss: shifts, sections, pops clean when followed, gives slowly; lifting
  keeps progress and drops pressure (lead stays), grip again goes on; **frame-rate independence**:
  a clock-driven hand (lopsided and too hard at times) on a squeeze and a deep pimple at 30 / 60 /
  120 steps per second: same events, duration within 0.1 s, irritation at 2 s, peak and summed pain
  within 0.01–0.02; plus ripening, frozen, targets, blackhead, sore spots, marks, and the look
  (magnifier ≈ 2×, halves overshoot and settle, red from the loaded side and from both, arrows per
  state, released back to normal, every look draws).
- `test_game.gd`: points and combo (clean 100…×4, irritated 50; the combo breaks the moment the
  third is passed, not at the pop; an irritated pop keeps it as it is), per type, Aua following
  the irritation (30 × irritation minus decay), "Schief!" / "Nicht so fest!" and only `hint_count`
  times a round, not for flickers under 0.3 s, **squint** while the irritation rises and gone after
  it stops, **relief** after a clean pop (neutral face even at Aua 50, "Aaah…" 0.45 s later), none
  after an irritated pop; crushed (−50, Aua 15 + irritation, sore spot), boss never crushed with
  Aua rising, fled through the boss; spawning, ends, stars from the computed maximum, counts,
  twitch (no travel, no irritation; the work after it counts).
- `test_thumbs.gd`: grip limits, left is left (with side pressure), travel along the line, a clean
  squeeze and pull through the game, the deep one's squeeze → pull switch re-measuring travel
  outward, lifting, unripe, **no `ThumbBar` node** and no bar script or values, texts under the HUD
  and at the pimple, zones below the HUD and figure on screen / full width at three screen sizes,
  the magnifier only on the gripped one, target circles, lone finger, third finger, blackhead under
  a thumb, swipe, mouse, level end.
- `test_flow.gd`: save compatibility: a phase 4 save and a phase 5 save (`true`) both load scores,
  stars, unlocks and get the new tutorial once; the file then holds 2; strings, 1, false, true,
  negative and version 2 count as not seen, 2 and 3 as seen. **Routed input** with real
  `InputEventScreenTouch/Drag`: a squeeze pimple worked calmly to a clean pop (100 points, not
  faster than the give time), and an unevenly grown pull pimple on a slant with other touch
  indices: lopsided at the grip, the thin side pulled out until round, then both, clean pop.
- `test_tutorial.gd`: every step needs its action (grip, pops, round text after catching up, tap is
  not a swipe, …); **step 5**: working well does not end it and the pimple barely gives, too hard
  before lopsided does not count, brief lopsided not yet, lopsided → too hard text, waits, too
  hard → "Rot heißt", a moment to read, then the pull step; nothing to lose; ghost modes per state;
  mouse "Weiter" on all nine steps; every text on at most two lines above the figure; start,
  "So geht's", skip; **the whole tutorial with real touch events**; the whole tutorial with
  mouse clicks.

**Screenshots** (59, `reports/phase6_*.png`, portrait Weston, 720 × 1280; thumbs drawn as circles
of radius 50 px ≈ 1 cm at realistic distances: 280 px apart for squeeze, 200 px for pull, moved by
their travel):

| Files | Shows |
|---|---|
| `squeeze_progress`, `pull_progress` | 0 / 25 / 50 / 75 / 95 % held with both sides a bit ahead |
| `lopsided_too_hard` | lopsided left and right, light and strong, a lopsided pull, too hard |
| `irritation` | irritation 15 / 35 / 60 / 90 % |
| `uneven`, `uneven_at_rest` | uneven at rest held, gripped, catching up, round (squeeze and pull); uneven ones not held with their arrows |
| `before_pop`, `game_before_pop` | just before the pop (tremble, droplet), held and in a real round |
| `pop_clean`, `pop_clean_relief`, `pop_irritated`, `crushed`, `sore_spot`, `scream` | the pops, crater, relief, smear, crush, sore spot, scream |
| `deep_boss`, `deep_shift_start/_middle/_after` | the deep one in both sections, the boss calm and irritated, a shift with thumbs held still |
| `magnifier` | gripped next to resting |
| `game_lopsided_hint`, `game_too_hard_hint` | the hints in a real round, the squint |
| `tutorial_1_…` to `tutorial_9_done` (16 shots) | every tutorial step, some in two or three states |
| `face_game`, `back_game`, `chest_game` | each level's game screen |
| `types`, moods, zones, twitch, targets, unripe/mouse hints, blackhead, menus, results | as before, new layout |

Judged as someone who has never seen the game, and changed after looking (four rounds):

- The head barely grew and the healthy colour was nearly the same red as pain → head 20 → 60 % of
  the radius with a pus ring, a rosier healthy pink.
- The pull pimple was a thin purple line with a speck: pore and core too small, body too flat →
  taller body, pore opening to half its height, a core that visibly rises and rounds out.
- An uneven pimple held at rest glowed red on its thick side although nothing hurt → red only
  where a thumb pushes; the egg itself made clearer (taller squeezed half, `EGG` 2.4).
- A squeezed pimple got so narrow at 95 % that the thumbs covered its sides → narrows 22 % (was
  30 %), grows taller instead.
- "Schief!" and "Nicht so fest!" fired together on one thumb and overlapped → one hint at a time,
  lopsided wins.
- The clean pop was a small puff of dots and "Aaah…" sat on "Plopp!" → a drawn creamy squirt along
  an arc plus a bigger spray; "Aaah…" 0.45 s later, beside the pop.
- What each still image now says without text: which side is behind (big pulsing arrow on it, egg
  fat end on the other side, red coming in from the loaded side), lopsided vs too hard (one side red
  vs both, small arrows back on both), how far the head is (head size / core rising, shine), about
  to pop (big head, droplet), irritation (halo, ring, anger mark, redder body). Weakest: the light
  vs strong lopsided difference is modest, and the pull pimple's egg is less obvious than the
  squeeze one's (its halves differ in width more than in height).

**Phone serving**: `tools/serve_phone.sh` run once: export, "patched build/web/index.html for plain
http (no Secure Context check, audio driver Dummy)", "On the phone (same Wi-Fi):
http://192.168.178.58:8000". Fetched from that address:

```
http://192.168.178.58:8000/ 200 text/html 5513
http://192.168.178.58:8000/index.html 200 text/html 5513
http://192.168.178.58:8000/index.wasm 200 application/wasm 39514754
http://192.168.178.58:8000/index.pck 200 application/octet-stream 481724
http://192.168.178.58:8000/index.js 200 text/javascript 279815
```

Both patches were in the served `index.html`. Server stopped, an unpatched build exported again.

### Full output of the final run (`tools/checks.sh --clean`, exit code 0)

Progress lines, empty lines and the tests' info prints filtered out.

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
test_pimples.gd: 328 checks, 0 failed
test_game.gd: 639 checks, 0 failed
test_thumbs.gd: 171 checks, 0 failed
test_flow.gd: 129 checks, 0 failed
test_tutorial.gd: 147 checks, 0 failed
1415 checks, 0 failed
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
build/web/index.pck: 481724 bytes
build/web/index.js: 279815 bytes
--- PASS: Web export
All checks passed.
```

### What changed that the prompt did not say

- The look lives in a new class `PimpleLook` (`scripts/pimple_look.gd`) that each `Pimple` owns and
  calls from its `advance` and `_draw`; it never touches the rules. Splitting kept both files under
  gdlint's caps; the split of duties (Pimple owns its look) holds.
- Side pressures are capped at 1 in the rule too (see the bugs above), and an excess never counts
  for more than the causing thumb's travel. Both are readings of the plan, needed so that what the
  pimple shows and what the rule does agree.
- `Pimple.lead` is a property: setting it ends a shift (tests, tutorial).
- `Pimple.EDGE` (1e-6) of rounding room at the rule edges and the pop.
- `Game.TOP_AREA` replaces the bar's rect for keeping texts out of the HUD; `Game.add_aua` takes a
  `shake` flag (the steady irritation ache does not shake the figure).
- The tutorial has 9 steps (the plan's step 7 is three steps, as before); step 5 holds its
  pimple's progress at 0.2 until both reactions were seen.
- Test helpers `_calm_aim`, `_press_to`, `_work_pimple`, `_work_irritated` replace the step helpers;
  `QUIET` and `ONLY_SQUEEZE` grow pimples evenly.

### What did not hold up

- **The plan's lead ranges sit at or below the balance limit.** With lead 0.2–0.35 and limit 0.3,
  moving both thumbs equally is lopsided only for some face pimples, against "Wer bei so einem
  Pickel einfach beide Daumen gleich bewegt, arbeitet schief". I raised the ranges by 0.15 (face
  0.35–0.45, back/chest 0.45–0.6), keeping "face light, back strong".
- **Shifts need time.** With these leads a 1 s shift swings the pressure difference by up to 1.2;
  no hand reacting in 0.3 s follows that. 3 s makes it followable and visible ("wabert sichtbar").
- **Three boss shifts** left the calm hand 6–10 % clean bosses on back and chest; two give 43–66 %.
- Back and chest needed 4 + 4 instead of 5 + 5 for a calm 60–90 s round.

### Open for the planner

1. Brust: the calm hand's median round is 92 s (plan 60–90) and 7–10 % of its squeeze/pull pimples
   burst while it works on others (ripen factor 0.75). If the phone agrees: chest refill 2.5 s or
   ripen factor 0.85.
2. The careless pinch flees on back and chest within 14–58 s (every deep one crushed). That is the
   plan's 30 Aua per irritation plus 15 for a crush; if it feels too harsh for a first try, lower
   `aua_full_irritation` to 20.
3. The light vs strong lopsided look differs only moderately, and the pull egg is weaker than the
   squeeze egg.
4. "Aaah…" and the squint use the existing twitch / neutral images; a dedicated squint or relief
   image per region would read better (an asset question).

### Not verifiable here (needs a real phone)

How the 60 / 90 px full travel and the 0.3 limit feel under real thumbs (the bots are a model,
noise 1–2 mm, 0.3 s reactions), whether the pimple between the real thumbs stays readable
(thumbs are bigger than the circles and come from below), whether the springs feel wobbly or
nervous, the shift at 3 s, the tutorial's step 5 ("absichtlich schief"), sound (none yet).

### Summary

**What was built:** Phase 6. Steps, the thumb bar, its zones and the mistake counter are gone.
Each thumb presses its side continuously; the head comes out slowly, only while both sides are
even and up to the weaker one; lopsided or too hard work irritates the pimple (Aua rises with it,
the combo breaks at a third, full irritation crushes, the boss only hurts); clean pops need the
irritation under a third. Pimples can be grown unevenly (thin side catches up first); the deep one
and the boss squeeze then pull and shift their thick side. The pimple is the display: two springy
halves, egg shapes, head / pore and core, droplet, rose vs red with a gradient from the loaded
side, inflamed halo, pale pressure spots, big / small arrows, 2× magnifier, squirt and crater; the
figure squints and sighs "Aaah…". New 9-step tutorial; old saves see it once. Bots with noisy,
delayed hands tuned the values. 1415 headless checks, `tools/checks.sh --clean` 7/7, 59 shots.

**Final values:** full travel 60 / 90 px; balance 0.3 (boss 0.2); too hard 0.4 over progress;
give 2 / 2.5 / 3 s; irritation ×1.5 up, 0.1 down per s; clean below 1/3; 30 Aua per irritation,
crush −50 and +15 Aua; deep shift at 0.7, boss at 0.3 and 0.75, 3 s each; leads face 0.35–0.45
(⅓ of pimples), back/chest 0.45–0.6 (60 %); back and chest 4 + 4; stars face and back 1300 / 2550
/ 3850, chest 1500 / 3000 / 4500; hints twice per round after 0.3 s; relief 1.2 s.

**What I decided myself:**

1. An excess counts at most as much as the travel of the thumb causing it (a thick side resting
   under its thumb neither hurts nor turns red).
2. Side pressures capped at 1 in the rule as well as on screen.
3. Leads above the balance limit (+0.15 on the plan's ranges); deep ones and bosses always uneven,
   with the level's range.
4. Shifts take 3 s, never overlap; the boss shifts twice.
5. Progress may rise while too hard (only lopsided stops it): "drücken, warten, weiterdrücken".
6. Aua from irritation without shaking the figure; a crush adds phase 4's 15 Aua on top.
7. The arrows: big and pulsing on the side behind once the difference passes half the limit; a
   small back arrow on a pushing side ahead (and on any pushing side too far ahead of the head); a
   faint one on a resting thick side. Gripped, they rise above the thumb axis.
8. Magnifier 2× for squeeze, 1.75× pull, 1.6× deep, 1.15× boss.
9. One work hint at a time, "Schief!" before "Nicht so fest!", first two of each per round.
10. Relief: neutral image and a small swell for 1.2 s; "Aaah…" 0.45 s after the pop, beside it.
11. Tutorial step 5 holds the pimple at 0.2 progress and wants lopsided first, then too hard, each
    seen 0.4 s while the irritation rises, then 2.5 s to read "Rot heißt: Es tut weh."
12. Save: `"tutorial_seen"` holds a version number; `true` from phase 5 counts as 1.
13. Back and chest 4 + 4 squeeze/pull.

**Please try on the phone and report back** (`tools/serve_phone.sh`, open the printed address):

1. **Do you look at the pimple now?** Can you tell, without reading anything, which thumb is
   behind, that you press too hard, and that it is about to pop?
2. **Travel:** is 6 mm (squeeze) / 9 mm (pull) for full pressure comfortable? Do the thumbs end up
   covering the pimple at the end of a squeeze?
3. **Even enough?** How often do you see "Schief!" or red on a pimple you thought you pressed
   evenly? (That would mean the 0.3 limit is too tight for real thumbs.)
4. **Uneven pimples:** do you notice the egg and catch up with the right thumb before pressing on?
5. **Deep one and boss:** do you see the content shift, and can you follow it? Is the boss fair?
6. **Feel:** do the wobbly halves, the squirt and the "Aaah…" make it fun, or is something
   gross or fiddly?
7. **Tutorial:** does step 5 (on purpose lopsided, then too hard) make sense? Is any step too slow?
8. **Round length and pressure:** roughly how long are rounds, any bursts on Brust, did he flee?
