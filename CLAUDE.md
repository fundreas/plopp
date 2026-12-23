# Plopp

The app is called "Plopp" (title, home screen name, project name); it was "Pickel-Plopp" before.

A small browser minigame (mainly for phones) in which the player pops pimples on a comic face with
two thumbs: each thumb presses its side of the pimple, the head comes out slowly while both sides
stay even, and the pimple itself shows what to do (shape, colour, arrows). The mouse only works
menus and swipes blackheads. Built with Godot 4 / GDScript, exported
to Web, hosted statically.

## Spec

- `PLAN.md` (German) is the spec. Do not edit it. Work its section 8 steps in order.
- Phase 1 (MVP) must be complete and playable before anything from a later phase is started.
- Built: Phase 1 (report `reports/phase1.md`), Phase 2 (`reports/phase2.md`), Phase 3 "Quetschen
  und Ziehen" (`reports/phase3.md`), Phase 4 "Daumenarbeit" (`reports/phase4.md`; replaced the
  pressure mechanic of 3.2 and phase 3 completely), Phase 5 "Ruhiger, klarer, hübscher"
  (`reports/phase5.md`: refill pacing, unripe not grippable, fixed bar under the HUD, new look,
  tutorial), Phase 6 "Fingerspitzengefühl" (`reports/phase6.md`; replaced steps, thumb bar and
  mistake counter with continuous side pressure, progress and irritation, the pimple as the
  display, uneven growth, a new tutorial). Phases 3 to 6 were added to PLAN.md after phone tests.
  Phase 7 (Politur) only on explicit request.

## Engine

- Godot **4.7.2-stable**, pinned in `.godot-version`. `tools/checks.sh` fails if `godot --version`
  differs.
- Renderer is Compatibility (required for Web). Do not change it.
- Web export templates live in `~/.local/share/godot/export_templates/4.7.2.stable/` (web templates
  only). Export preset is "Web", threads off, output `build/web/index.html`.
- The Web build is a home screen app (PWA, export preset options `progressive_web_app/*`):
  manifest with `display: standalone` and portrait, a service worker that caches all files
  (cache first: a new deploy arrives one start late; a local test server needs a fresh port after
  each export), icons from the project icon `assets/ui/icon.svg`. The page is `web/shell.html`
  (`html/custom_html_shell`): the loading screen "Fundreas presents" with a progress bar,
  shown at least 1.4 s and until the splash scene calls `window.ploppReady()` (or 4 s after the
  engine started); Godot's own boot splash image is off, its colour matches. There is no
  install offer in the game any more. The preset's `html/head_include`
  holds the Apple meta tags and a script that silences a hidden page: a hidden page runs no frames, so
  it wraps the `AudioContext` constructor (the engine's contexts end up in `window.ploppAudio`),
  `suspend()`s them on `visibilitychange`/`pagehide` and `resume()`s them when visible again
  (`pageshow`), or on the next touch, click or key if the browser refused (iOS). Another
  script makes buffer sources made while `window.ploppLoopStart` is true loop natively (grip sound). Never pause and
  resume the music stream for this: in the Web build `stream_paused = false` on a playing
  sample starts a second copy.

## Checks

```sh
tools/checks.sh           # version, import, main scene, logic/flow tests, gdlint, gdformat, Web export
tools/checks.sh --clean   # same, after deleting .godot/ (fresh-checkout import)
```

- Exit code non-zero if any check fails. Any Godot output line starting with `ERROR`/`WARNING`
  (incl. `SCRIPT`/`USER` variants) or reporting a missing resource is a failure.
- Takes a few seconds. Extend this script when a step adds a check.
- `tests/run_tests.gd` (launcher) → `tests/test_suite.gd` (runner) → suites `test_pimples.gd`,
  `test_game.gd`, `test_thumbs.gd`, `test_flow.gd`, `test_tutorial.gd`, `test_grip_sound.gd`, `test_intro.gd`, all extending `test_base.gd` (shared helpers, `_check`). Add
  checks to the suite that fits; a new suite goes into `SUITES` in `test_suite.gd`. gdlint caps
  files at 1000 lines and classes at 20 public methods (`Pimple` and `Game` are near it: prefer
  private helpers or read-only properties). The launcher loads the runner after the first frame on purpose: a `--script`
  main loop is compiled before autoloads exist, so anything naming `GameState`/`SoundManager`/
  `SaveManager` (or a class that does, like `Game`) must not be referenced from the launcher
  itself. `tests/` is excluded from the Web export (`exclude_filter`).
- Tests never touch the real save: the runner sets `SaveManager.save_path` to
  `user://test_save.json` before anything reads it, and checks that `user://save.json` is unchanged
  afterwards. Do the same in any script that ends levels (`tools/screenshots.gd` does).
  `reset_save()` counts the intro as seen for the run (in memory, the test save stays
  missing), so the menu stays the menu; first-start tests call `reset_save(false)`.
  `tools/screenshots.gd` notes it the same way (`set_intro_seen(false)`).
- Routed input: `_send_touch`/`_send_drag`/`_tap_button` in `test_base.gd` push real
  `InputEventScreenTouch`/`ScreenDrag` through `Input.parse_input_event` (window coordinates,
  `root.get_final_transform() * canvas_pos`; headless the window is 64×64 and the visible rect
  1280×1280). Buttons react to touches through Godot's mouse-from-touch emulation, like in the
  browser. `_send_mouse`/`_send_mouse_motion`/`_click_button` send real mouse events.
- Logic-test helpers: `_grip` (thumbs 0 and 1 left and right of a pimple at whole-pixel
  positions, so travel is exact), `_thumbs_to(game, pimple, left, right)` (travel per thumb in the
  current direction; after a section switch it measures from where the thumbs were, like the
  game), `_press_to` (the same in side pressures, the lead included), `_calm_aim`, `_work` /
  `_work_irritated` (a whole pimple through the game, clean or irritated), `_work_pimple` (a
  pimple without a game), `_record` (signals as strings, without `hurt`). `QUIET` and
  `ONLY_SQUEEZE` games grow every squeeze/pull pimple evenly; deep ones and bosses always get a
  rolled lead: tests set `Pimple.lead` (setting it also ends a running shift).
  One suite or several: `godot --headless --path . --script res://tests/run_tests.gd --
  test_thumbs.gd` (file names as user arguments; none runs all).
- Screenshots: `godot --path . --display-driver wayland --rendering-driver opengl3 --resolution
  720x1280 --script tools/screenshots.gd -- reports/<step>` (saves at 720x1280). Use a portrait
  Weston: the container's `wayland-0` is 1920x1080 landscape (shots come out 2275x1280) and
  crashed once. Start `weston --backend=headless --renderer=gl --shell=kiosk-shell.so --no-config
  --width=1080 --height=1920 --socket=wayland-1 --idle-time=0` in the background and run with
  `WAYLAND_DISPLAY=wayland-1` (see `reports/phase1.md`, `reports/phase2.md`).

## Architecture

- `GameState` (autoload): levels (`data/levels/levels.tres`, a `LevelList`), current level,
  balancing, last result, unlocking, scene changes (`start_from_splash()`; "Spielen" = `start_playing()`: the tutorial
  until it was seen, then the level select). `SaveManager` (autoload): best score/stars per
  level id and the tutorial version last seen in `user://save.json` (`{"version": 1, "levels":
  {...}, "tutorial_seen": 2, "music": true, "effects": true, "intro_seen": true}`; the two `IconButton`s of `SoundSwitches` (in the menu and the pause dialog; speaker =
  music, screaming face = effects, struck through while off) call `SaveManager.set_switch_on`
  (in the browser the localStorage entries `music` and `effects` = `true`/`false`, elsewhere
  the save's keys of those names) and set `SoundManager.music_on` (pauses the music) and
  `effects_on` (`play()` does nothing); `SaveManager.TUTORIAL_VERSION` is 2 since phase 6; no key means 0,
  phase 5's `true` means 1, so older saves get the new tutorial once); `intro_seen()` /
  `set_intro_seen()` like the switches (in the browser the localStorage entry `intro_seen` =
  `true`, elsewhere the save's key, only `true` counts; also kept in memory for the run, so with
  localStorage off it plays once per start; `set_intro_seen(false)` notes it for the run
  only); broken files mean a fresh start. `SoundManager` (autoload): `play(name)`, silent when `assets/sounds/<name>.(ogg|wav|mp3)`
  is missing; `play_music(name)` loops one file quietly across scenes (the main menu starts `music`; a browser lets it sound from the first tap on).
  Grip sound: while two thumbs hold a pimple, `Game.advance` calls `SoundManager.play_grip(volume_db)`
  every frame with `Balancing.grip_volume_db(mean side pressure, progress)` (values in the
  `Grip sound` group): a sizzle at fixed pitch, nearly silent at first, louder with the
  progress, fading when the thumbs ease off. It is an effect: nothing while `effects_on` is off,
  `quiet` or `away`. It loops `assets/sounds/grip.ogg`, CC0 steam hisses scattered into a steady
  seamless loop by `tools/make_grip_sound.py` (needs numpy and soundfile). `stop_grip()` comes
  from `Game._clear_press` (release, pop, crush, pause, level end), `Game._exit_tree`, the
  effects switch and `set_away(true)`. The engine's Web loop is not
  seamless (a new source from the `ended` event: a gap),
  so `play_grip` sets `window.ploppLoopStart` around `play()` and the page makes that source
  loop in the browser (`source.loop = true`, hooked on `createBufferSource`: the engine starts
  the source later, asynchronously). The music still loops the engine's way.
  A script that quits on its own calls `SoundManager.stop_all()` and waits a moment of real
  time first (the test runner does), or Godot reports the playing streams as leaks.
- All tuning values: `data/balancing.tres` (`Balancing`), including blackhead, deep one and boss.
  Per-level values (id, images, counts per type, uneven share and lead range, ripening factor,
  twitch, zones, time, star thresholds): `data/levels/*.tres` (`LevelData`). No numbers for these in code. A new level is a
  .tres plus one entry in `levels.tres`, no code.
- Thumb distances (full travel, grip) are px in the 720 × 1280 base resolution. Rule edges
  (balance limit, too hard margin, the pop at progress 1) compare with `Pimple.EDGE` of rounding
  room. Keep values as floats, never packed in a `Vector2` (float32).
- `Game` drives everything through `advance(delta)` (called from `_process`); `Pimple` and the
  `Character` twitch have no clock of their own. Input goes through `Game.handle_touch(index,
  pressed, pos)`/`Game.handle_drag(index, pos)` (touch: two-thumb grip, one-finger blackhead
  swipe, a finger landing on a sore spot) and `Game.handle_mouse_button(pressed, pos)`/
  `handle_mouse_motion(pos)` (mouse: blackhead swipe; a click on another pimple only shows "Zwei
  Daumen am Handy!"). Tests use the same calls.
- Touch and mouse are separate: "emulate touch from mouse" is off (the project default, so not in
  `project.godot`); `Game._unhandled_input` ignores mouse events with
  `device == InputEvent.DEVICE_ID_EMULATION` (made up from touches for the buttons). The Web
  build calls `preventDefault` on touch events, so the browser sends no extra mouse events.
- `Pimple` knows no input details and owns the rules of a pimple: its sections (`sections`,
  `Balancing.Motion` per section: squeeze/pull one, deep one and boss `deep_sections` /
  `boss_sections`), side pressures (`pressure_left/right`, 0 to 1: the thumb's travel over
  `squeeze_full_travel`/`pull_full_travel` plus the thick side's `lead`, capped at 1),
  `progress` (rises at most 1/`give_time` per second up to the weaker side while the sides differ
  by at most `balance_limit`; never falls), `irritation` and `peak_irritation` (excess × rate, an
  excess never counting for more than the travel of the thumb that causes it; full = crushed,
  not the boss), uneven growth (`lead`) and `shifts` (the lead moves over to the other side in
  `shift_time`). The game measures each thumb's travel from where it was when the grip formed
  (and anew when the pimple switches from squeeze to pull), along the line to the pimple, in
  screen space (so shake and twitch are no travel), and hands it over with
  `set_travel(left, right, angle)`; everything time-based runs in `Pimple.advance` and is frame
  rate independent. Lifting is `release()`/`cancel_press()`: progress stays, side pressure goes.
- `PimpleLook` (`scripts/pimple_look.gd`, owned by each pimple) draws it: two halves as triangle
  fans with per-vertex colours following springy displayed pressures, egg shapes, head / pore and
  core, shine, droplet, halo, pale pressure spots, arrows (`arrows()`: big pulsing on the side
  behind, small back arrow on the side ahead), the magnifier (`magnify`), pops, crater, smear,
  sore spots. It never changes the rules. There is no bar: `Game.TOP_AREA` (the HUD's bottom) is
  where floating texts stop; the figure fills the width under the HUD.
- `Splash` (`scenes/splash.tscn`, the main scene): the title "Plopp" whose "o" is a big
  ripe pimple, no words besides. A tap anywhere (a touch or click that began on it, or the
  accept key; taken in `_input`, before the GUI) pops it (`pop()`, sound `pop`); after
  `Splash.POP_TIME` its content covers the screen and `GameState.start_from_splash()` goes to
  the intro (until it was played to its end once) or the menu. `advance(delta)` drives it. The
  tap is also the user gesture a browser wants for sound, so the intro's memo plays at once.
  Before the very first intro (`Splash.gift`, set from `SaveManager.intro_seen()` when it
  opens) it draws a Christmas card instead (`GiftCard`, `scripts/gift_card.gd`, drawing only):
  the words of `GiftCard.LINES` fading in letter after letter on a snowy night under a string
  of lights, then a present. A tap before the present is there (`revealed`) only brings
  everything up; the next one opens it. A touch's made-up mouse click is ignored, so one tap
  counts once.
- Pause: `%PauseButton` (an `IconButton`, kind `PAUSE`, under the HUD's right end, in
  the tutorial too) and the back navigation open `PauseMenu` (`scenes/pause_menu.tscn`, last child of
  `game.tscn`) through `Game.pause()` (drops the held grip first; nothing after
  the end). The dialog pauses the scene tree ("Weiter", `SoundSwitches`, "Menü") and sets
  `SoundManager.quiet` (music paused, effects stopped, none start; the music is never started
  while off or quiet, only once it may sound: a browser lets a paused start sound anyway); `PauseMenu`
  and `SoundManager` run with `PROCESS_MODE_ALWAYS`. Back while a round runs
  (`PauseMenu.watch_back()`): in the browser a pushed history entry plus a `popstate` listener
  (pushed again on every back; removed with `history.back()` when the round's scene leaves),
  natively `quit_on_go_back = false` and `NOTIFICATION_WM_GO_BACK_REQUEST`, Escape
  (`ui_cancel`, which also closes the dialog). All of them emit `requested`.
- Leaving the page or app (screen off, other app or tab): `SoundManager.set_away(true/false)`
  is the one entry point (in the browser a `visibilitychange`/`pagehide`/`pageshow` callback,
  natively `NOTIFICATION_APPLICATION_PAUSED`/`RESUMED`; tests call it). Away it mutes the master
  bus (`away`, `is_music_playing()` is false) and emits `left` once, which `Game` connects to
  `pause()` (so nothing happens after the end or outside a round or the tutorial). Back, the
  sound comes back and the dialog stays open. Outside a browser `Game` also pauses on
  `NOTIFICATION_APPLICATION_FOCUS_OUT` (sound stays).
- `PloppTitle` (`scripts/plopp_title.gd`): the title "Plopp" with hopping letters and a ripe
  pimple for the "o". The menu's `%Title` is one (fits its width, lets taps through); the
  splash draws the same title through its static functions (`layout_for`, `draw_letters`,
  `draw_pimple`). The level select's `%Background` is a `MenuBackground` with `pimples = false`
  (sky and rays only, taps go through). A locked `LevelButton` shows `SECRET_NAME` ("???")
  instead of its level's name.
- `MenuBackground` (`scripts/menu_background.gd`, the menu's `%Background`): a warm sky with
  turning rays on which a few pimples (three slots, each pausing between two) come up at random
  places, grow, ripen and pop by themselves; a
  tap pops one early (`pop_at`, sound `pop`). `DancingButton` (`scripts/dancing_button.gd`): the main menu's two buttons
  ("Play" orange with a triangle, "Tutorial" red with a question mark: `label` and `symbol` are
  drawn by the script, the Button's own text stays empty; these two are English on the user's
  wish). Each has its own colour (`fill`, the theme's boxes recoloured) and dances like an old cartoon figure: squash
  and stretch on its bottom edge in a beat, a sway over two beats, `offbeat` so neighbours differ;
  held down it ducks. Scale and rotation are set every frame (a container resets them when it
  sorts).
- Font: Fredoka (OFL, `assets/ui/fonts/`), semi-bold through `assets/ui/font.tres` (a
  `FontVariation`), set once as the project's `gui/theme/custom_font`: every Control and
  `ThemeDB.fallback_font` (what `Style.draw_text` draws with) use it.
- `Style` (`scripts/style.gd`): shared colours, rounded panel style boxes, outlined text and the
  thumb symbol; HUD, hints, pimples and tutorial use it. No image files for any of it.
- Pacing: a round starts with `LevelData.pimples_at_start` (1); a new pimple comes when fewer
  than `max_pimples_on_screen` are active and `refill_delay` has passed since the last one
  appeared or left. Unripe pimples cannot be gripped (`Pimple.ripe`; "Noch nicht reif!", no
  penalty).
- Tutorial (`scenes/tutorial.tscn`, `Tutorial`): instantiates the real `game.tscn` with
  `Game.practice = true` (no clock, score, Aua, end, spawning or HUD) and places frozen pimples
  (`Pimple.frozen`) itself; `Tutorial.advance(delta)` drives game and steps like `Game.advance`.
  Step 5 (mistakes) holds its pimple's progress until the lopsided and then the too hard reaction
  were each seen for `SEE_TIME` while the irritation rose. Its buttons are `IconButton`s:
  `%HomeButton` (house: marks it seen, back to the menu), `%NextButton` (arrow), and the game's
  pause button with the same dialog (its "Menü" marks the tutorial seen as well).
- Intro (`INTRO_PLAN.md`; `scenes/intro.tscn`, `Intro`, cards in `scripts/intro/`, drawn by
  code, his head is `face_neutral.svg`; `IntroPimple` is the story's one pimple, huge on card 3
  and on his forehead on cards 4 and 5): five cards, each plays its memo `intro_<n>` on the
  intro's own `%MemoPlayer` by itself; when it is over (stream length + `MEMO_TAIL` of
  `advance()` time, not the player's signal) replay and next pop in; next on card 5 starts
  the way out (`is_leaving()`): for `LEAVE_FADE` the intro's music turns down
  (`SoundManager.music_level`, 1 to 0: the volume of the music's own bus `Music`, which also
  reaches a sound the browser plays; a new piece starts at 1) while a pimple grows over the
  card, then it bursts (`LEAVE_BURST`, sound `pop`, `PloppTitle.draw_burst` like the splash)
  and only then `finished` is emitted. In a browser before any audio context runs (`Intro.needs_tap()`) card 1 waits
  under a play button (after the splash's tap one runs). Start flow: the splash's tap, while
  `SaveManager.intro_seen()` is false, leads to `GameState.show_intro()`, which
  connects `finished` to `GameState.finish_intro()` (note it seen, back to the menu, which
  starts the music; the menu always does). With `Intro.MUSIC_ON` (a constant, `true`; `false` means no music in the intro) `Intro.start`
  plays the intro's own music under all cards
  (`SoundManager.play_music(Intro.MUSIC, Intro.MUSIC_VOLUME_DB)`: `intro_music`, quieter than
  the game's, obeying the music switch); the menu's `play_music("music")` replaces it
  (`play_music` swaps pieces with stop and play and sets the volume; `SoundManager.music_name`
  is the piece asked for). The game's music is never started before or during the intro, not
  paused. `SoundManager.left` needs no dialog here; outside a browser
  `Intro.advance` pauses the memo and stands still while `SoundManager.away` (in the browser a
  hidden page runs no frames, and `stream_paused` would start a second copy). Opened directly
  (`godot --path . res://scenes/intro.tscn`, tests, `tools/intro_screenshots.gd`) it ends
  nowhere. New memos: `tools/make_intro_sounds.sh` (see `assets/README.md`).
- Pimple types are one class (`Pimple.kind`: `SQUEEZE`, `PULL`, `BLACKHEAD`, `DEEP`, `BOSS`), not
  subclasses. Signals: `popped(clean)`, `failed(reason)` (blackhead only), `burst`, `crushed`,
  `irritated` (past the clean threshold: the combo breaks), `hurt(amount)` (irritation rise; the
  game adds `amount × aua_full_irritation` Aua), `section_done(section)`, `shifted`. The figure
  squints (twitch image) while any irritation rises and is relieved (neutral, "Aaah…", sound
  `relief`) after a clean pop.
  `BURST` and `CRUSHED` leave a sore spot (`is_sore()`, 15 s). `GameState.uses_mouse` (last
  press was a real mouse) picks the first-appearance hints.
- Names that clash with Godot globals do not work as enum names (`Side` is a global enum).
- Pimple positions are normalized (0 to 1) relative to the character image
  (`Character.image_rect()`). The rig (image + pimples) moves by shake offset + twitch offset.

## Reports

Write each step's report to `reports/<step>.md`, with the `## Progress` block at the top.
`tools/serve_phone.sh` exports and serves `build/web` over https on the LAN, port 8000, with a
self-signed certificate in `build/cert` (phone tests; Web audio needs https or localhost, over
plain http the engine's audio start-up fails).
Screenshots go to `reports/` too. Bot simulations for balancing are scratch scripts, not in the
repo (see the phase reports for the bots' rules). `reports/`, `tools/` and `build/` contain a
`.gdignore`, so Godot neither imports nor exports them (`build/.gdignore` is tracked, the rest of
`build/` is ignored).

## Conventions

- GDScript style is enforced by `gdlint` and `gdformat` (gdtoolkit 4, default settings). Run
  `gdformat <file>` before checks. Tabs for indentation, static types everywhere (`-> void`,
  `var x: int`).
- UI text is German ("Spielen", "Nochmal", "Menü"). Code identifiers, comments and file names are
  English, using the names from `PLAN.md` section 6 (`game_state.gd`, `LevelData`, `UNRIPE`, ...).
- Commit `.gd.uid` files next to their scripts. Scenes reference scripts by `uid` and `path`.
- Nodes accessed from code use unique names (`%PlayButton`) and `@onready` typed variables.
- Do not create empty stub files for scripts/scenes the plan lists but no step has built yet.
  Empty folders hold a `.gitkeep`.
- Touch targets at least 96 px in the 720 × 1280 base resolution.
