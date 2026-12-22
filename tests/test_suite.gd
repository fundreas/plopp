extends Node
## Headless logic and flow checks without a test framework, started by
## tests/run_tests.gd. Game and pimples are driven through their public methods
## (advance, handle_touch, begin_press/release), not the real clock.

const GAME_SCENE := "res://scenes/game.tscn"
const PIMPLE_SCENE := "res://scenes/pimple.tscn"
const FRAME := 1.0 / 60.0

var _checks: int = 0
var _failures: Array[String] = []
var _balancing: Balancing
var _rng := RandomNumberGenerator.new()


## Runs all checks and returns the number of failed ones.
func run() -> int:
	await get_tree().process_frame
	_balancing = GameState.balancing
	_rng.seed = 7

	_test_judge_edges()
	_test_release_edges()
	_test_auto_trigger()
	_test_unripe_never_pops()
	_test_ripening_pauses_while_pressing()
	_test_combo_multiplier()
	await _test_combo_in_game()
	await _test_aua_values_and_moods()
	await _test_first_touch_wins()
	await _test_spawning()
	await _test_end_all_resolved()
	await _test_end_time_up()
	await _test_end_fled()
	_test_stars()
	_test_sound_manager_silent()
	await _test_flow()

	print("%d checks, %d failed" % [_checks, _failures.size()])
	return _failures.size()


# --- Pimple ---------------------------------------------------------------


func _test_judge_edges() -> void:
	var outcome := Balancing.Outcome
	_check_eq(_balancing.judge(0.59), outcome.TOO_WEAK, "judge 0.59")
	_check_eq(_balancing.judge(0.60), outcome.PERFECT, "judge 0.60")
	_check_eq(_balancing.judge(0.85), outcome.PERFECT, "judge 0.85")
	_check_eq(_balancing.judge(0.86), outcome.TOO_HARD, "judge 0.86")
	_check_eq(_balancing.judge(1.0), outcome.TOO_HARD, "judge 1.0")


func _test_release_edges() -> void:
	var ripe := Pimple.State.RIPE
	_check_eq(_release(ripe, 0.59), "failed TOO_WEAK", "ripe released at 0.59")
	_check_eq(_release(ripe, 0.60), "popped PERFECT", "ripe released at 0.60")
	_check_eq(_release(ripe, 0.85), "popped PERFECT", "ripe released at 0.85")
	_check_eq(_release(ripe, 0.86), "popped TOO_HARD", "ripe released at 0.86")
	var overripe := Pimple.State.OVERRIPE
	_check_eq(_release(overripe, 0.59), "failed TOO_WEAK", "overripe released at 0.59")
	_check_eq(_release(overripe, 0.70), "popped PERFECT", "overripe released at 0.70")
	_check_eq(_release(overripe, 0.86), "popped TOO_HARD", "overripe released at 0.86")

	var pimple := _new_pimple(ripe)
	pimple.begin_press()
	pimple.pressure = 0.3
	pimple.release()
	_check_eq(pimple.state, ripe, "too weak: pimple stays ripe")
	pimple.free()


func _test_auto_trigger() -> void:
	for stage: Pimple.State in [Pimple.State.RIPE, Pimple.State.OVERRIPE]:
		var pimple := _new_pimple(stage)
		var events := _record(pimple)
		pimple.begin_press()
		var held := 0.0
		var triggered_at := -1.0
		while held < 3.0 and triggered_at < 0.0:
			pimple.advance(FRAME)
			held += FRAME
			if not events.is_empty():
				triggered_at = held
		var name: String = Pimple.State.keys()[stage]
		_check_eq(events, ["popped TOO_HARD"], "%s auto-trigger result" % name)
		_check(
			absf(triggered_at - _balancing.pressure_fill_time) <= FRAME * 1.5,
			"%s auto-trigger at pressure 1.0 (after %.3f s)" % [name, triggered_at]
		)
		pimple.free()


func _test_unripe_never_pops() -> void:
	var unripe := Pimple.State.UNRIPE
	for pressure in [0.0, 0.3, 0.59, 0.60, 0.7, 0.85, 0.86, 0.99]:
		_check_eq(_release(unripe, pressure), "failed UNRIPE", "unripe released at %s" % pressure)
	var pimple := _new_pimple(unripe)
	var events := _record(pimple)
	pimple.begin_press()
	for i in 200:
		pimple.advance(FRAME)
	_check_eq(events, ["failed UNRIPE"], "unripe auto-trigger at 1.0 does not pop")
	_check_eq(pimple.state, unripe, "unripe pimple stays unripe after release")
	pimple.free()


func _test_ripening_pauses_while_pressing() -> void:
	var pimple := _new_pimple(Pimple.State.OVERRIPE)
	var events := _record(pimple)
	pimple.begin_press()
	pimple.advance(1.4)
	pimple.pressure = 0.3
	pimple.release()
	pimple.advance(_balancing.overripe_time - 0.1)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "overripe timer paused while pressing")
	pimple.advance(0.2)
	_check_eq(pimple.state, Pimple.State.BURST, "overripe bursts after its time")
	_check_eq(events, ["failed TOO_WEAK", "burst"], "overripe signals")
	pimple.free()

	pimple = _new_pimple(Pimple.State.UNRIPE)
	var stages: Array[Pimple.State] = [pimple.state]
	for i in int(30.0 / FRAME):
		pimple.advance(FRAME)
		if pimple.state != stages.back():
			stages.append(pimple.state)
	var expected: Array[Pimple.State] = [
		Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE, Pimple.State.BURST
	]
	_check_eq(stages, expected, "pimple ripens through all stages by itself")
	pimple.free()


func _test_combo_multiplier() -> void:
	var expected := [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.0, 4.0]
	for streak in expected.size():
		var got := _balancing.combo_multiplier(streak)
		_check(
			is_equal_approx(got, expected[streak]), "multiplier for streak %d: %s" % [streak, got]
		)


# --- Game -----------------------------------------------------------------


func _test_combo_in_game() -> void:
	var game := await _new_game({"pimple_total": 100, "time_limit": 1000.0})
	var gains: Array[int] = []
	for i in 9:
		gains.append(_score_gain(game, Pimple.State.RIPE, 0.7))
	_check_eq(gains, [100, 150, 200, 250, 300, 350, 400, 400, 400], "perfect pops, capped at x4")
	_check_eq(game.streak, 9, "streak after 9 perfect pops")

	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.3), 0, "too weak scores nothing")
	_check_eq(game.streak, 0, "too weak resets the combo")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 100, "first perfect after too weak")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 150, "second perfect after too weak")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.9), 50, "too hard scores 50 flat")
	_check_eq(game.streak, 0, "too hard resets the combo")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 100, "first perfect after too hard")
	_check_eq(_score_gain(game, Pimple.State.UNRIPE, 0.7), 0, "unripe scores nothing")
	_check_eq(game.streak, 0, "unripe resets the combo")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 100, "first perfect after unripe")

	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	var before := game.score
	pimple.advance(_balancing.overripe_time + 0.1)
	_check_eq(game.score - before, _balancing.points_burst, "burst costs 50 points")
	_check_eq(game.streak, 0, "burst resets the combo")
	game.free()


func _test_aua_values_and_moods() -> void:
	var game := await _new_game({"pimple_total": 100, "time_limit": 1000.0})
	var cases := [
		[Pimple.State.RIPE, 0.3, _balancing.aua_too_weak, "too weak"],
		[Pimple.State.RIPE, 0.9, _balancing.aua_too_hard, "too hard"],
		[Pimple.State.UNRIPE, 0.7, _balancing.aua_unripe, "unripe"],
		[Pimple.State.RIPE, 0.7, 0.0, "perfect"],
	]
	for case in cases:
		var before := game.aua
		_score_gain(game, case[0], case[1])
		_check(is_equal_approx(game.aua - before, case[2]), "Aua for %s: %s" % [case[3], case[2]])
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	var aua_before := game.aua
	pimple.advance(_balancing.overripe_time + 0.1)
	_check(is_equal_approx(game.aua - aua_before, _balancing.aua_burst), "Aua for burst")

	game.aua = 10.0
	game.advance(2.0)
	_check(is_equal_approx(game.aua, 6.0), "Aua decays 2 per second (%s)" % game.aua)

	var character: Character = game.get_node("%Character")
	var moods := {
		0.0: Character.Mood.NEUTRAL,
		34.9: Character.Mood.NEUTRAL,
		35.0: Character.Mood.TWITCH,
		69.9: Character.Mood.TWITCH,
		70.0: Character.Mood.CRY,
		100.0: Character.Mood.CRY,
		20.0: Character.Mood.NEUTRAL,
	}
	for value: float in moods:
		character.set_aua(value)
		_check_eq(character.mood, moods[value], "mood at Aua %s" % value)
	game.free()


func _test_first_touch_wins() -> void:
	var game := await _new_game({"pimple_total": 100, "time_limit": 1000.0})
	var first := game.spawn_pimple()
	var second := game.spawn_pimple()
	first.set_stage(Pimple.State.RIPE)
	second.set_stage(Pimple.State.RIPE)
	game.handle_touch(0, true, first.global_position)
	game.handle_touch(1, true, second.global_position)
	_check_eq(first.state, Pimple.State.PRESSING, "first touch presses")
	_check_eq(second.state, Pimple.State.RIPE, "second touch is ignored")
	game.handle_touch(1, false, second.global_position)
	_check_eq(first.state, Pimple.State.PRESSING, "releasing the other finger changes nothing")
	game.handle_touch(0, false, first.global_position)
	_check_eq(first.state, Pimple.State.RIPE, "release of the first finger judges")
	var far := first.global_position + Vector2(Pimple.TOUCH_RADIUS + 40.0, 0)
	_check(game.pimple_at(far) == null or game.pimple_at(far) == second, "no hit far away")
	game.free()


func _test_spawning() -> void:
	var game := await _new_game({})
	var level := game.level
	game.advance(FRAME)
	_check_eq(game.spawned, level.pimples_at_start, "pimples at start")
	var time := FRAME
	var max_active := 0
	var spawned_after_first_interval := -1
	while not game.ended and time < level.time_limit + 5.0:
		game.advance(FRAME)
		time += FRAME
		max_active = maxi(max_active, game.active_pimples().size())
		if spawned_after_first_interval < 0 and time >= level.spawn_interval + 0.05:
			spawned_after_first_interval = game.spawned
	_check_eq(spawned_after_first_interval, level.pimples_at_start + 1, "one more after interval")
	_check(
		max_active <= level.max_pimples_on_screen, "never more than 4 on screen (%d)" % max_active
	)
	_check_eq(game.spawned, level.pimple_total, "all pimples spawned")
	_check(game.ended, "untouched level ends")
	game.free()


func _test_end_all_resolved() -> void:
	var game := await _new_game({"pimple_total": 3, "pimples_at_start": 3})
	game.advance(FRAME)
	var pimples := game.active_pimples()
	_check_eq(pimples.size(), 3, "three pimples at start")
	for pimple in pimples:
		_check(not game.ended, "not ended before all are resolved")
		pimple.set_stage(Pimple.State.RIPE)
		_pop_with_touch(game, pimple, 0.7)
	_check(game.ended, "level ends when all are resolved")
	_check_eq(game.end_reason, Game.EndReason.DONE, "end reason DONE")
	_check_eq(GameState.last_score, 450, "result score handed to GameState")
	game.free()


func _test_end_time_up() -> void:
	var game := await _new_game({"time_limit": 2.0})
	for i in 19:
		game.advance(0.1)
	_check(not game.ended, "not ended before the time limit")
	for i in 3:
		game.advance(0.1)
	_check(game.ended, "level ends when time runs out")
	_check_eq(game.end_reason, Game.EndReason.TIME_UP, "end reason TIME_UP")
	game.free()


func _test_end_fled() -> void:
	var game := await _new_game({})
	game.advance(FRAME)
	var pimple: Pimple = game.active_pimples()[0]
	pimple.set_stage(Pimple.State.UNRIPE)
	var presses_needed := ceili(_balancing.aua_max / _balancing.aua_unripe)
	for i in presses_needed:
		_check(not game.ended, "not fled after %d unripe presses" % i)
		_pop_with_touch(game, pimple, 0.5)
	_check(game.ended, "level ends when Aua reaches 100")
	_check_eq(game.end_reason, Game.EndReason.FLED, "end reason FLED")
	game.free()


func _test_stars() -> void:
	var level: LevelData = GameState.current_level
	var cases := {0: 0, 799: 0, 800: 1, 1499: 1, 1500: 2, 2199: 2, 2200: 3, 2950: 3}
	for score: int in cases:
		_check_eq(level.stars_for(score), cases[score], "stars for %d" % score)


func _test_sound_manager_silent() -> void:
	for sound_name in ["pop", "ouch_small", "ouch_big", "fail", "win", "unknown"]:
		_check(not SoundManager.has_sound(sound_name), "no file for %s" % sound_name)
		SoundManager.play(sound_name)


# --- Scene flow -----------------------------------------------------------


func _test_flow() -> void:
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	_check(await _wait_for_scene("MainMenu"), "menu shown")
	_press(get_tree().current_scene.get_node("%PlayButton"))
	_check(await _wait_for_scene("Game"), "Spielen opens the game")
	await _end_current_game(Game.EndReason.DONE)
	_check(await _wait_for_scene("Result"), "game ends on the result screen")
	_check_eq(get_tree().current_scene.get_node("%Title").text, "Geschafft!", "result title")

	_press(get_tree().current_scene.get_node("%AgainButton"))
	_check(await _wait_for_scene("Game"), "Nochmal opens a new game")
	var game := get_tree().current_scene as Game
	_check_eq(game.score, 0, "new game starts at 0 points")
	_check(not game.ended, "new game is running")
	await _end_current_game(Game.EndReason.FLED)
	_check(await _wait_for_scene("Result"), "second game ends on the result screen")
	_check_eq(get_tree().current_scene.get_node("%Title").text, "Er ist geflüchtet!", "fled title")

	_press(get_tree().current_scene.get_node("%MenuButton"))
	_check(await _wait_for_scene("MainMenu"), "Menü returns to the menu")


func _end_current_game(reason: Game.EndReason) -> void:
	for i in 10:
		await get_tree().process_frame
	var game := get_tree().current_scene as Game
	_check(game.active_pimples().size() > 0, "game spawned pimples")
	game.end_level(reason)


func _press(button: Button) -> void:
	button.pressed.emit()


func _wait_for_scene(scene_name: String) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.name == scene_name:
			return true
	return false


# --- Helpers --------------------------------------------------------------


func _new_pimple(stage: Pimple.State) -> Pimple:
	var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(_balancing, _rng)
	get_tree().root.add_child(pimple)
	pimple.set_stage(stage)
	return pimple


## Records the pimple's signals as "popped PERFECT", "failed UNRIPE", "burst", ...
func _record(pimple: Pimple) -> Array[String]:
	var events: Array[String] = []
	pimple.popped.connect(func(q: int) -> void: events.append("popped " + _outcome_name(q)))
	pimple.failed.connect(
		func(r: int) -> void: events.append("failed " + Pimple.FailReason.keys()[r])
	)
	pimple.burst.connect(func() -> void: events.append("burst"))
	return events


func _outcome_name(outcome: int) -> String:
	return Balancing.Outcome.keys()[outcome]


## Releases a pimple in `stage` at `pressure` and returns the signal it sent.
func _release(stage: Pimple.State, pressure: float) -> String:
	var pimple := _new_pimple(stage)
	var events := _record(pimple)
	pimple.begin_press()
	pimple.pressure = pressure
	pimple.release()
	pimple.free()
	return ", ".join(events)


func _new_game(level_overrides: Dictionary) -> Game:
	var level: LevelData = GameState.current_level.duplicate()
	for key: String in level_overrides:
		level.set(key, level_overrides[key])
	var game: Game = load(GAME_SCENE).instantiate()
	game.level = level
	game.show_result_on_end = false
	get_tree().root.add_child(game)
	game.set_process(false)
	game.set_seed(42)
	await get_tree().process_frame
	return game


## Presses and releases `pimple` through the game's touch handling at `pressure`.
func _pop_with_touch(game: Game, pimple: Pimple, pressure: float) -> void:
	game.handle_touch(0, true, pimple.global_position)
	pimple.pressure = pressure
	game.handle_touch(0, false, pimple.global_position)


## Spawns a pimple in `stage`, releases it at `pressure` and returns the score gain.
func _score_gain(game: Game, stage: Pimple.State, pressure: float) -> int:
	var pimple := game.spawn_pimple()
	pimple.set_stage(stage)
	var before := game.score
	_pop_with_touch(game, pimple, pressure)
	return game.score - before


func _check(condition: bool, what: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(what)
		printerr("FAIL: ", what)


func _check_eq(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s (expected %s, got %s)" % [what, expected, actual])
