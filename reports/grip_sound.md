# Grip sound: a pitch that follows the thumbs

## Progress

Status: done
- [x] tools/make_grip_sound.py, assets/sounds/grip.ogg (1 s, 32768 Hz, 8.5 kB)
- [x] Balancing values (data/balancing.tres)
- [x] SoundManager grip player
- [x] Game drives it, stop cases
- [x] Tests (new suite test_grip_sound.gd, 62 checks pass)
- [x] checks.sh --clean: all passed, 1607 checks (was 1545)
- [x] Browser check: rate follows the thumbs; found and fixed the engine's gappy Web loop
- [x] CLAUDE.md, assets/README.md
Now: finished

## Report

Loose task (no plan): while two thumbs hold a pimple, a looping sound plays. Its pitch rises
with the side pressure and falls when the thumbs ease off, plus a smaller lift from
`Pimple.progress`. Its volume follows the pressure.

### What was built

- **The loop** `assets/sounds/grip.ogg`, made by `tools/make_grip_sound.py` (pure Python and
  the system's libsndfile via ctypes; no numpy, no ffmpeg/oggenc in the container). The script
  builds the spectrum directly: 16 harmonics of 230 Hz, each smeared into a Gaussian cluster of
  1 Hz-spaced components with random phases (width 7 Hz × √k), lifted by a formant around
  1.1 kHz, plus a little friction noise from 600 to 4000 Hz. Then one radix-2 inverse FFT. Every
  component has a whole number of periods in the 32768 samples at 32768 Hz, so the file is
  exactly 1 s and periodic: the end joins the start. The smeared harmonics give a rough,
  rubbery creak whose loudness flickers irregularly, with no beat. The script prints two
  measures. Loudness spread over 50 ms windows (standard deviation over mean) is 0.119. The jump
  at the loop point is 0.068, below the largest step inside the file (0.176). Read back with
  libsndfile: 32768 frames, 32768 Hz, mono, Ogg Vorbis, 8.5 kB. One loop at two base pitches
  (squeeze 1.0, pull 0.8), not two files.
- **Balancing** (`Grip sound` group, `data/balancing.tres`): `grip_pitch_squeeze` 1.0,
  `grip_pitch_pull` 0.8, `grip_pitch_pressure` 0.6, `grip_pitch_progress` 0.25,
  `grip_volume_quiet_db` -24, `grip_volume_full_db` -6. Two functions,
  `grip_pitch(motion, pressure, progress)` = base + 0.6 × pressure + 0.25 × progress, and
  `grip_volume_db(pressure)` = lerp from quiet to full, clamped. Range: squeeze 1.0 to 1.85, pull
  0.8 to 1.65. "Pressure" is the mean of `pressure_left`/`pressure_right` (the thick side's lead
  included, as the side pressure the player sees).
- **SoundManager**: a third player `Grip`. `play_grip(pitch, volume_db)` sets pitch and volume
  and starts the loop if it is not running. It does nothing while `effects_on` is off, `away`
  is set or the file is missing. Added: `stop_grip()`, `is_grip_playing()`, and the read-only
  `grip_pitch`/`grip_volume_db` for the tests. The grip stops when the effects are switched off,
  in `set_away(true)` and in `stop_all()`. The loop flag is set like the music's (a shared `_loop`
  helper).
- **Game**: `_update_grip_sound()` in `advance()`, after the pimples moved and
  `_follow_thumbs`. It does something only while `gripped()` (two thumbs, so never for
  blackheads, by finger or mouse). `stop_grip()` runs in `_clear_press` when the grip was
  THUMBS: release, pop, crush, pause (`_drop_input`) and level end (`_drop_input`). It also runs
  in a new `_exit_tree` while gripped. No new public method (still 19). game.gd is now 924
  lines. The tutorial uses the real game, so its grips sound too.
- **Web loop fix** (not in the task, found in the browser check; see below): a third script in
  `export_presets.cfg` `html/head_include` hooks `BaseAudioContext.prototype.createBufferSource`.
  A source made while `window.ploppLoopStart` is true gets `loop = true`. `play_grip` sets the
  flag through `JavaScriptBridge.eval` right before `play()` and clears it right after
  (`_set_web_loop`, web only). `tools/checks.sh` now also requires `window.ploppLoopStart` in
  `index.html`.
- CLAUDE.md (test suites, SoundManager paragraph, Web export paragraph) and `assets/README.md`
  (sound table, source table, a section on what a replacement loop must be) were updated.

### What did not hold up

- **The engine's Web loop is not seamless.** In Godot 4.7.2's Web sample playback a looping
  sample never uses the browser's `loop`. On the source's `ended` event,
  `SampleNode._restart()` makes a new `AudioBufferSourceNode`. That gives a gap at every turn,
  as long as the `ended` event takes to reach the busy main thread. The new source also starts at
  `playbackRate` 1 and only gets the pitch with the next pitch change; `_restart` does not call
  `_syncPlaybackRate`. The first browser run showed this: a new grip source about every second,
  at 1.000 until the next update. With pitch on the loop, that would be a pulse once per
  turn, which is exactly the rhythm the task wanted to avoid. Hence the page hook above. It is on
  `createBufferSource`, not on `start`: the engine makes the source synchronously inside
  `play()` but starts it later, after a promise (`connectPositionWorklet`). With `loop = true`
  no `ended` comes, so the engine never restarts it. `stop()` still ends it (the engine's
  `clear()` calls `source.stop()`), and pitch changes go to the same source.
- **The music has the same gap** at its 128 s loop point (its source is not looping either).
  I left it alone: it is outside the task, and the music is paused and resumed through
  `stream_paused`, which goes through `_restart` too.

### Checks

`tools/checks.sh --clean` (after the last edit): all passed. **1607 checks, 0 failed**
(test_pimples 328, test_game 643, test_thumbs 178, test_flow 211, test_tutorial 152,
test_install 32, test_grip_sound 62). Before: 1545 (`reports/leave_page.md`). The 62 new checks
are all in the new suite; the existing suites are unchanged.

gdformat/gdlint: `uvx` is not in this container, but gdtoolkit 4 is installed directly
(`/usr/local/bin/gdformat`, `gdlint`). I ran those on every touched file, and `checks.sh` runs
them as well. Both pass.

New suite `tests/test_grip_sound.gd` (62 checks):
- the file: there, Ogg, about 1 s; the balancing values and the formula's corners;
- pitch: base at rest; rises when pressed (equals the formula); higher still when pressed
  harder; falls when eased off; at the same pressure a little higher with more progress (by
  its share only, volume unchanged); one thumb alone counts as the mean;
- volume rises and falls with the pressure;
- pull: lower base pitch, rises when pulled; deep one: the sound goes on into the pull section
  and drops to near the pull base;
- stops: release (and stays off), pop (at once, before the thumbs lift), crush, the game leaving
  the tree, pause (and stays off after closing the dialog until a new grip), level end (and
  stays off);
- effects off: the grip works but is silent; switching effects off mid-grip stops it, on again
  plays; page left: it stops, the round pauses and lets go, `play_grip` does nothing while away,
  and after returning it is still off until a new grip;
- no grip sound for a blackhead, by touch or by mouse.

### Browser check (headless Chromium, localhost)

Playwright 1.52 with its Chromium headless shell (build 1169), installed into the scratchpad.
Its missing libraries (nss, nspr, atk, atspi, Xcomposite, Xdamage) came from `apt-get download`
with the apt lists and cache in the scratchpad: no root, nothing installed in the system.
Viewport 360 × 640, real two-finger touches through CDP `Input.dispatchTouchEvent`. An init
script logged every `AudioBufferSourceNode` (`start`, `stop`, `loop`, buffer length), and
`playbackRate.value` was polled every ~60 ms. The grip was on the ripe pimple of tutorial step 1
(the real game in practice mode), with the thumbs 300 base px apart and moving in 4 base px per
step.

- Fresh export on port 8761, before the fix: the rate went 1.000 → 1.028 → … → 1.397 going in,
  but a new 1 s source started every ~0.8 to 1 s, at rate 1.000 until the next update.
- Fresh export on port 8762, after the fix:

| Thumbs (base px in, each) | playbackRate |
|---|---|
| 0 (just gripped) | 1.000 |
| 8 / 16 / 28 | 1.113 / 1.227 / 1.397 |
| back out to 20 / 12 / 4 | 1.317 / 1.237 / 1.157 |
| in again to 20 | 1.317 |
| held still at 20 for ~3.5 s | 1.317 (no new source) |
| released | stopped |

  One source for the whole grip, `loop = true`, stopped on release. Going out falls by 0.020 per
  step (0.6 × 2/60); going in rises by 0.028 because the progress rises too (it never falls).
  Screenshot: `reports/grip_sound_browser.png`.

### What was not verified

- **How it sounds.** Nobody listened to it: not on a phone, not anywhere. Whether the creak
  reads as rubbery and not annoying, whether -24 to -6 dB sits right under the music (-14 dB)
  and the effects, and whether the pitch range is pleasant are all untested. Those are
  balancing values and the parameters at the top of `tools/make_grip_sound.py`.
- The volume in the browser: only the engine side is tested (`volume_db`); the gain nodes were
  not inspected.
- iOS Safari and Android Chrome (whether `source.loop` plus runtime `playbackRate` behaves
  there as in Chromium, and whether the seam is clean after Vorbis decoding there).
- The pitch steps once per frame with no smoothing; the browser jumps to the new
  `playbackRate.value`. With phone drag events at 60 Hz this should be smooth, but it was not
  listened to for zipper noise.

### Open for the planner

- Fix the music's loop gap the same way (flag around `play_music`), if anyone hears it. Its
  pause and resume go through the engine's `_restart`, which makes a source without the
  flag, so it would need care.
- If the creak sounds wrong on a phone, the generator can make variants quickly (seed, base
  frequency, smear, formant).
