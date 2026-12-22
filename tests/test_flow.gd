extends "res://tests/test_base.gd"
## Saving, unlocking, routed input and the scene flow with real touch events.


func run_tests() -> void:
	_test_save_round_trip()
	_test_save_broken_files()
	_test_save_tutorial_seen()
	_test_unlocking()
	await _test_routed_one_finger()
	await _test_routed_squeeze()
	await _test_routed_pull()
	await _test_routed_sore_spot()
	await _test_routed_mouse()
	await _test_routed_swipe()
	await _test_flow()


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


## "tutorial_seen" in the save file (phase 5); files from before still load.
func _test_save_tutorial_seen() -> void:
	reset_save()
	_check(not SaveManager.tutorial_seen(), "fresh: tutorial not seen")
	# A save from phase 4: no "tutorial_seen".
	var old := '{"version": 1, "levels": {"face": {"best_score": 2350, "best_stars": 2}}}'
	var file := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	file.store_string(old)
	file.close()
	SaveManager.reload()
	_check_eq(SaveManager.best_score("face"), 2350, "old save: best score loads")
	_check_eq(SaveManager.best_stars("face"), 2, "old save: stars load")
	_check(GameState.is_unlocked(1), "old save: Rücken stays open")
	_check(not SaveManager.tutorial_seen(), "old save: tutorial not seen yet")
	SaveManager.set_tutorial_seen()
	SaveManager.reload()
	_check(SaveManager.tutorial_seen(), "seen after set_tutorial_seen, also after reload")
	_check_eq(SaveManager.best_score("face"), 2350, "seen: the levels are kept")
	SaveManager.record("back", 900, 1)
	SaveManager.reload()
	_check(SaveManager.tutorial_seen(), "a new result keeps seen")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE_PATH))
	_check(data is Dictionary and data.get("tutorial_seen") == true, "file has tutorial_seen")
	_check(data is Dictionary and data.get("version") == 1, "file version stays 1")
	for text: String in [
		'{"version": 1, "levels": {}, "tutorial_seen": "yes"}',
		'{"version": 1, "levels": {}, "tutorial_seen": 1}',
		'{"version": 1, "levels": {}, "tutorial_seen": false}',
		'{"version": 2, "levels": {}, "tutorial_seen": true}',
	]:
		file = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		SaveManager.reload()
		_check(not SaveManager.tutorial_seen(), "%s: not seen" % text)
	file = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	file.store_string('{"version": 1, "levels": {}, "tutorial_seen": true}')
	file.close()
	SaveManager.reload()
	_check(SaveManager.tutorial_seen(), "seen read back")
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


## Two real thumbs (two touch indices) work a squeeze pimple: left step, back, both.
func _test_routed_squeeze() -> void:
	var game := await _quiet_game()
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	pimple.set_thumbs([Pimple.Thumb.LEFT])
	var pos := pimple.global_position.round()
	pimple.global_position = pos
	var left := pos - Vector2(150, 0)
	var right := pos + Vector2(150, 0)
	await _send_touch(0, true, left)
	await _send_touch(1, true, right)
	_check(game.gripped() == pimple, "routed: two thumbs grip the pimple")
	_check(not _bar(game).is_idle(), "routed: the bar shows the step")
	for step in [20.0, 40.0, 62.0]:
		await _send_drag(0, left + Vector2(step, 0), Vector2(20, 0))
	_check(absf(game.thumb_travel().x - 62.0) < 0.01, "routed: left travel 62")
	game.advance(HOLD)
	_check_eq(pimple.steps_done, 1, "routed: left step done")
	await _send_drag(0, left, Vector2(-62, 0))
	_check_eq(pimple.phase, Pimple.Phase.STEP, "routed: back to rest")
	for step in [30.0, 62.0]:
		await _send_drag(0, left + Vector2(step, 0), Vector2(30, 0))
		await _send_drag(1, right - Vector2(step, 0), Vector2(-30, 0))
	game.advance(HOLD)
	_check_eq(pimple.state, Pimple.State.POPPED, "routed: both thumbs pop it")
	_check_eq(game.score, 100, "routed squeeze scores 100")
	await _send_touch(1, false, right)
	await _send_touch(0, false, left)
	_check(_bar(game).is_idle(), "routed: bar idle again")
	game.free()


## A pull pimple with other touch indices, thumbs on a slight slant.
func _test_routed_pull() -> void:
	var game := await _quiet_game()
	var pimple := game.spawn_pimple(Pimple.Kind.PULL)
	pimple.set_stage(Pimple.State.RIPE)
	pimple.set_thumbs([Pimple.Thumb.RIGHT])
	var pos := pimple.global_position.round()
	pimple.global_position = pos
	var left := pos + Vector2(-80, 20)
	var right := pos + Vector2(80, -20)
	await _send_touch(5, true, right)
	await _send_touch(3, true, left)
	_check(game.gripped() == pimple, "routed: pull pimple gripped")
	var out := pos.direction_to(right)
	for step in [30.0, 60.0]:
		await _send_drag(5, right + out * step, out * 30.0)
	_check(absf(game.thumb_travel().y - 60.0) < 0.01, "routed: right pulled out 60")
	game.advance(HOLD)
	_check_eq(pimple.steps_done, 1, "routed: right step done")
	await _send_drag(5, right, -out * 60.0)
	var out_left := pos.direction_to(left)
	await _send_drag(3, left + out_left * 60.0, out_left * 60.0)
	await _send_drag(5, right + out * 60.0, out * 60.0)
	game.advance(HOLD)
	_check_eq(pimple.state, Pimple.State.POPPED, "routed: pulled out")
	_check_eq(game.score, 100, "routed pull scores 100")
	await _send_touch(3, false, left)
	await _send_touch(5, false, right)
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


## Menu, level select and result buttons are pressed with real touch events, some
## with real mouse clicks (both have to work).
func _test_flow() -> void:
	reset_save()
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	_check(await _wait_for_scene("MainMenu"), "menu shown")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("Tutorial"), "first Spielen opens the tutorial")
	await _tap_button("%SkipButton")
	_check(await _wait_for_scene("LevelSelect"), "Überspringen opens the level select")
	_check(SaveManager.tutorial_seen(), "skipped: seen")
	var back_button: LevelButton = _scene_node("%LevelButtons/Level_back")
	_check(back_button.disabled and back_button.locked, "Rücken locked at the start")
	await _tap_button("%LevelButtons/Level_back")
	for i in 5:
		await get_tree().process_frame
	_check_eq(get_tree().current_scene.name, "LevelSelect", "a locked level does not start")
	await _tap_button("%LevelButtons/Level_face")
	_check(await _wait_for_scene("Game"), "Gesicht starts the game")
	_check_eq(GameState.current_level.id, "face", "current level is Gesicht")
	await _end_current_game(Game.EndReason.DONE, 0)
	_check(await _wait_for_scene("Result"), "game ends on the result screen")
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
	await _click_button("%BackButton")
	_check(await _wait_for_scene("MainMenu"), "Zurück returns to the menu")
	reset_save()
