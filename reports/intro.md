# Intro story, step 1 (INTRO_PLAN.md sections 2 and 3)

## Progress

Status: done (step 2)

Step 1: done (1730 checks, see its report below).

Step 2:

- [x] `SaveManager.intro_seen()` / `set_intro_seen()` (localStorage / save key `intro_seen`)
- [x] Start flow: menu → install offer → intro → menu with music (`GameState.show_intro`/`finish_intro`)
- [x] Intro stands still while `SoundManager.away` (outside a browser)
- [x] Tests: `reset_save()` marks the intro seen, flow tests of first and second start
- [x] `tools/screenshots.gd` marks it seen
- [x] Docs: `CLAUDE.md`, `assets/README.md`
- [x] Exit checks: `tools/checks.sh` all passed, 1799 checks, 0 failed
- [x] Browser check (headless Chromium, fresh profile, local port 8743): first start and reload as intended

Afterwards:

- [x] Music under the cards: `assets/sounds/intro_music.ogg` ("Cozy Puzzle Title" by MintoDog,
  CC0, https://opengameart.org/content/cozy-puzzle-title, re-encoded at Vorbis quality 0.3),
  started by `Intro.start` through `SoundManager.play_music` at −18 dB (the game's music plays
  at −14 dB), replaced by the game's music in the menu. Tests in `test_intro.gd`
  (`_test_music`) and the first start checks in `test_flow.gd`. Not heard and not tried in a
  browser or on a phone.

- [x] Music switched off again by the constant `Intro.MUSIC_ON` (`false`; `true` brings it
  back). The tests follow the constant.

- [x] Second pass over the pictures after feedback (screenshots `intro_card*.png` renewed):
  card 1 waves from the elbow with the hand following; card 2 has him close in front and
  her further back, drawn after photos of her (shoulder-length blond hair, side parting,
  big smile) in the uniform of the reference photo (open blazer, waistcoat with golden zip,
  pencil skirt, scarf knotted at the side, name tag); card 3 shows only forehead, eyes and
  nose (no still mouth while he talks) with one rosy pimple that only breathes
  (`IntroPimple`); cards 4 and 5 carry that pimple on his forehead; oval glasses, no lines
  between the teeth.

- [x] Music on again (`Intro.MUSIC_ON = true`) with another piece: "Azure" by Kistol (smooth
  jazz with vibraphone, tagged Christmas and snow), CC-BY 4.0,
  https://opengameart.org/content/azure. The first 100 s, faded out over the last 4 s, raised
  by 4.5 dB, Vorbis quality 0.3. Unlike the other sounds it needs its author named.
  Not heard.

Now: finished; step 2 report at the end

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

## Report for step 2

Step 2 of `INTRO_PLAN.md` (section 4): the intro is wired into the start of the game.

### What was built

- **`SaveManager.intro_seen()` / `set_intro_seen(keep := true)`** (constant `INTRO_SEEN`):
  - in the browser it is the localStorage entry `intro_seen` = `"true"`; elsewhere it is the
    key `intro_seen` in `user://save.json`, where only `true` counts;
  - the value is also held in memory for the run. With localStorage off (private mode) the
    intro plays once per start, not in a loop: the menu it leads back to already knows it was
    seen;
  - `set_intro_seen(false)` only notes it for the run and writes nothing. `reset_save()` and
    `tools/screenshots.gd` use it;
  - `_write()` stores the key as well, so later writes (a result, the switches, the tutorial)
    keep it.
- **`GameState.show_intro()`** creates the intro scene, connects its `finished` to
  **`finish_intro()`** (note it seen, then `go_to_menu()`), and changes to it with
  `change_scene_to_node`. The intro scene does not connect this itself, so the intro opened
  on its own (tests, `tools/intro_screenshots.gd`, `godot --path . res://scenes/intro.tscn`)
  still ends nowhere and writes nothing.
- **`MainMenu._ready`**, while the intro is not seen:
  - it starts no music. The music is never started, so there is nothing to pause;
  - if the install offer shows, `InstallPrompt.closed` (one shot) leads to `show_intro()`.
    That covers "Überspringen", iOS "Weiter" and the browser's dialog answer;
  - otherwise it calls `show_intro()` deferred.

  Once the intro has been seen, the menu does what it did before (`play_music("music")`). The
  offer still comes only once per start (`InstallPrompt.asked`), so it does not show again
  after the intro.
- **`Intro.advance`** outside a browser, while `SoundManager.away` is set: it sets the memo
  player's `stream_paused` (only when that changes) and returns, so the timer, the buttons'
  pop and the cards all stand still. When the app is back, the memo goes on where it was and
  keeps its full length. In the browser nothing changes (`stream_paused = false` would start a
  second copy there, and a hidden page runs no frames anyway).
- **`InstallPrompt.start_offer`** (static, -1 = ask the browser, `detect()`): tests set which
  offer the next start shows. Without it, the "offer before the intro" order could not be
  tested natively, because `detect()` always says NONE outside a browser.
- **`tests/run_main_scene.gd`** now calls `unload_current_scene()` before quitting. On this
  machine the real save has no `intro_seen` yet, so the headless main-scene check now starts
  the intro, and its `%MemoPlayer` is not one of SoundManager's players. The first exit-check
  run failed on that: "4 ObjectDB instances were leaked, 2 resources still in use". Unloading
  the scene runs the intro's `_exit_tree`, which stops the memo. The check still starts the
  real main scene, and the real save is still only read.

### Tests

- **`reset_save(intro_seen := true)`** in `test_base.gd`: the intro counts as seen for the
  run, in memory only, so "test save starts missing" and every other existing check keep their
  meaning. No existing check was changed.
- **`test_flow.gd`** (+61 checks):
  - `_test_save_intro_seen`:
    - noted for the run only: nothing is written, and it is gone after `reload()`;
    - `reset_save()` and `reset_save(false)`;
    - `set_intro_seen()` writes `"intro_seen": true`, which survives a reload, a new result
      and the tutorial;
    - an old save without the key, `"true"`, `1`, `false` and a wrong version all mean not
      seen; `true` means seen.
  - `_test_first_start`: a fresh save and an iOS offer.
    - The menu shows the offer. For 10 frames it stays the menu and the music player is not
      playing at all.
    - "Installieren" → "Weiter" opens the intro, and card 1 speaks by itself.
    - All five cards come in order. No music plays during any memo or after it (the check is
      `Music.playing`, which also catches a paused start).
    - Before the last next it is not seen. After it comes the menu: the intro is noted as seen,
      `is_music_playing()` is true, the offer is gone, and it stays the menu. After a reload it
      is still seen in the file.
  - `_test_second_start`: from that save, a new start with the offer reset goes straight to
    the menu with music. It is still the menu after 10 frames, and "Spielen" works.
  - `_test_first_start_without_offer`: the menu changes to the intro in the same frame, and
    no music plays.
- **`test_intro.gd`** (+8 checks), `_test_away`:
  - while away, a step longer than the memo leaves the memo unfinished: it is paused and
    `card.time` and `talk_time` do not move;
  - back, it plays on and the card moves on by exactly one frame;
  - the buttons come only once the full length has passed.
- I checked that the new tests catch real faults (temporary mutations, then reverted):
  - starting the music in the menu before the `intro_seen` check fails 12 test_flow checks;
  - removing the `away` return in `Intro.advance` fails 6 test_intro checks.

### Browser check

I exported with `tools/checks.sh`, then served `build/web` with `python3 -m http.server` on
the fresh port 8743, on localhost (a secure context). I used Playwright 1.49.1 with its
headless Chromium (SwiftShader WebGL) and a new, empty profile, which is the same as cleared
site data. The MCP browser needed a system Chrome, which this container does not have.
Chromium's missing system libraries were fetched with `apt-get download` into the
scratchpad: nothing installed, as in step 1. An init script logged every
`AudioBufferSourceNode.start()` with its buffer length, so memos and music can be told apart
(Godot's Web build plays samples as buffer sources).

| Moment | localStorage `intro_seen` | Audio context | Sources started (length in s) |
|---|---|---|---|
| Loaded (first start) | none | suspended | none: card 1 under the play button |
| Play tapped | none | running | 2.94 (memo 1) |
| Each next on cards 1–4 | none | running | + 7.37, 8.90, 16.05, 4.17 (one each) |
| Next on card 5 | `"true"` | running | + 128 (the music), only now |
| Reload | `"true"` | suspended | 128 at 0.8 s: the menu at once, no memo |

- Headless Chromium fires no `beforeinstallprompt` and is not iOS, so the browser offered no
  install. That is the "no offer" path, which in a tab also means the play button (no
  touch yet).
- The console showed only Chrome's usual "AudioContext was not allowed to start" warnings and
  one SwiftShader "GPU stall" performance note. There were no errors.
- Screenshots:
  - `reports/intro_web_first_play.png`: card 1 under the play button;
  - `reports/intro_web_card5_buttons.png`: card 5 with replay and next;
  - `reports/intro_web_after_intro.png`: the menu after the intro;
  - `reports/intro_web_second_start.png`: the menu straight after the reload.

### Not verified (phone)

`tools/serve_phone.sh`, on a real phone with cleared site data:

- install offer → "Überspringen" → card 1 speaks by itself, with no play button (the tap on
  the offer should have started the audio context; `Intro.needs_tap()`);
- installed and opened from the home screen → the play button on card 1;
- the browser's install dialog (Chrome on Android): after accepting or declining, the intro;
- leaving the app during a memo (screen off) and coming back;
- whether the memos are audible and loud enough. I could not hear anything here.

### What did not hold up / changed from the plan

- **The plan says `test_intro.gd` clears the intro on purpose.** Not needed: `test_intro`
  opens the intro scene directly, and only `GameState.show_intro()` leads `finished` to
  `finish_intro()`. So `test_intro` keeps the default (seen), and its `_test_leaving` (back to
  the menu) does not end up in the intro again. The first-start checks are in `test_flow`.
- **Two additions the plan did not name**, both described above:
  - `InstallPrompt.start_offer` (a test hook);
  - the `run_main_scene.gd` change (an exit-check fix).
- **Existing players** (saves or localStorage from before this step) have no `intro_seen`, so
  they get the intro once at their next start. That follows the plan ("no key means not
  seen"). There is no way to tell them apart from a first start.
- **Without an install offer** the menu changes to the intro in the frame it appears (deferred call); in the browser I saw no menu flash in the screenshots, but I did not record frame by frame.

### Exit checks

`tools/checks.sh` after the last code edit: **all passed**, **1799 checks, 0 failed**.

| Suite | Checks |
|---|---|
| test_pimples | 328 |
| test_game | 650 |
| test_thumbs | 178 |
| test_flow | 273 (+61) |
| test_tutorial | 156 |
| test_install | 32 |
| test_grip_sound | 58 |
| test_intro | 123 (+8) |

Before: 1730 (the step 1 report). The first exit-check run failed only at "Main scene starts
and quits headless" (the leak above), with all 1799 test checks passing. After the
`run_main_scene.gd` fix the second run passed everything, including gdlint, gdformat and the
Web export. After that only `assets/README.md` (line wrapping) and this report changed.

### Files

Changed:

- `scripts/autoload/save_manager.gd`, `scripts/autoload/game_state.gd`;
- `scripts/main_menu.gd`, `scripts/install_prompt.gd`, `scripts/intro.gd`;
- `tests/test_base.gd`, `tests/test_flow.gd`, `tests/test_intro.gd`, `tests/run_main_scene.gd`;
- `tools/screenshots.gd`;
- `CLAUDE.md`, `assets/README.md`, `reports/intro.md`.

New: `reports/intro_web_*.png` (4 files).

Nothing was committed: this worker session may not commit (the guard refuses it). The prompt
asked for a commit by path. The files above are this step's whole change; the tree held
nothing else at the start.
