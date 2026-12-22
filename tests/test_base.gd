extends Node
## Shared state and helpers of the test suites (tests/test_*.gd). Game and pimples
## are driven through their public methods (advance, handle_touch, handle_drag,
## begin_press/release), not the real clock; routed-input tests send real events.

const GAME_SCENE := "res://scenes/game.tscn"
const PIMPLE_SCENE := "res://scenes/pimple.tscn"
const FRAME := 1.0 / 60.0
const TEST_SAVE_PATH := "user://test_save.json"
## A long level of normal pimples only, for tests that spawn pimples by hand.
const ONLY_NORMAL := {
	"normal_count": 100,
	"blackhead_count": 0,
	"deep_count": 0,
	"boss_count": 0,
	"time_limit": 1000.0,
}

var checks: int = 0
var failures: Array[String] = []
var _balancing: Balancing
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_balancing = GameState.balancing
	_rng.seed = 7


## Runs this suite's checks. Overridden by every suite.
func run_tests() -> void:
	pass


func _end_current_game(reason: Game.EndReason, score: int) -> void:
	for i in 10:
		await get_tree().process_frame
	var game := get_tree().current_scene as Game
	_check(game.active_pimples().size() > 0, "game spawned pimples")
	game.score = score
	game.end_level(reason)


func _scene_node(path: String) -> Node:
	return get_tree().current_scene.get_node(path)


## Taps the button at `path` in the current scene with a real touch.
func _tap_button(path: String) -> void:
	var button: Button = _scene_node(path)
	var center := button.get_global_rect().get_center()
	await _send_touch(0, true, center)
	await _send_touch(0, false, center)


## Sends a touch through Input, like the browser does; `pos` in canvas coordinates.
func _send_touch(index: int, pressed: bool, pos: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = get_tree().root.get_final_transform() * pos
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _send_drag(index: int, pos: Vector2, relative: Vector2) -> void:
	var to_screen := get_tree().root.get_final_transform()
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = to_screen * pos
	event.relative = to_screen.basis_xform(relative)
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _wait_for_scene(scene_name: String) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if get_tree().current_scene and get_tree().current_scene.name == scene_name:
			return true
	return false


func _new_pimple(stage: Pimple.State, kind: Pimple.Kind = Pimple.Kind.NORMAL) -> Pimple:
	var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(_balancing, _rng, kind)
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
	pimple.hit.connect(func(done: int) -> void: events.append("hit %d" % done))
	return events


## Presses and releases a new pimple once per pressure and returns its signals.
func _presses(kind: Pimple.Kind, stage: Pimple.State, pressures: Array) -> Array[String]:
	var pimple := _new_pimple(stage, kind)
	var events := _record(pimple)
	for pressure: float in pressures:
		_press_at(pimple, pressure)
	pimple.free()
	return events


func _press_at(pimple: Pimple, pressure: float) -> void:
	pimple.begin_press()
	pimple.pressure = pressure
	pimple.release()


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


## A game on a copy of `base` (default: the current level) with some values changed.
func _new_game(level_overrides: Dictionary, base: LevelData = null) -> Game:
	var level: LevelData = (base if base else GameState.current_level).duplicate()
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


## Swipes a blackhead out through the game's touch handling.
func _swipe(game: Game, pimple: Pimple) -> void:
	var pos := pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_drag(0, pos + Vector2(100, 0))
	game.handle_touch(0, false, pos + Vector2(100, 0))


## Texts of the floating labels the game shows right now.
func _effect_texts(game: Game) -> Array[String]:
	var texts: Array[String] = []
	for child in game.get_node("%Effects").get_children():
		if child is Label and not child.is_queued_for_deletion():
			texts.append(child.text)
	return texts


func reset_save() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	SaveManager.reload()


## Spawns a pimple in `stage`, releases it at `pressure` and returns the score gain.
func _score_gain(game: Game, stage: Pimple.State, pressure: float) -> int:
	var pimple := game.spawn_pimple()
	pimple.set_stage(stage)
	var before := game.score
	_pop_with_touch(game, pimple, pressure)
	return game.score - before


func _check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures.append(what)
		printerr("FAIL: ", what)


func _check_eq(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s (expected %s, got %s)" % [what, expected, actual])
