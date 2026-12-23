# Leaving the page: silence and pause

## Progress

Status: done
- [x] SoundManager: `away`, `set_away()`, `left`, web listeners, native notifications
- [x] Game: pauses on `left`, native focus out
- [x] Page script in `head_include` (suspend/resume the AudioContext)
- [x] Tests (test_flow, test_tutorial)
- [x] checks.sh: all passed, 1545 checks
- [x] Browser verification (headless Chromium, fresh export, port 8731)
- [x] CLAUDE.md
Now: finished

## Report

Loose task (no plan): when the page or app is left, all audio stops; a running round pauses;
on return the audio continues with one copy of the music.

### What was built

- `SoundManager` (`scripts/autoload/sound_manager.gd`):
  - `set_away(value)` is the one entry point. It is idempotent: setting the same value
    twice does nothing. Away, it mutes the master bus and emits `left` (once per leave).
    Back, it unmutes. While away, `is_music_playing()` is false. The music stream is never
    paused or resumed for this (the Web build would start a second copy).
  - Web: one `JavaScriptBridge.create_callback`, on `document` `visibilitychange` and
    `window` `pagehide`/`pageshow`. `pagehide` means away; otherwise away means
    `document.visibilityState == "hidden"`. It is read as text.
  - Native: `NOTIFICATION_APPLICATION_PAUSED`/`RESUMED` call `set_away`.
- `Game`: `SoundManager.left.connect(pause)` in `_ready`. `pause()` already does nothing in
  practice, after the end, or when the dialog is open; outside a round no `Game` exists.
  Natively only (not in a browser), `NOTIFICATION_APPLICATION_FOCUS_OUT` also pauses the
  round, but leaves the sound on. On the web, canvas blur is not used: the hidden page
  covers switching apps and tabs, and blur would pause the round in cases nobody tested.
  Public methods are still 19 (only `_notification` was added).
- `export_presets.cfg` `html/head_include`: a second script wraps `window.AudioContext` /
  `webkitAudioContext` in a `Proxy` that collects the engine's contexts in
  `window.ploppAudio`. It calls `suspend()` on `visibilitychange` to hidden and on
  `pagehide`, and `resume()` when visible again (`visibilitychange`, `pageshow`). If a
  resume is refused, the next `touchend`/`mousedown`/`keydown` (capture, passive) tries
  again.
- `tools/checks.sh`: the Web export check also requires `window.ploppAudio` in
  `index.html`.
- CLAUDE.md: Web export paragraph (the silencing script, never re-pause the music) and a new
  paragraph after the pause one.

### Checks

`tools/checks.sh`: all passed. **1545 checks, 0 failed** (test_pimples 328, test_game 643,
test_thumbs 178, test_flow 211, test_tutorial 152, test_install 32). Before: the last commit
has no report with a count. By the new checks, it was 1505: test_flow +40, test_tutorial +3.

gdformat/gdlint: gdtoolkit is installed directly in this container (`/usr/local/bin`), and
`uvx` is missing, so I ran `gdformat scripts tests` / `gdlint scripts tests` directly. They
reformatted two files, then reported no problems. Inside `checks.sh` both passed.

New tests:
- `test_flow.gd` `_test_leave_round` (inside `_test_pause`):
  - leaving opens the dialog and pauses the tree; it is silent (bus muted, no music); the
    clock stands still over 5 frames;
  - leaving twice gives one `left`; back keeps the dialog open and makes it audible; leaving
    while the dialog is open changes nothing;
  - `NOTIFICATION_APPLICATION_PAUSED`/`RESUMED` on `SoundManager` do the same;
  - `NOTIFICATION_APPLICATION_FOCUS_OUT` on the game pauses but keeps the sound.
- `test_flow.gd` `_test_leave_outside_round` in the menu, the tutorial, the level select and
  the result screen: nothing pauses, it is silent, there is no music, the scene is unchanged,
  and afterwards it is audible again with music.
- `test_flow.gd`: leaving after `end_level` (before the result screen) opens no dialog.
- `test_tutorial.gd` `_test_nothing_to_lose`: leaving the page or losing focus in practice
  does not pause.

### Browser verification (real, headless Chromium)

Fresh export from `checks.sh`, served with `python3 -m http.server` on 127.0.0.1:8731 (a new
port). The browser was Playwright's Chromium headless shell 1148. Its missing system
libraries came from `apt-get download` into the scratchpad (no root; nothing installed in
the system).

Init script:
- hooks `AudioBufferSourceNode.prototype.start` (counts starts; the music is the 128 s
  buffer);
- overrides `document.visibilityState`/`hidden` and dispatches `visibilitychange`;
- holds `requestAnimationFrame` callbacks while "hidden", because a hidden page runs no
  frames. The first frame back then carries the whole hidden time as its delta.

| Situation | Context state | Music starts | Other |
| --- | --- | --- | --- |
| Menu, before a gesture | suspended (autoplay) | 0 | |
| After one click | running | 1 | |
| Menu hidden | **suspended** | 1 | |
| Menu visible again | **running** | **1** | |
| Tutorial hidden / visible | suspended / running | 1 | no dialog (practice) |
| Round hidden, 8 s | suspended | 1 | **0 frames** while hidden |
| Round visible again | running | **1** | **pause dialog open, clock still 1:56** |
| `resume()` refused (iOS-like) | still suspended | 1 | next click: running |

The round case proves the GDScript callback runs while the page is hidden. No frame ran in
those 8 s, yet the first frame back already found the tree paused: the clock read 1:56
before and after. Screenshots: `reports/leave_page_round_before.png`,
`reports/leave_page_round_back.png`.

### What was not verified

- **A real hidden tab.** Headless Chromium keeps a page `visible` when another tab is
  brought to the front: no `visibilitychange`, still running. So the "hidden" state was
  simulated by the override.
- **Real phones**: iOS Safari with the screen off, the installed home screen app (iOS and
  Android), Android Chrome app switching, and whether iOS really needs the gesture
  fallback or reports `interrupted`. None of this can be checked here.
- **Native Android/iOS builds**: there are no native exports. The `APPLICATION_PAUSED` /
  `FOCUS_OUT` paths are covered only by the tests sending the notifications.
- **Whether the sound is audible.** Silence in the browser was shown by the context state
  only, not by listening. The case "music switch off, leave, return" (music stays off) is
  covered by the code path (the stream is never touched) but was not run in the browser.

### Open for the planner

- On desktop builds, focus out now pauses a round (e.g. clicking the editor during a test
  run). `tools/screenshots.gd` has not been re-run; if its Weston window ever loses focus,
  shots of a round would show the pause dialog.
