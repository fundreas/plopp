# Intro story, step 1 (INTRO_PLAN.md sections 2 and 3)

## Progress

Status: done

- [x] Memos converted (`tools/make_intro_sounds.sh`), `apf-memos/` ignored, `.gdignore`s
- [x] `IconButton` kinds `REPLAY` and `PLAY`
- [x] `Intro` scene and script (cards, memo timer, buttons, cross-fade)
- [x] Card drawings 1 to 5 (shared standing figure)
- [x] `tests/test_intro.gd` (115 checks)
- [x] Screenshots of all five cards (`tools/intro_screenshots.gd`), drawings improved
- [x] Exit checks: `tools/checks.sh` all passed, 1730 checks, 0 failed

Now: finished; report below

## Report for step 1

Step 1 of `INTRO_PLAN.md` (sections 2 and 3): the spoken intro as a self-contained scene. The game
itself is unchanged: nothing starts the intro yet, the menu, `GameState`, `SaveManager`,
`SoundManager`, `export_presets.cfg`, `CLAUDE.md` and `assets/README.md` are untouched.

### What was built

- **`scenes/intro.tscn` + `scripts/intro.gd` (`class_name Intro`)**: a full-screen `Control` with
  `%Cards`, `%Buttons` (`%ReplayButton` left, `%NextButton` right, 140 × 124 each),
  `%PlayButton` (220 × 200) and `%MemoPlayer` (the intro's own `AudioStreamPlayer`).
  - `start(wait_for_tap)`: card 1; with the tap its picture runs under the play button and the
    memo waits. `_ready` calls `start(Intro.needs_tap())`: false outside a browser; in a browser
    true unless one of `window.ploppAudio`'s contexts is `running` (asked as text, like
    `InstallPrompt._js_true`).
  - The memo: `SoundManager.get_stream("intro_<n>")`, played on `%MemoPlayer`. It counts as over
    after `stream.get_length() + MEMO_TAIL` (0.3 s) of `advance()` time; the player's `finished`
    signal is not used. No stream or `SoundManager.effects_on` off: nothing plays and the card
    stays `MIN_SHOW` (1.5 s).
  - The buttons are hidden and disabled while the memo plays, then pop in (`POP_TIME` 0.25 s,
    scale with a small overshoot, fade). Replay plays the memo again and hides them; next goes
    on with a 0.3 s cross-fade (the new card fades in over the old one); next on card 5 emits
    `finished` once and does nothing more. `_exit_tree` stops the memo.
  - `advance(delta)` drives everything (`_process` calls it). A step that crosses the memo's
    end is split, so the card talks only for the part before it: big and small steps end alike.
  - Read-only: `card_number`, `memo_playing`, `buttons_shown`, `waiting_for_tap`,
    `memo_stream`, `card`.
- **Cards** under `scripts/intro/`, all drawn by code in `_draw`:
  - `intro_card.gd` (`IntroCard`): the base. The background fills the visible rect, the
    picture sits in the 720 × 1280 area centred in it. `time`, `talking` and `talk_time` (runs
    only while the memo plays), `blink_at`, `mouth_at`. Every animation is a function of these
    times: frame rate independent and free of jumps.
  - `intro_paint.gd` (`IntroPaint`): the face image's colours, shapes with the dark outline,
    Catmull-Rom curves, Bezier curves, tubes (sleeves, cords), tapered strokes, gradient fans.
    It also holds the face texture *with mipmaps*. The imported `face_neutral.svg` has none, so
    drawn at a third of its size it would shimmer. The image is taken from the texture once at
    runtime and mipmapped; the cards draw with `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`, and the
    import settings are unchanged.
  - `intro_figure.gd` (`IntroFigure`): the man, used by cards 1, 2, 4 and 5. His head *is*
    `face_neutral.svg`, so he looks like the game's figure on every card. The body is drawn in
    the face image's own units (900 × 1200, outline 9 against the image's 8): olive hoodie
    with hood, rim, drawstrings and kangaroo pocket, jeans, brown sneakers. Arms are set by
    angles (`set_arm`), by elbow and wrist (`pose`, used for typing) or by two-bone IK
    (`reach`). Hands: open, fist, index raised, relaxed, typing. Over the face it draws:
    - blinking lids;
    - a talking mouth: the closed lips are painted over in the stubble colour, sampled from the
      image, and an open mouth with teeth and tongue drawn on top;
    - the wide grin with teeth and a happy squint;
    - nerd glasses with the screen's light and code lines on the lenses;
    - the Santa hat.

    The image is cut at the jaw and the neck. The hoodie's tapered hood rim covers the cut.
  - `intro_attendant.gd` (`IntroAttendant`): his girlfriend on card 2, drawn in the same style
    and units: a blond bun and swept fringe, a red dress with belt and buttons, a red scarf,
    red tights and red pumps, pearl earrings, and a trolley with a telescopic handle and a red
    and white luggage tag.
  - `card_hello.gd` (1): he waves with his arm stretched high. The arm swings from the
    shoulder, the hand swings more, and wave marks sit over the hand.
  - `card_airport.gd` (2): he stands left with an index finger raised, she stands right with
    the trolley, in front of sky, clouds, terminal and tower on the apron. His mouth flaps
    only while the memo plays. The plane is plain white with a red-white-red fin and no
    lettering. It crosses in `FLY_TIME` 6.5 s, climbing a little, stays away `PAUSE_TIME`
    3.5 s, and comes again from out of sight.
  - `card_pimple.gd` (3): the face image at 1.32×, so hair and cheeks run off the screen. One
    huge pimple sits on his cheek:
    - an inflamed glow, veins and two small satellite spots;
    - a drop shadow, a shaded dome with pores, and a creamy head of pus with a bead oozing out;
    - it breathes (±10 %), wobbles its outline, dances round its spot, its shine wanders, and
      throb arcs flash when it swells.
  - `card_laptop.gd` (4): he sits at a laptop in glasses with the wide grin. His hands hammer
    the keys at 5.3 and 6.9 hits per second, out of step: `|sin|` gives the hard hit at the
    bottom. Laptop and keys jolt at every hit, with white hit marks. Behind him, a night window
    and a shelf; on the desk, a steaming mug. The lid carries a pimple sticker and a smiley
    sticker.
  - `card_christmas.gd` (5): he stands in a Santa hat between a decorated tree and a
    fireplace. The tree has three tiers, garlands, baubles, twinkling lights, a star with
    turning rays, and presents. The fireplace has stockings and a garland, and the fire sways
    slowly in three layers of tongues. Snow falls outside the window.
- **`IconButton`**: `Kind.REPLAY` (a ring open at the top, arrow head pointing
  counterclockwise into the gap) and `Kind.PLAY` (a triangle; its outline is a bigger triangle
  behind it, because a polyline outline spikes at the sharp corners).
- **Sounds**: `assets/sounds/intro_1.ogg` … `intro_5.ogg` (Vorbis q0.4, mono, 44.1 kHz,
  31–156 KB).
- **`apf-memos/`** is in `.gitignore`. `apf-memos/.gdignore` and `apf-photos/.gdignore` are new,
  and the six `apf-photos/*.import` files are deleted. Both folders are ignored by git, so none
  of this shows in `git status`.

### How to start it

```sh
godot --path . res://scenes/intro.tscn
```

Outside a browser the memo starts at once. `start(true)` shows the play button.

### Converting new memos

```sh
tools/make_intro_sounds.sh            # reads apf-memos/plopp_memo_1.mp4 … _5.mp4
tools/make_intro_sounds.sh other/dir  # or another folder with the same names
```

GStreamer decodes each memo with `qtdemux ! decodebin` to 16 bit mono 44.1 kHz WAV.
`tools/level_intro_memo.py` (pure Python) trims and levels it:

- silence more than 40 dB under the loudest 50 ms stretch, lasting over 0.3 s at either end,
  is cut to 0.15 s, with a 20 ms fade;
- the speech loudness (RMS of the 50 ms windows within 20 dB of the loudest) is brought to
  −17 dBFS;
- the few peaks over −1 dBFS are rounded off softly (tanh knee).

GStreamer then encodes Vorbis (`vorbisenc ! oggmux`). The script prints length, speech
loudness and peak of each result.

**Container note:** this container has GStreamer's core libraries but neither
`gst-launch-1.0` nor the plugins. I fetched the Ubuntu 24.04 packages `gstreamer1.0-tools`,
`-plugins-base`, `-plugins-good` and `-libav` with `apt-get download` into the scratchpad, with
no root and nothing installed system-wide. I ran the script with `PATH`, `LD_LIBRARY_PATH` and
`GST_PLUGIN_SYSTEM_PATH` pointing there. So the script ran end to end through a real GStreamer
1.24 with `qtdemux`, `avdec_aac` (via `decodebin`), `audioresample`, `wavparse`, `vorbisenc` and
`oggmux`. `GST_LAUNCH` can name another binary.

### Loudness and trimming (checked by measurement, not by ear)

I cannot listen to the memos, so the checks are numbers: the leveled WAVs were measured, and
the finished `.ogg` files were decoded again through GStreamer and measured with
`level_intro_memo.py --report`.

| Memo | Before: length, speech, peak | After (decoded .ogg) |
|---|---|---|
| 1 | 3.24 s, −25.6 dBFS, −10.1 | 2.94 s, −17.0 dBFS, −2.0 |
| 2 | 8.32 s, −26.4 dBFS, −8.9 | 7.37 s, −17.0 dBFS, −0.7 |
| 3 | 9.51 s, −27.1 dBFS, −8.3 | 8.90 s, −17.0 dBFS, −1.1 |
| 4 | 17.11 s, −25.3 dBFS, −7.8 | 16.05 s, −17.0 dBFS, −1.1 |
| 5 | 4.52 s, −27.1 dBFS, −10.9 | 4.17 s, −17.0 dBFS, −1.3 |

- **Equally loud:** all five have the same speech loudness (−17.0 dBFS).
- **Louder than the music:** `music.ogg` measures −14.1 dBFS by the same measure and plays at
  `MUSIC_VOLUME_DB` −14 dB, so about −28 dB. The memos play at 0 dB on `%MemoPlayer`, about
  11 dB louder. In step 2 the music does not play during the intro at all.
- **Trimming:** each memo started with about 0.25 s of digital silence, then room noise at about
  −45 dB relative, and the voice starts after 0.4–1.1 s. That much was cut to 0.15 s before the
  first loud window. The ends were already short; only memo 4's end was trimmed. The window
  profile of each result starts with two or three quiet windows, then speech, so no word onset
  was cut. That is a measurement; a listen is still worth it.

### Tests

New suite `tests/test_intro.gd` (in `SUITES`), 115 checks:

- the cards come in order 1 to 5, each its own drawing, card N playing stream `intro_N` (and
  the file exists);
- the memo starts by itself with each card;
- while it plays the buttons are hidden, and a routed tap where next will be changes nothing;
  0.05 s before length + tail there are still no buttons, 0.05 s after they show;
- replay keeps the card, plays the same memo from the start, hides the buttons and brings them
  back;
- next goes on; next on card 5 emits `finished` exactly once (and again after a second
  `next()` and 5 s);
- `start(true)`: the play button shows, no memo for 20 s while the picture still moves, the
  routed tap starts the memo, then as usual;
- effects off: no memo, the buttons after `MIN_SHOW`, next works, still silent;
- card 2: the mouth varies while the memo plays and stays 0 after it; the plane crosses,
  moves, is gone for its pause, comes again from out of sight;
- frame rate: two intros, one advanced in one step, one in 1/60 s steps, across the memo's end
  and the pop: same buttons, card time, talk time and pop scale. All five cards after 3.7 s in
  one step and in 222 steps: same mouth, plane, pimple radius and centre, jolt, fire sway;
- both buttons at least 96 px, replay left of next;
- leaving the scene (to the menu) leaves the memo player stopped.

The cards draw during the tests (the headless run calls `_draw`), so a broken polygon would
show up as an engine error.

### Screenshots

`tools/intro_screenshots.gd` (new; usage in its header, portrait Weston as in `CLAUDE.md`, saved
at 720 × 1280):

- `reports/intro_card1.png`, `intro_card1_b.png`: the wave, two moments of the swing;
- `reports/intro_card2.png`, `intro_card2_b.png`: the plane coming in and in mid-sky; the
  second shows his mouth open;
- `reports/intro_card3.png`, `intro_card3_b.png`: the pimple swollen (with throb arcs) and
  shrunk;
- `reports/intro_card4.png`, `intro_card4_b.png`: the right hand hits while the left is up,
  then the other way round;
- `reports/intro_card5.png`, `intro_card5_b.png`: fire, lights and snow at two moments;
- `reports/intro_play.png`: card 1 under the play button; `reports/intro_buttons.png`:
  replay and next after the memo.

### What did not hold up / changed from the plan

- GStreamer is not usable in this container as the plan assumed (see above). The script is
  written for a normal `gst-launch-1.0`. It was tested with downloaded packages, not with a
  system install.
- Trimming and leveling are not done in GStreamer (it has no simple pipeline for silence
  trimming or loudness to a target). A small pure-Python helper,
  `tools/level_intro_memo.py`, does it between GStreamer's decode and encode.
- The plan's card 3 says "that face zoomed in". The face image is 900 × 1200 and is drawn at
  1.32×, so on a phone it is a little soft. The pimple on top is sharp. A sharper face would
  need a second import of the SVG at a larger scale (a new `.import` setting or file), which
  step 1 may not touch.
- Two extra screenshots of the whole scene (play button, buttons) were added; they were not
  asked for.

### Not happy with / not verified

- **Card 4's arms:** seen from the front, the upper sleeves run down the sides of the body and
  the short forearms reach in to the keys. It reads as "hammering", but the sleeves look a bit
  like a cape.
- **Her face (card 2):** I had no photo of her, so the eye colour (blue-grey), face shape and
  hair style are guesses; only "blond, red uniform" comes from the plan. Worth a look by
  someone who knows her.
- **The uniform:** a red dress with belt and buttons and a red scarf tied as a small bow. It is
  not modelled on the real Austrian Airlines cut. There is no logo or lettering anywhere.
- **Hanging hands** (cards 1, 2, 5) are simple mittens with a thumb.
- **Only seen as stills:** I looked at the animations as screenshots at two moments each and
  as test values, not in motion. Speed and smoothness (wave, hammering, pimple wobble, fire)
  are not checked by eye.
- **No browser run:** no Web export was run in a browser. The `needs_tap()` JavaScript path
  and Web playback of the memos are untested; that is step 2's phone check.
- **Not heard:** I could not listen to the memos (see the loudness section).

### What step 2 still has to do

All of `INTRO_PLAN.md` section 4:

- `SaveManager.intro_seen()` / `set_intro_seen()`;
- the main menu changes to the intro after the install offer, and starts no music first;
- `finished` leads to `GameState.finish_intro()`;
- standing still while `SoundManager.away` outside a browser (`Intro.advance` does not look
  at `away` yet);
- `reset_save()` marking the intro seen;
- new flow tests;
- the `CLAUDE.md` and `assets/README.md` docs;
- the phone check.

`test_intro.gd` clears nothing yet, since no save key exists.

### Exit checks

`tools/checks.sh` after the last code edit: **all passed**. **1730 checks, 0 failed**:

| Suite | Checks |
|---|---|
| test_pimples | 328 |
| test_game | 650 |
| test_thumbs | 178 |
| test_flow | 212 |
| test_tutorial | 156 |
| test_install | 32 |
| test_grip_sound | 58 |
| test_intro | 115 |

gdlint, gdformat and the Web export all pass.

Before: 1607 (`reports/grip_sound.md`). The new suite adds 115. The other 8 come from the
grip-sound session working in the same tree at the same time (test_game, test_flow,
test_tutorial, test_grip_sound changed there); none of those files were touched here. The
exported `index.pck` holds `intro_1` … `intro_5` and nothing from `apf-photos/` or
`apf-memos/`.

### Files

New:

- `scenes/intro.tscn`
- `scripts/intro.gd` (+ `.uid`)
- `scripts/intro/*.gd` (+ `.uid`): `intro_card`, `intro_paint`, `intro_figure`,
  `intro_attendant`, and the five cards
- `tests/test_intro.gd` (+ `.uid`)
- `assets/sounds/intro_1.ogg` … `intro_5.ogg` (+ `.import`)
- `tools/make_intro_sounds.sh`, `tools/level_intro_memo.py`, `tools/intro_screenshots.gd`
- `reports/intro.md` and `reports/intro_*.png`

Changed:

- `scripts/icon_button.gd`: the two new kinds;
- `tests/test_suite.gd`: the new suite in `SUITES`;
- `.gitignore`: `apf-memos/`.

Not in git (both folders are ignored): `apf-memos/.gdignore`, `apf-photos/.gdignore`, and the
deleted `apf-photos/*.import`.

Nothing was committed: this worker session may not commit (the guard refuses it). The files
above are the ones to commit for step 1, by path. The grip-sound changes in the tree
(`CLAUDE.md`, `assets/README.md`, `assets/sounds/grip.ogg`, `scripts/game.gd`,
`scripts/resources/balancing.gd`, `tools/make_grip_sound.py`) are not part of this step.
