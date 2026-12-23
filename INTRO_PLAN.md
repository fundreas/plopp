# Intro story ("Vorgeschichte")

A spoken intro of five cards that plays once, the very first time the game is opened, right
after the install offer (installed or skipped). Each card is an animated comic picture with one
voice memo. After the last card the music starts and the player is in the main menu.

This file is the spec for this feature (`PLAN.md` stays untouched). It has two steps:

- **Step 1** builds the intro as a self-contained scene from new files only. It can run in
  parallel to other work.
- **Step 2** hooks it into the start of the game and remembers that it was played.

`CLAUDE.md` applies to everything here (checks, conventions, test rules, reports).

## 1. What the player gets

1. The app opens. In a browser tab the install offer shows as before ("Installieren" /
   "Überspringen").
2. Once the offer is gone (or there was none), the intro starts with card 1 instead of the
   menu. No music yet.
3. Each card shows its picture and plays its memo by itself as soon as the card appears.
4. While the memo plays there are no buttons. When it is over, two icon buttons appear: replay
   (the memo of this card again, the buttons hide again while it plays) and next (the following
   card).
5. "Next" on card 5 ends the intro: it is noted as seen, the menu shows, the game music starts.
6. From then on the intro never shows again on this device.

There is no skip button and no text on the cards: the memos carry the story.

## 2. The five cards

The memos are in `apf-memos/plopp_memo_1.mp4` to `plopp_memo_5.mp4` (AAC audio, lengths about
3.2 s, 8.3 s, 9.5 s, 17.1 s and 4.5 s). Memo N belongs to card N.

"He" below is the game's figure: the man of `assets/character/face_neutral.svg` (made by
`tools/make_face.py`): ginger hair swept up with high temples, ginger stubble with moustache and
chin beard, blue eyes, fair skin with freckles, olive green hoodie. He must be recognisable as
the same person on every card. Private reference photos are in `apf-photos/` (not in git; look
at them, never copy them into the game).

| Card | Picture | Animation |
|---|---|---|
| 1 | He stands there, whole body visible, facing the viewer and looking at them. | He waves with one arm up high: the upper arm stays raised, the forearm swings from the elbow, the open hand follows a moment later. |
| 2 | He stands close in front on the left (so near that his legs are out of the picture), one index finger raised. Further back his girlfriend: straight blond hair down to the shoulders with a side parting, a round face with a big smile, a flight attendant of Austrian Airlines in the all red uniform (open blazer over a waistcoat with a golden zip, pencil skirt, red tights, red pumps, red scarf knotted at the side, name tag), holding the handle of a trolley suitcase. Sky in the background. | His mouth moves as if talking while the memo plays (and rests when it is over). A plane flies across the sky, is gone for a few seconds, then comes again, over and over. |
| 3 | Close-up of his face, zoomed in so far that only forehead, eyes and nose fit (he talks here, so the still mouth stays out of the picture). On his forehead one big pimple, glossy and rosy with a creamy head: clearly a pimple, but not ugly. | The pimple stays where it is and breathes: it gets a little bigger and smaller, its cream too, and it blushes while swollen. |
| 4 | He sits at a laptop wearing oval nerd glasses, with a very wide grin (teeth showing), the pimple of card 3 on his forehead. This is him programming this game. | He hammers on the keyboard: both hands hit the keys hard and fast, out of step with each other, the laptop shakes slightly with the hits. |
| 5 | He stands there, whole body, wearing a Santa hat, the pimple on his forehead, in front of a nicely decorated Christmas tree. Next to the tree a fireplace. | The fire in the fireplace sways slowly. (Tree lights may twinkle gently.) |

Only what the table says moves strongly. Small life elsewhere (blinking, slight breathing) is
welcome as long as it does not distract from the memo.

The plane is plain white with a red and white tail fin; no airline name or logo is written
anywhere.

## 3. Step 1: the intro scene (new files only)

### 3.1 Sound files

- Convert the five memos to `assets/sounds/intro_1.ogg` … `intro_5.ogg` (Vorbis, mono, 44.1 kHz).
  `ffmpeg` is not installed; GStreamer is (`gst-launch-1.0` with `qtdemux`, `faad`/`avdec_aac`,
  `audioconvert`, `audioresample`, `vorbisenc`, `oggmux`).
- Keep the conversion as a script, `tools/make_intro_sounds.sh` (reads `apf-memos/`, writes the
  five files), so new recordings can be converted again.
- The five files should sound about equally loud and clearly louder than the music would be.
  Cut silence of more than about 0.3 s at the start and end if there is any.
- With these names `SoundManager.get_stream("intro_1")` finds them without a code change.
- `apf-memos/` holds private originals like `apf-photos/`: add it to `.gitignore`, and put a
  `.gdignore` into both folders so Godot neither imports nor exports them (`apf-photos/` has
  `.import` files today and the export preset packs all resources: delete those `.import`
  files).

### 3.2 Scene and scripts

- `scenes/intro.tscn` with `scripts/intro.gd` (`class_name Intro`), a `Control` filling the
  screen. It can be started on its own (`godot --path . res://scenes/intro.tscn`).
- One card visible at a time. Each card is its own drawing component under `scripts/intro/`
  (for example `intro_card.gd` as the shared base and one script per card), plus shared pieces
  where two cards need the same thing: the standing figure appears on cards 1, 2 and 5 with
  different arms, mouth and hat, so draw it once with parameters.
- Drawn by code like the rest of the game (`_draw`, colours and outlines from `Style`, the dark
  outline look of the pimples and icons), so the animations are free and need no image files.
  The existing `face_neutral.svg` may be used as a texture where it helps (card 3 is that face
  zoomed in, with the pimple drawn on top; a figure's head may be that image scaled down with
  mouth, glasses or hat drawn over it). The pimple of card 3 is an own drawing, not a `Pimple`.
- The base resolution is 720 × 1280 with stretch aspect `expand`: the visible area can be wider
  or taller. Backgrounds fill the whole visible rect; the picture's content sits centred in the
  720 × 1280 area.
- No clock of its own: `Intro.advance(delta)` (called from `_process`) drives the memo timer and
  every card animation, like `Game.advance`. Animations are frame rate independent and loop
  without a visible jump.

### 3.3 Behaviour

- `Intro.start(wait_for_tap: bool)` shows card 1. The scene's `_ready` calls it with
  `Intro.needs_tap()`.
- A browser only lets sound play after the player touched the page. After the install offer's
  tap that is the case; when the game is opened from the home screen it is not. So:
  `needs_tap()` is false outside a browser, and in a browser true unless one of the audio
  contexts in `window.ploppAudio` (see the export preset's head include) has state `running`.
  With `wait_for_tap` card 1 shows its picture (animated) under one large play button; the tap
  on it starts the memo. Without it the memo starts at once.
- The memo plays through an `AudioStreamPlayer` of the intro itself (it must be stoppable),
  stream from `SoundManager.get_stream("intro_<n>")`.
- A memo is over when its stream length plus a short tail (about 0.3 s) has passed in
  `advance` time. Do not rely on the player's `finished` signal (sample playback in the Web
  build). A hidden browser page runs no frames and its audio is suspended, so both stand still
  together.
- No sound to play (file missing, or effects switched off: `SoundManager.effects_on`): the card
  stays for a short minimum time (about 1.5 s), then the buttons appear. Nothing breaks, no
  error or warning.
- Buttons: two `IconButton`s side by side at the bottom, at least 96 px, replay on the left,
  next on the right. Add `IconButton.Kind.REPLAY` (a circular arrow) and `Kind.PLAY` (a
  triangle, for the start tap); `Kind.NEXT` exists. They fade or pop in when the memo is over
  and are not clickable before.
- Replay: stops what plays, hides the buttons, plays this card's memo from the start.
- Next: stops the memo, shows the following card, plays its memo. Cards change with a short
  cross-fade (about 0.3 s).
- Next on card 5: the intro emits `finished` once and does nothing further (step 2 decides what
  follows). Leaving the scene stops the memo (`_exit_tree`).
- Read-only state for tests and step 2: current card number, whether the memo is playing,
  whether the buttons show.

### 3.4 Limits of step 1

Step 1 creates new files and touches existing ones only here:

- `scripts/icon_button.gd`: the two new kinds.
- `tests/test_suite.gd`: the new suite in `SUITES`.
- `.gitignore`: `apf-memos/`.

Nothing else: not `main_menu`, `GameState`, `SaveManager`, `SoundManager`, `export_presets.cfg`,
`CLAUDE.md` or `assets/README.md`. The working tree holds someone else's uncommitted changes
(grip sound: `assets/README.md`, `assets/sounds/grip.ogg`, `data/balancing.tres`,
`scripts/resources/balancing.gd`, `tests/test_grip_sound.gd`, `tools/make_grip_sound.py`): leave
them alone and never commit them. After step 1 the game itself behaves exactly as before; the
intro is only reachable by starting its scene.

### 3.5 Tests and proof

- New suite `tests/test_intro.gd` (extends `test_base.gd`), driven through `advance(delta)` and
  routed input (`_tap_button`):
  - card 1 shows first; cards come in order 1 to 5; card N uses stream `intro_N`;
  - the memo starts by itself with the card; buttons are hidden and not clickable while it
    plays, and show once length plus tail has passed;
  - replay restarts the same card's memo and hides the buttons again;
  - next goes on; next on card 5 emits `finished` exactly once;
  - `start(true)`: no memo before the tap on the play button, then as usual;
  - effects off: no memo plays, buttons show after the minimum time;
  - the plane of card 2 crosses, stays away for its pause and comes again; the mouth of card 2
    only moves while the memo plays;
  - big steps and small steps of `advance` end in the same state (frame rate independence);
  - both buttons are at least 96 px;
  - leaving the scene leaves no memo playing.
- `tools/checks.sh` passes (it includes gdlint, gdformat and the Web export).
- Screenshots of all five cards at 720 × 1280 (the way `CLAUDE.md` describes, portrait Weston)
  in `reports/intro_card1.png` … `intro_card5.png`, each one also at a second animation moment
  where that shows the motion (wave, plane, pimple). Look at them and improve the drawings
  until every card reads at a glance: the same man each time, the red uniform and the trolley,
  the plane, the pimple, glasses and grin, tree, hat and fire.
- Report `reports/intro.md` with the `## Progress` block at the top: what was built, how to
  start the scene, how to convert new memos, the screenshots, and what step 2 still has to do.

## 4. Step 2: into the game

Only after step 1 is done and looked at.

- **Remembered once:** `SaveManager.intro_seen()` / `set_intro_seen()`, stored like the sound
  switches: in the browser the localStorage entry `intro_seen` = `true`, elsewhere the key
  `intro_seen` in `user://save.json`. localStorage switched off (private mode) means the intro
  plays at every start; that is accepted.
- **Start:** the main menu, when the intro was not seen, starts no music and, once the install
  offer is closed (or right away if none shows), changes to the intro scene
  (`GameState.show_intro()`). The install offer keeps showing once per start
  (`InstallPrompt.asked`), so it does not come back after the intro.
- **End:** `finished` leads to `GameState.finish_intro()`: note it as seen, go to the menu. The
  menu then starts the music as it does today.
- **Page left during the intro:** `SoundManager.left` needs no pause dialog here; outside a
  browser the memo timer and the animations stand still while `SoundManager.away`.
- **Tests:** a fresh test save would now send every menu test into the intro. `reset_save()` in
  `test_base.gd` marks the intro as seen by default; `test_intro.gd` and new flow checks clear
  it on purpose: first start goes menu → intro → menu with music, second start goes straight to
  the menu with music, no music sounds during the intro, the install offer comes before the
  intro. `tools/screenshots.gd` marks it seen as well.
- **Docs:** `CLAUDE.md` (architecture: `Intro`, the save key, the start flow, the new suite),
  `assets/README.md` (the five `intro_N` sounds and how to replace them), the report.
- **Phone check:** `tools/serve_phone.sh`, on a real phone in a fresh tab (cleared site data):
  install offer → skip → card 1 speaks by itself; installed and opened from the home screen →
  play button on card 1. On iOS an installed app has its own storage, so the intro plays once
  more there; that is accepted.
