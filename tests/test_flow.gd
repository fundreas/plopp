extends "res://tests/test_base.gd"
## Saving, unlocking, routed input and the scene flow with real touch events.


func run_tests() -> void:
	_test_save_round_trip()
	_test_save_broken_files()
	_test_unlocking()
	await _test_routed_press()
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


func _test_routed_press() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	var pos := pimple.global_position
	await _send_touch(0, true, pos)
	_check_eq(pimple.state, Pimple.State.PRESSING, "routed touch presses the pimple")
	pimple.pressure = 0.7
	await _send_touch(0, false, pos)
	_check_eq(pimple.state, Pimple.State.POPPED, "routed release pops it")
	_check_eq(game.score, 100, "routed press scores")
	game.free()


func _test_routed_swipe() -> void:
	var game := await _new_game(ONLY_NORMAL)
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


## Menu, level select and result buttons are pressed with real touch events.
func _test_flow() -> void:
	reset_save()
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	_check(await _wait_for_scene("MainMenu"), "menu shown")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("LevelSelect"), "Spielen opens the level select")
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

	await _tap_button("%AgainButton")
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

	await _tap_button("%MenuButton")
	_check(await _wait_for_scene("LevelSelect"), "Menü returns to the level select")
	var face_button: LevelButton = _scene_node("%LevelButtons/Level_face")
	_check_eq(face_button.get_node("%Stars").filled, 1, "level select shows the best stars")
	_check_eq(face_button.get_node("%BestLabel").text, "Bestwert %d" % one_star, "best score shown")
	_check(not _scene_node("%LevelButtons/Level_back").disabled, "Rücken open now")
	_check(_scene_node("%LevelButtons/Level_chest").disabled, "Brust still locked")
	await _tap_button("%BackButton")
	_check(await _wait_for_scene("MainMenu"), "Zurück returns to the menu")
	reset_save()
