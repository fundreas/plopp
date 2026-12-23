extends "res://tests/test_base.gd"
## Saving, unlocking, routed input and the scene flow with real touch events.


func run_tests() -> void:
	_test_save_round_trip()
	_test_save_broken_files()
	_test_save_tutorial_seen()
	_test_save_intro_seen()
	_test_unlocking()
	await _test_routed_one_finger()
	await _test_routed_squeeze()
	await _test_routed_pull()
	await _test_routed_sore_spot()
	await _test_routed_mouse()
	await _test_routed_swipe()
	await _test_flow()
	await _test_first_start()
	await _test_second_start()
	await _test_splash_taps()


func _test_save_round_trip() -> void:
	reset_save()
	_check(not FileAccess.file_exists(TEST_SAVE_PATH), "test save starts missing")
	_check_eq([SaveManager.best_score("face"), SaveManager.best_stars("face")], [0, 0], "fresh")
	_check(SaveManager.record("face", 1200, 1), "first result is written")
	_check(FileAccess.file_exists(TEST_SAVE_PATH), "save file created")
	_check(not SaveManager.record("face", 1000, 1), "worse result is not written")
	_check(not SaveManager.record("face", 1200, 1), "same result is not written")
	_check(SaveManager.record("face", 1100, 2), "more stars are written")
	_check(SaveManager.record("back", 300, 0), "a second level")
	SaveManager.reload()
	_check_eq(SaveManager.best_score("face"), 1200, "best score kept after reload")
	_check_eq(SaveManager.best_stars("face"), 2, "best stars kept after reload")
	_check_eq(SaveManager.best_score("back"), 300, "second level after reload")
	_check_eq(SaveManager.best_stars("chest"), 0, "unplayed level")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_check(data is Dictionary and data.get("version") == SaveManager.VERSION, "file has a version")
	var face: Variant = data.get("levels", {}).get("face") if data is Dictionary else null
	_check(
		face is Dictionary and face.get("best_score") == 1200 and face.get("best_stars") == 2,
		"file has best score and stars per level id (%s)" % [face]
	)
	reset_save()


func _test_save_broken_files() -> void:
	var broken := [
		"",
		"{not json",
		"[1, 2, 3]",
		"null",
		'{"levels": {"face": {"best_score": 900, "best_stars": 1}}}',
		'{"version": 99, "levels": {"face": {"best_score": 900, "best_stars": 1}}}',
		'{"version": "1", "levels": {"face": {"best_score": 900, "best_stars": 1}}}',
		'{"version": 1, "levels": "face"}',
		'{"version": 1, "levels": {"face": "900"}}',
		'{"version": 1, "levels": {"face": {"best_score": "900", "best_stars": 1}}}',
	]
	for text: String in broken:
		var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SaveManager.reload()
		_check_eq(SaveManager.best_score("face"), 0, "broken save %s: fresh start" % text)
		_check(not GameState.is_unlocked(1), "broken save %s: back locked" % text)
	_check(SaveManager.record("face", 500, 1), "broken save: new result written")
	SaveManager.reload()
	_check_eq(SaveManager.best_score("face"), 500, "broken save replaced by a valid one")
	# Partly broken: the valid level stays.
	var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	file.store_string(
		'{"version": 1, "levels": {"face": {"best_score": 700, "best_stars": 1}, "back": 5}}'
	)
	file.close()
	SaveManager.reload()
	_check_eq(SaveManager.best_score("face"), 700, "partly broken save: valid level kept")
	reset_save()


## "tutorial_seen" in the save file: the version of the tutorial last seen (phase
## 6 rewrote it: 2). Files from before phase 5 have none, phase 5 wrote `true`:
## both get the new tutorial once. Everything else in them still loads.
func _test_save_tutorial_seen() -> void:
	reset_save()
	_check(not SaveManager.tutorial_seen(), "fresh: tutorial not seen")
	_check_eq(SaveManager.TUTORIAL_VERSION, 2, "the phase 6 tutorial is version 2")
	for old: String in [
		'{"version": 1, "levels": {"face": {"best_score": 2350, "best_stars": 2}}}',
		(
			'{"version": 1, "levels": {"face": {"best_score": 2350, "best_stars": 2}},'
			+ ' "tutorial_seen": true}'
		),
	]:
		var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		file.store_string(old)
		file.close()
		SaveManager.reload()
		var name := "phase 5 save" if old.contains("true") else "phase 4 save"
		_check_eq(SaveManager.best_score("face"), 2350, "%s: best score loads" % name)
		_check_eq(SaveManager.best_stars("face"), 2, "%s: stars load" % name)
		_check(GameState.is_unlocked(1), "%s: Rücken stays open" % name)
		_check(not SaveManager.tutorial_seen(), "%s: the new tutorial is not seen yet" % name)
		SaveManager.set_tutorial_seen()
		SaveManager.reload()
		_check(SaveManager.tutorial_seen(), "%s: seen once shown, also after reload" % name)
		_check_eq(SaveManager.best_score("face"), 2350, "%s: the levels are kept" % name)
	SaveManager.record("back", 900, 1)
	SaveManager.reload()
	_check(SaveManager.tutorial_seen(), "a new result keeps seen")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_check(data is Dictionary and data.get("tutorial_seen") == 2.0, "file has tutorial_seen 2")
	_check(data is Dictionary and data.get("version") == 1, "file version stays 1")
	for text: String in [
		'{"version": 1, "levels": {}, "tutorial_seen": "yes"}',
		'{"version": 1, "levels": {}, "tutorial_seen": 1}',
		'{"version": 1, "levels": {}, "tutorial_seen": false}',
		'{"version": 1, "levels": {}, "tutorial_seen": true}',
		'{"version": 1, "levels": {}, "tutorial_seen": -3}',
		'{"version": 2, "levels": {}, "tutorial_seen": 2}',
	]:
		var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SaveManager.reload()
		_check(not SaveManager.tutorial_seen(), "%s: not seen" % text)
	for text: String in [
		'{"version": 1, "levels": {}, "tutorial_seen": 2}',
		'{"version": 1, "levels": {}, "tutorial_seen": 3}',
	]:
		var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SaveManager.reload()
		_check(SaveManager.tutorial_seen(), "%s: seen" % text)
	reset_save()


## "intro_seen" in the save file (outside a browser; in the browser it is the
## localStorage entry): only `true` counts. Older saves have none: the intro plays
## once more.
func _test_save_intro_seen() -> void:
	reset_save(false)
	_check(not SaveManager.intro_seen(), "fresh: intro not seen")
	SaveManager.set_intro_seen(false)
	_check(SaveManager.intro_seen(), "noted for this run")
	_check(not FileAccess.file_exists(TEST_SAVE_PATH), "noted for this run: nothing written")
	SaveManager.reload()
	_check(not SaveManager.intro_seen(), "noted for this run: gone at the next start")
	reset_save()
	_check(SaveManager.intro_seen(), "reset_save: the intro counts as seen")
	_check(not FileAccess.file_exists(TEST_SAVE_PATH), "reset_save: the test save stays missing")
	reset_save(false)
	_check(not SaveManager.intro_seen(), "reset_save(false): not seen")
	SaveManager.set_intro_seen()
	_check(SaveManager.intro_seen(), "seen once noted")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_check(data is Dictionary and data.get("intro_seen") == true, "file has intro_seen true")
	SaveManager.reload()
	_check(SaveManager.intro_seen(), "seen after reload")
	SaveManager.record("face", 900, 1)
	SaveManager.set_tutorial_seen()
	SaveManager.reload()
	_check(SaveManager.intro_seen(), "a new result and the tutorial keep it")
	for text: String in [
		'{"version": 1, "levels": {"face": {"best_score": 900, "best_stars": 1}}}',
		'{"version": 1, "levels": {}, "intro_seen": "true"}',
		'{"version": 1, "levels": {}, "intro_seen": 1}',
		'{"version": 1, "levels": {}, "intro_seen": false}',
		'{"version": 2, "levels": {}, "intro_seen": true}',
	]:
		var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SaveManager.reload()
		_check(not SaveManager.intro_seen(), "%s: intro not seen" % text)
	var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	file.store_string('{"version": 1, "levels": {}, "intro_seen": true}')
	file.close()
	SaveManager.reload()
	_check(SaveManager.intro_seen(), "intro_seen true: seen")
	reset_save()


func _test_unlocking() -> void:
	reset_save()
	var unlocked := func() -> Array[bool]:
		var result: Array[bool] = []
		for i in GameState.levels.size():
			result.append(GameState.is_unlocked(i))
		return result
	_check_eq(unlocked.call(), [true, false, false], "fresh: only Gesicht open")
	SaveManager.record("face", 100, 0)
	_check_eq(unlocked.call(), [true, false, false], "Gesicht without a star opens nothing")
	SaveManager.record("face", 5000, 1)
	_check_eq(unlocked.call(), [true, true, false], "Gesicht with a star opens Rücken")
	SaveManager.record("back", 5000, 1)
	_check_eq(unlocked.call(), [true, true, true], "Rücken with a star opens Brust")
	_check(not GameState.is_unlocked(GameState.levels.size()), "no level after the last")
	var before := GameState.current_index
	GameState.current_index = GameState.levels.size() - 1
	_check(not GameState.can_continue(), "no Weiter after the last level")
	GameState.current_index = 0
	_check(GameState.can_continue(), "Weiter after Gesicht once Rücken is open")
	GameState.current_index = before
	reset_save()


## A game without pimples of its own; the tests spawn them.
func _quiet_game() -> Game:
	return await _new_game(QUIET)


## One finger on a pimple presses nothing, also not through the mouse event Godot
## makes up from the touch for the buttons.
func _test_routed_one_finger() -> void:
	var game := await _quiet_game()
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	GameState.uses_mouse = true
	await _send_touch(0, true, pimple.global_position)
	_check_eq(pimple.state, Pimple.State.RIPE, "routed: one finger presses nothing")
	_check(not game.is_holding(), "routed: the emulated mouse does not hold it")
	_check(not GameState.uses_mouse, "a touch counts as touch, not as mouse")
	await _send_touch(0, false, pimple.global_position)
	_check_eq([game.aua, game.score], [0.0, 0], "routed: one finger costs nothing")
	game.free()


## Two real thumbs (two touch indices) work a squeeze pimple, calmly and evenly,
## until it pops clean.
func _test_routed_squeeze() -> void:
	var game := await _quiet_game()
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	pimple.lead = 0.0
	var pos := pimple.global_position.round()
	pimple.global_position = pos
	var left := pos - Vector2(150, 0)
	var right := pos + Vector2(150, 0)
	await _send_touch(0, true, left)
	await _send_touch(1, true, right)
	_check(game.gripped() == pimple, "routed: two thumbs grip the pimple")
	var at := [left, right]
	var events := _record(pimple)
	var time := 0.0
	while pimple.state == Pimple.State.PRESSING and time < 8.0:
		var want := _calm_aim(pimple) * pimple.full_travel()
		var next := [left + Vector2(want, 0), right - Vector2(want, 0)]
		await _send_drag(0, next[0], next[0] - at[0])
		await _send_drag(1, next[1], next[1] - at[1])
		at = next
		for i in 6:
			game.advance(FRAME)
		time += 6 * FRAME
	_check(absf(game.thumb_travel().x) < 0.01, "routed: grip over with the pop")
	_check_eq(events, ["popped clean"], "routed: squeezed to a clean pop")
	_check(time >= _balancing.give_time - 0.1, "routed: it took its time (%.1f s)" % time)
	_check_eq(game.score, 100, "routed squeeze scores 100")
	await _send_touch(1, false, at[1])
	await _send_touch(0, false, at[0])
	_check(not game.is_holding(), "routed: let go")
	game.free()


## An unevenly grown pull pimple with other touch indices, thumbs on a slight
## slant: the thin side pulls first until it is round, then both, and it pops clean.
func _test_routed_pull() -> void:
	var game := await _quiet_game()
	var pimple := game.spawn_pimple(Pimple.Kind.PULL)
	pimple.set_stage(Pimple.State.RIPE)
	pimple.lead = 0.4
	var pos := pimple.global_position.round()
	pimple.global_position = pos
	var left := pos + Vector2(-80, 20)
	var right := pos + Vector2(80, -20)
	await _send_touch(5, true, right)
	await _send_touch(3, true, left)
	_check(game.gripped() == pimple, "routed: pull pimple gripped")
	_check(pimple.lopsided, "routed: uneven, lopsided at the start")
	var out_left := pos.direction_to(left)
	var out_right := pos.direction_to(right)
	var full := pimple.full_travel()
	var at := [left, right]
	# Catch up: only the thin (right) side.
	for share: float in [0.15, 0.3, 0.4]:
		var next: Vector2 = right + out_right * share * full
		await _send_drag(5, next, next - at[1])
		at[1] = next
	_check(absf(game.thumb_travel().y - 0.4 * full) < 0.05, "routed: right pulled out")
	_check(not pimple.lopsided, "routed: round now")
	var events := _record(pimple)
	var time := 0.0
	while pimple.state == Pimple.State.PRESSING and time < 8.0:
		var want := _calm_aim(pimple)
		var next_left: Vector2 = left + out_left * maxf(want - 0.4, 0.0) * full
		var next_right: Vector2 = right + out_right * want * full
		await _send_drag(3, next_left, next_left - at[0])
		await _send_drag(5, next_right, next_right - at[1])
		at = [next_left, next_right]
		for i in 6:
			game.advance(FRAME)
		time += 6 * FRAME
	_check_eq(events, ["popped clean"], "routed: uneven pull pimple popped clean")
	_check_eq(game.score, 100, "routed pull scores 100")
	await _send_touch(3, false, at[0])
	await _send_touch(5, false, at[1])
	game.free()


## A real finger going down on a sore spot.
func _test_routed_sore_spot() -> void:
	var game := await _quiet_game()
	var spot := game.spawn_pimple()
	spot.set_stage(Pimple.State.OVERRIPE)
	spot.advance(_balancing.overripe_time + 0.1)
	game.score = 300
	await _send_touch(2, true, spot.global_position + Vector2(10, 10))
	_check_eq(game.score, 200, "routed: sore spot costs 100")
	_check(_effect_texts(game).has("AUAAA!"), "routed: AUAAA!")
	var character: Character = game.get_node("%Character")
	_check_eq(character.shown_mood(), Character.Mood.CRY, "routed: he cries")
	await _send_drag(2, spot.global_position, Vector2(-10, -10))
	await _send_touch(2, false, spot.global_position)
	_check_eq(game.score, 200, "routed: once per touch")
	game.free()


## The real mouse: a click on a pimple only says "two thumbs"; it swipes blackheads.
func _test_routed_mouse() -> void:
	var game := await _quiet_game()
	GameState.uses_mouse = false
	var pimple := game.spawn_pimple(Pimple.Kind.DEEP)
	pimple.set_stage(Pimple.State.RIPE)
	var pos := pimple.global_position
	await _send_mouse(true, pos)
	_check(GameState.uses_mouse, "a real click counts as mouse")
	_check_eq(pimple.state, Pimple.State.RIPE, "routed mouse presses nothing")
	_check(_effect_texts(game).has("Zwei Daumen am Handy!"), "routed mouse: hint")
	await _send_mouse(false, pos)
	_check_eq([game.aua, game.score], [0.0, 0], "routed mouse: no penalty")

	var blackhead := game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	pos = blackhead.global_position
	await _send_mouse(true, pos)
	for step in [30.0, 60.0, 95.0]:
		await _send_mouse_motion(pos + Vector2(step, 0), Vector2(30, 0))
	_check_eq(blackhead.state, Pimple.State.POPPED, "routed mouse swipes a blackhead")
	await _send_mouse(false, pos + Vector2(95, 0))
	GameState.uses_mouse = false
	game.free()


func _test_routed_swipe() -> void:
	var game := await _quiet_game()
	var pimple := game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	var pos := pimple.global_position
	await _send_touch(0, true, pos)
	_check_eq(pimple.state, Pimple.State.PRESSING, "routed touch holds the blackhead")
	for step in [30.0, 60.0, 95.0]:
		await _send_drag(0, pos + Vector2(step, 0), Vector2(30, 0))
	_check_eq(pimple.state, Pimple.State.POPPED, "routed drag swipes it out")
	_check_eq(game.score, _balancing.points_blackhead, "routed swipe scores 75")
	await _send_touch(0, false, pos + Vector2(95, 0))
	game.free()


## The two sound switches in the menu (music, effects) work on their own, are kept
## in the save and are applied when the menu opens. Leaves both on.
func _test_sound_switch() -> void:
	var music: IconButton = _scene_node("%SoundSwitches/Music")
	var effects: IconButton = _scene_node("%SoundSwitches/Effects")
	for button: IconButton in [music, effects]:
		var button_size := button.get_global_rect().size
		_check(minf(button_size.x, button_size.y) >= 96.0, "sound switch is big enough to tap")
	_check(not music.get_global_rect().intersects(effects.get_global_rect()), "switches apart")
	_check_eq([music.crossed, effects.crossed], [false, false], "both on at first")
	_check(SoundManager.is_music_playing(), "the music plays from the menu on")
	# Earlier tests left effects playing: switching off and on clears them.
	SoundManager.effects_on = false
	SoundManager.effects_on = true
	SoundManager.play("scream")
	_check_eq(SoundManager.active_sounds(), 1, "an effect plays")

	await _tap_button("%SoundSwitches/Music")
	_check_eq([music.crossed, effects.crossed], [true, false], "tap: music struck through")
	_check(not SoundManager.is_music_playing(), "the music is silent")
	_check_eq(SoundManager.active_sounds(), 1, "the effect goes on")
	await _tap_button("%SoundSwitches/Effects")
	_check_eq([music.crossed, effects.crossed], [true, true], "tap: effects struck through")
	_check_eq(SoundManager.active_sounds(), 0, "the effect stopped")
	SoundManager.play("pop")
	_check_eq(SoundManager.active_sounds(), 0, "no effect plays while off")

	SaveManager.reload()
	_check(not SaveManager.switch_on(SaveManager.MUSIC), "music off is kept in the save")
	_check(not SaveManager.switch_on(SaveManager.EFFECTS), "effects off is kept in the save")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_check(data is Dictionary and data.get("music") == false, "file has music false")
	_check(data is Dictionary and data.get("effects") == false, "file has effects false")
	SoundManager.music_on = true
	SoundManager.effects_on = true
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	await get_tree().process_frame
	_check(await _wait_for_scene("MainMenu"), "menu shown again")
	music = _scene_node("%SoundSwitches/Music")
	effects = _scene_node("%SoundSwitches/Effects")
	_check(not SoundManager.music_on and music.crossed, "the menu applies the saved music switch")
	_check(not SoundManager.effects_on and effects.crossed, "and the saved effects switch")

	await _tap_button("%SoundSwitches/Music")
	_check(SoundManager.is_music_playing(), "tap again: the music goes on")
	_check(not SoundManager.effects_on, "the effects stay off")
	await _tap_button("%SoundSwitches/Effects")
	SoundManager.play("pop")
	_check_eq(SoundManager.active_sounds(), 1, "tap again: effects play")
	_check(SaveManager.switch_on(SaveManager.MUSIC), "music on is saved")
	_check(SaveManager.switch_on(SaveManager.EFFECTS), "effects on is saved")


## The pause button and "back" open the pause dialog of the running round: the round
## stands still, the sound switches work, "Weiter" goes on. Ends on "Menü".
func _test_pause() -> void:
	var game := get_tree().current_scene as Game
	var menu: PauseMenu = _scene_node("%PauseMenu")
	var button: Button = _scene_node("%PauseButton")
	var button_size := button.get_global_rect().size
	_check(minf(button_size.x, button_size.y) >= 96.0, "pause button is big enough to tap")
	_check(button.get_global_rect().position.y >= Game.TOP_AREA, "pause button below the HUD")
	_check(button.visible and not menu.visible, "round runs: button shown, no dialog")
	for i in 3:
		await get_tree().process_frame
	_check(game.time_left < game.level.time_limit, "the clock runs")

	await _tap_button("%PauseButton")
	_check(menu.visible and get_tree().paused, "tap: dialog open, round paused")
	var time_left := game.time_left
	for i in 5:
		await get_tree().process_frame
	_check_eq(game.time_left, time_left, "the clock stands still")
	_check(SoundManager.quiet and not SoundManager.is_music_playing(), "paused: no music")
	SoundManager.play("pop")
	_check_eq(SoundManager.active_sounds(), 0, "paused: no effects")
	var music: IconButton = _scene_node("%PauseMenu/%SoundSwitches/Music")
	await _tap_button("%PauseMenu/%SoundSwitches/Music")
	_check(music.crossed and not SoundManager.music_on, "the dialog's music switch works")
	await _tap_button("%PauseMenu/%ResumeButton")
	_check(not SoundManager.is_music_playing(), "Weiter with the music off: still silent")
	await _tap_button("%PauseButton")
	await _tap_button("%PauseMenu/%SoundSwitches/Music")
	_check(not music.crossed and SoundManager.music_on, "and back on")
	_check(not SoundManager.is_music_playing(), "still silent while paused")
	await _tap_button("%PauseMenu/%ResumeButton")
	_check(not menu.visible and not get_tree().paused, "Weiter: dialog closed, round goes on")
	_check(SoundManager.is_music_playing(), "Weiter: the music goes on")
	for i in 3:
		await get_tree().process_frame
	_check(game.time_left < time_left, "the clock runs again")

	await _test_leave_round(game, menu)

	# What the browser's or phone's back navigation and Escape do.
	menu.requested.emit()
	_check(menu.visible and get_tree().paused, "back: the pause dialog instead of leaving")
	menu.requested.emit()
	_check(menu.visible and get_tree().paused, "back again: still the dialog")
	_check_eq(get_tree().current_scene, game, "still in the round")
	await _tap_button("%PauseMenu/%MenuButton")
	_check(not SoundManager.quiet and SoundManager.is_music_playing(), "Menü: the music again")


## Leaving the page or app during a round (the entry point the browser's and the
## phone's events call): the pause dialog opens at once, the clock stands still and
## nothing is audible until the page is back; then the dialog stays open. Leaves the
## round running.
func _test_leave_round(game: Game, menu: PauseMenu) -> void:
	_check(not menu.visible and not get_tree().paused, "before leaving: the round runs")
	var left := [0]
	var count_left := func() -> void: left[0] += 1
	SoundManager.left.connect(count_left)
	SoundManager.set_away(true)
	_check(menu.visible and get_tree().paused, "page left: dialog open, round paused")
	_check(not SoundManager.is_music_playing() and AudioServer.is_bus_mute(0), "page left: silent")
	var time_left := game.time_left
	for i in 5:
		await get_tree().process_frame
	_check_eq(game.time_left, time_left, "page left: the clock stands still")
	SoundManager.set_away(true)
	_check_eq(left[0], 1, "left twice: one pause")
	SoundManager.set_away(false)
	_check(menu.visible and get_tree().paused, "back on the page: the dialog is still open")
	_check(not AudioServer.is_bus_mute(0), "back: no longer muted")
	_check(not SoundManager.is_music_playing(), "back: the dialog keeps the music paused")
	SoundManager.set_away(true)
	_check(menu.visible and get_tree().paused, "left while the dialog is open: still open")
	SoundManager.set_away(false)
	_check_eq(left[0], 2, "and that was a second leave")
	SoundManager.left.disconnect(count_left)
	await _tap_button("%PauseMenu/%ResumeButton")
	_check(not menu.visible and not get_tree().paused, "Weiter after leaving: the round goes on")

	# The phone's own events: the app in the background, a window without focus.
	SoundManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(SoundManager.away and menu.visible, "app paused: away, dialog open")
	SoundManager.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(not SoundManager.away and menu.visible, "app resumed: back, dialog still open")
	await _tap_button("%PauseMenu/%ResumeButton")
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(menu.visible and get_tree().paused, "focus lost (not in a browser): paused")
	_check(not SoundManager.away, "focus lost: the sound stays")
	await _tap_button("%PauseMenu/%ResumeButton")
	_check(not menu.visible and not get_tree().paused, "the round runs again")


## Leaving the page outside a round only silences it: the scene stays as it is.
func _test_leave_outside_round(scene_name: String) -> void:
	var scene := get_tree().current_scene
	SoundManager.set_away(true)
	_check(not get_tree().paused, "%s left: nothing pauses" % scene_name)
	_check(AudioServer.is_bus_mute(0), "%s left: silent" % scene_name)
	if SoundManager.has_sound("music"):
		_check(not SoundManager.is_music_playing(), "%s left: no music" % scene_name)
	SoundManager.set_away(true)
	for i in 3:
		await get_tree().process_frame
	SoundManager.set_away(false)
	_check_eq(get_tree().current_scene, scene, "%s left and back: same scene" % scene_name)
	_check(
		not get_tree().paused and not AudioServer.is_bus_mute(0), "%s back: audible" % scene_name
	)
	if SoundManager.has_sound("music"):
		_check(SoundManager.is_music_playing(), "%s back: the music again" % scene_name)


## Menu, level select and result buttons are pressed with real touch events, some
## with real mouse clicks (both have to work).
func _test_flow() -> void:
	reset_save()
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	_check(await _wait_for_scene("MainMenu"), "menu shown")
	await _test_sound_switch()
	await _test_leave_outside_round("menu")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("Tutorial"), "first Spielen opens the tutorial")
	await _tap_button("%HomeButton")
	_check(await _wait_for_scene("MainMenu"), "the house in the tutorial opens the menu")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("LevelSelect"), "Spielen then opens the level select")
	await _test_leave_outside_round("level select")
	_check(SaveManager.tutorial_seen(), "skipped: seen")
	var back_button: LevelButton = _scene_node("%LevelButtons/Level_back")
	_check(back_button.disabled and back_button.locked, "Rücken locked at the start")
	var names: Array[String] = []
	for id: String in ["face", "back", "chest"]:
		names.append((_scene_node("%LevelButtons/Level_" + id + "/%NameLabel") as Label).text)
	_check_eq(names, ["Gesicht", "???", "???"], "locked levels keep their names secret")
	await _tap_button("%LevelButtons/Level_back")
	for i in 5:
		await get_tree().process_frame
	_check_eq(get_tree().current_scene.name, "LevelSelect", "a locked level does not start")
	await _tap_button("%LevelButtons/Level_face")
	_check(await _wait_for_scene("Game"), "Gesicht starts the game")
	_check_eq(GameState.current_level.id, "face", "current level is Gesicht")
	await _test_pause()
	_check(await _wait_for_scene("MainMenu"), "Menü in the pause dialog leaves the round")
	_check(not get_tree().paused, "nothing is paused in the menu")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("LevelSelect"), "Spielen opens the level select now")
	await _tap_button("%LevelButtons/Level_face")
	_check(await _wait_for_scene("Game"), "Gesicht starts a new game")
	await _end_current_game(Game.EndReason.DONE, 0)
	var ended_menu: PauseMenu = _scene_node("%PauseMenu")
	SoundManager.set_away(true)
	_check(not ended_menu.visible and not get_tree().paused, "left after the end: no pause")
	SoundManager.set_away(false)
	_check(await _wait_for_scene("Result"), "game ends on the result screen")
	await _test_leave_outside_round("result")
	_check_eq(_scene_node("%Title").text, "Das war nix!", "result title with 0 stars")
	_check(not _scene_node("%NextButton").visible, "no Weiter while Rücken is locked")

	await _click_button("%AgainButton")
	_check(await _wait_for_scene("Game"), "Nochmal opens a new game")
	var game := get_tree().current_scene as Game
	_check_eq(game.score, 0, "new game starts at 0 points")
	_check(not game.ended, "new game is running")
	var one_star := GameState.current_level.star_thresholds[0]
	await _end_current_game(Game.EndReason.DONE, one_star)
	_check(await _wait_for_scene("Result"), "second game ends on the result screen")
	_check_eq(_scene_node("%Title").text, "Geschafft!", "result title with a star")
	_check_eq(SaveManager.best_stars("face"), 1, "star saved")
	_check(_scene_node("%NextButton").visible, "Weiter once Rücken is open")

	await _tap_button("%NextButton")
	_check(await _wait_for_scene("Game"), "Weiter opens the next level")
	_check_eq(GameState.current_level.id, "back", "next level is Rücken")
	await _end_current_game(Game.EndReason.FLED, 0)
	_check(await _wait_for_scene("Result"), "third game ends on the result screen")
	_check_eq(_scene_node("%Title").text, "Er ist geflüchtet!", "fled title")
	_check(not _scene_node("%NextButton").visible, "no Weiter while Brust is locked")

	await _click_button("%MenuButton")
	_check(await _wait_for_scene("LevelSelect"), "Menü returns to the level select")
	var face_button: LevelButton = _scene_node("%LevelButtons/Level_face")
	_check_eq(face_button.get_node("%Stars").filled, 1, "level select shows the best stars")
	_check_eq(face_button.get_node("%BestLabel").text, "Bestwert %d" % one_star, "best score shown")
	_check(not _scene_node("%LevelButtons/Level_back").disabled, "Rücken open now")
	_check(_scene_node("%LevelButtons/Level_chest").disabled, "Brust still locked")
	_check_eq(
		(_scene_node("%LevelButtons/Level_back/%NameLabel") as Label).text,
		"Rücken",
		"an opened level shows its name"
	)
	_check_eq(
		(_scene_node("%LevelButtons/Level_chest/%NameLabel") as Label).text,
		"???",
		"the next one stays a secret"
	)
	await _click_button("%BackButton")
	_check(await _wait_for_scene("MainMenu"), "Zurück returns to the menu")
	reset_save()


## True while the piece `piece` is the music and audible.
func _music_is(piece: String) -> bool:
	return SoundManager.music_name == piece and SoundManager.is_music_playing()


## The intro's music plays if it is switched on in the code (Intro.MUSIC_ON); if not,
## no music is started at all.
func _intro_music_right() -> bool:
	return _music_is(Intro.MUSIC) if Intro.MUSIC_ON else not _music_started()


## True while the music player plays at all (also paused): the music must not be
## started under the splash, not merely paused.
func _music_started() -> bool:
	return (SoundManager.get_node("Music") as AudioStreamPlayer).playing


## A new start of the app: nothing plays, the main scene (the splash) opens.
func _new_start() -> bool:
	SoundManager.music_on = true
	SoundManager.effects_on = true
	SoundManager.stop_all()
	get_tree().change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	return await _wait_for_scene("Splash")


## Taps the splash's pimple with a real touch.
func _tap_splash() -> void:
	var center := (get_tree().current_scene as Splash).pimple_center()
	await _send_touch(0, true, center)
	await _send_touch(0, false, center)


## The very first start: the splash waits for a tap, then the intro, after its last
## card the menu with the game's music. The intro is remembered in the save.
func _test_first_start() -> void:
	reset_save(false)
	_check(SoundManager.has_sound("music"), "first start: there is music")
	_check(await _new_start(), "first start: the splash opens")
	var splash := get_tree().current_scene as Splash
	var rect := Rect2(Vector2.ZERO, splash.size)
	_check(rect.has_point(splash.pimple_center()), "first start: the pimple is on the screen")
	await get_tree().create_timer(Splash.POP_TIME + 0.3).timeout
	_check_eq(get_tree().current_scene.name, "Splash", "first start: the splash waits for a tap")
	_check(not splash.popped, "first start: nothing pops by itself")
	_check(not _music_started(), "first start: no music on the splash")
	_check(splash.gift, "first start: the Christmas card, not the title")
	_check(not splash.revealed, "first start: the card's words come slowly")
	await _tap_splash()
	_check(splash.revealed, "first start: a tap brings the whole card up")
	_check(not splash.popped, "first start: that tap does not open the present yet")
	await _tap_splash()
	_check(splash.popped, "first start: the next tap opens the present")
	_check_eq(get_tree().current_scene.name, "Splash", "first start: the pop shows first")
	_check(await _wait_for_scene("Intro"), "first start: after the pop the intro")
	var intro := get_tree().current_scene as Intro
	intro.set_process(false)
	_check(intro.memo_playing, "first start: card 1 speaks by itself")
	for number in range(1, Intro.CARDS.size() + 1):
		var what := "first start, card %d: " % number
		_check_eq(intro.card_number, number, what + "in order")
		_check(_intro_music_right(), what + "the intro's music (if on) while the memo plays")
		intro.advance(intro.memo_stream.get_length() + Intro.MEMO_TAIL + Intro.POP_TIME + 0.05)
		await get_tree().process_frame
		_check(intro.buttons_shown, what + "the buttons after the memo")
		_check(_intro_music_right(), what + "the intro's music (if on) after the memo")
		if number < Intro.CARDS.size():
			await _tap_button("%NextButton")
	_check(not SaveManager.intro_seen(), "first start: not seen before the last next")
	await _tap_button("%NextButton")
	_check(intro.is_leaving(), "first start: the last next starts the way out")
	_check_eq(get_tree().current_scene.name, "Intro", "first start: the intro fades out first")
	_check(not SaveManager.intro_seen(), "first start: not seen before the way out is over")
	intro.advance(Intro.LEAVE_FADE)
	if Intro.MUSIC_ON:
		_check_eq(SoundManager.music_level, 0.0, "first start: the intro's music is turned down")
	intro.advance(Intro.LEAVE_BURST + 0.01)
	_check(await _wait_for_scene("MainMenu"), "first start: after the burst the menu")
	_check(SaveManager.intro_seen(), "first start: the intro is noted as seen")
	_check(_music_is("music"), "first start: the game's music starts in the menu")
	_check_eq(SoundManager.music_level, 1.0, "first start: the game's music is not turned down")
	var music_player := SoundManager.get_node("Music") as AudioStreamPlayer
	_check_eq(music_player.volume_db, SoundManager.MUSIC_VOLUME_DB, "first start: at its volume")
	for i in 10:
		await get_tree().process_frame
	_check_eq(get_tree().current_scene.name, "MainMenu", "first start: the menu stays")
	SaveManager.reload()
	_check(SaveManager.intro_seen(), "first start: seen in the file")


## Every later start (the save of the first one): straight to the menu, with music.
func _test_second_start() -> void:
	SaveManager.reload()
	_check(SaveManager.intro_seen(), "second start: the save knows the intro")
	_check(await _new_start(), "second start: the splash opens")
	_check(not (get_tree().current_scene as Splash).gift, "second start: the title, no card")
	_check(
		(get_tree().current_scene as Splash).revealed, "second start: the title is there at once"
	)
	_check(not _music_started(), "second start: no music on the splash")
	await _tap_splash()
	_check(await _wait_for_scene("MainMenu"), "second start: the tap leads to the menu")
	_check(_music_is("music"), "second start: the game's music plays in the menu")
	var title: PloppTitle = _scene_node("%Title")
	var layout := PloppTitle.layout_for(title.size.x, title.size.y / 2.0, title.font_size, 1.0)
	var first: Vector2 = layout.centers[0]
	var last: Vector2 = layout.centers[PloppTitle.TITLE.length() - 1]
	_check(first.x > 0.0 and last.x < title.size.x, "menu: the title with the pimple fits")
	_check(layout.radius > 30.0, "menu: its pimple is a big one")
	_check_eq(title.mouse_filter, Control.MOUSE_FILTER_IGNORE, "menu: taps go through the title")
	GameState.go_to_level_select()
	_check(await _wait_for_scene("LevelSelect"), "level select: opens")
	var sky: MenuBackground = _scene_node("%Background")
	for i in 30:
		await get_tree().process_frame
	_check_eq(sky.pimple_count(), 0, "level select: the menu's sky without pimples")
	_check_eq(sky.mouse_filter, Control.MOUSE_FILTER_IGNORE, "level select: taps go through it")
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "level select: back to the menu")
	for i in 10:
		await get_tree().process_frame
	_check_eq(get_tree().current_scene.name, "MainMenu", "second start: no intro")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("Tutorial"), "second start: Spielen works")
	reset_save()


## What counts as a tap on the splash: a touch or click that began on it, or the
## accept key; only once.
func _test_splash_taps() -> void:
	reset_save()
	_check(await _new_start(), "splash: opens")
	var splash := get_tree().current_scene as Splash
	await _send_touch(0, false, splash.pimple_center())
	_check(not splash.popped, "splash: a finger lifting that never landed is no tap")
	await _send_touch(0, true, Vector2(40.0, 40.0))
	_check(not splash.popped, "splash: nothing while the finger is down")
	var finishes: Array[int] = [0]
	splash.finished.connect(func() -> void: finishes[0] += 1)
	await _send_touch(0, false, Vector2(40.0, 40.0))
	_check(splash.popped, "splash: a tap anywhere pops it")
	splash.pop()
	_check(await _wait_for_scene("MainMenu"), "splash: on to the menu")
	_check_eq(finishes[0], 1, "splash: it finishes once")
	_check(await _new_start(), "splash: opens again")
	splash = get_tree().current_scene as Splash
	await _send_mouse(true, splash.pimple_center())
	await _send_mouse(false, splash.pimple_center())
	_check(splash.popped, "splash: a mouse click pops it")
	_check(await _wait_for_scene("MainMenu"), "splash: the click leads to the menu")
	_check(await _new_start(), "splash: opens a third time")
	splash = get_tree().current_scene as Splash
	splash.set_process(false)
	splash.advance(10.0)
	_check_eq(get_tree().current_scene.name, "Splash", "splash: time alone does not leave it")
	splash.pop()
	splash.advance(Splash.POP_TIME - 0.01)
	await get_tree().process_frame
	_check_eq(get_tree().current_scene.name, "Splash", "splash: the pop takes its time")
	splash.advance(0.02)
	_check(await _wait_for_scene("MainMenu"), "splash: then the menu")
	reset_save(false)
	_check(await _new_start(), "card: opens")
	splash = get_tree().current_scene as Splash
	splash.set_process(false)
	_check(_rect_of(splash).has_point(splash.pimple_center()), "card: the present is on the screen")
	splash.advance(GiftCard.text_time() - 0.01)
	_check(not splash.revealed, "card: not all there while the last letter fades in")
	splash.advance(GiftCard.PRESENT_TIME + 0.02)
	_check(splash.revealed, "card: all there once the present has popped in")
	_check(GiftCard.text_time() > 3.0, "card: the words take their time")
	splash.pop()
	_check(splash.popped, "card: then one tap opens the present")
	splash.advance(Splash.POP_TIME + 0.01)
	_check(await _wait_for_scene("Intro"), "card: on to the intro")
	reset_save()
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "card: back to the menu")


func _rect_of(control: Control) -> Rect2:
	return Rect2(Vector2.ZERO, control.size)
