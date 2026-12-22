extends Node
## Shared state and helpers of the test suites (tests/test_*.gd). Game and pimples
## are driven through their public methods (advance, handle_touch, handle_drag,
## begin_press/set_travel), not the real clock; routed-input tests send real events.

const GAME_SCENE := "res://scenes/game.tscn"
const PIMPLE_SCENE := "res://scenes/pimple.tscn"
const FRAME := 1.0 / 60.0
const TEST_SAVE_PATH := "user://test_save.json"
## A long level of squeeze pimples only, for tests that spawn pimples by hand.
const ONLY_SQUEEZE := {
	"squeeze_count": 100,
	"pull_count": 0,
	"blackhead_count": 0,
	"deep_count": 0,
	"boss_count": 0,
	"time_limit": 1000.0,
}
## The same without pimples spawning by themselves.
const QUIET := {
	"squeeze_count": 100,
	"pull_count": 0,
	"blackhead_count": 0,
	"deep_count": 0,
	"boss_count": 0,
	"time_limit": 1000.0,
	"pimples_at_start": 0,
	"refill_delay": 1000.0,
}
## Thumbs land this far apart (px) in the helpers: enough for a squeeze.
const SPREAD := 300.0
## Travel the helpers move a working thumb to: inside every green zone.
const GOOD_TRAVEL := 66.0
## Seconds the helpers hold a step in green: more than the dwell time.
const HOLD := 0.15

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


## Clicks the button at `path` in the current scene with the real mouse.
func _click_button(path: String) -> void:
	var button: Button = _scene_node(path)
	var center := button.get_global_rect().get_center()
	await _send_mouse(true, center)
	await _send_mouse(false, center)


## Sends a left mouse button event through Input; `pos` in canvas coordinates.
func _send_mouse(pressed: bool, pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = get_tree().root.get_final_transform() * pos
	event.global_position = event.position
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


func _send_mouse_motion(pos: Vector2, relative: Vector2) -> void:
	var to_screen := get_tree().root.get_final_transform()
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = to_screen * pos
	event.global_position = event.position
	event.relative = to_screen.basis_xform(relative)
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
	var current := get_tree().current_scene
	printerr("waited for %s, current scene: %s" % [scene_name, current.name if current else "none"])
	return false


func _new_pimple(
	stage: Pimple.State, kind: Pimple.Kind = Pimple.Kind.SQUEEZE, steps: int = 2
) -> Pimple:
	var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(_balancing, _rng, kind, 1.0, steps)
	get_tree().root.add_child(pimple)
	pimple.set_stage(stage)
	return pimple


## Records the pimple's signals as "popped clean", "failed TOO_HARD", "step 1", ...
func _record(pimple: Pimple) -> Array[String]:
	var events: Array[String] = []
	pimple.popped.connect(
		func(clean: bool) -> void: events.append("popped " + ("clean" if clean else "messy"))
	)
	pimple.failed.connect(
		func(r: int) -> void: events.append("failed " + Pimple.FailReason.keys()[r])
	)
	pimple.burst.connect(func() -> void: events.append("burst"))
	pimple.crushed.connect(func() -> void: events.append("crushed"))
	pimple.step_done.connect(func(done: int) -> void: events.append("step %d" % done))
	return events


## Travel (left, right) that works the current step of `pimple`: GOOD_TRAVEL for
## each thumb it wants, 0 for the other.
func _step_travel(pimple: Pimple) -> Vector2:
	var left := GOOD_TRAVEL if pimple.is_active(Pimple.Thumb.LEFT) else 0.0
	var right := GOOD_TRAVEL if pimple.is_active(Pimple.Thumb.RIGHT) else 0.0
	return Vector2(left, right)


## Works the current step of a pressed pimple directly (no game): into green, held,
## back to rest.
func _pimple_step(pimple: Pimple) -> void:
	var travel := _step_travel(pimple)
	pimple.set_travel(travel.x, travel.y)
	pimple.advance(HOLD)
	pimple.set_travel(0.0, 0.0)


## Puts thumb 0 left and thumb 1 right of `pimple`, `spread` px apart on the x
## axis around it (`offset` moves their midpoint). Whole pixels keep travel exact.
func _grip(
	game: Game, pimple: Pimple, spread: float = SPREAD, offset: Vector2 = Vector2.ZERO
) -> void:
	pimple.global_position = pimple.global_position.round()
	var mid := pimple.global_position + offset
	game.handle_touch(0, true, mid - Vector2(spread / 2.0, 0))
	game.handle_touch(1, true, mid + Vector2(spread / 2.0, 0))


## Moves the thumbs of _grip() so their travel in the current step's direction is
## `left` and `right` px.
func _thumbs_to(
	game: Game, pimple: Pimple, left: float, right: float, spread: float = SPREAD
) -> void:
	var way := 1.0 if pimple.current_motion() == Balancing.Motion.SQUEEZE else -1.0
	var mid := pimple.global_position.round()
	var start := Vector2(spread / 2.0, 0)
	game.handle_drag(0, mid - start + Vector2(way * left, 0))
	game.handle_drag(1, mid + start - Vector2(way * right, 0))


## Works the current step of the gripped `pimple` through the game: thumbs into
## green, held, back to rest.
func _game_step(game: Game, pimple: Pimple, spread: float = SPREAD) -> void:
	var travel := _step_travel(pimple)
	_thumbs_to(game, pimple, travel.x, travel.y, spread)
	game.advance(HOLD)
	if is_instance_valid(pimple) and pimple.state == Pimple.State.PRESSING:
		_thumbs_to(game, pimple, 0.0, 0.0, spread)


func _bar(game: Game) -> ThumbBar:
	return game.get_node("%ThumbBar")


func _lift(game: Game, pimple: Pimple) -> void:
	var pos := pimple.global_position if is_instance_valid(pimple) else Vector2.ZERO
	game.handle_touch(1, false, pos)
	game.handle_touch(0, false, pos)


## Grips `pimple`, works every step without a mistake and lifts the thumbs.
func _work(game: Game, pimple: Pimple) -> void:
	_grip(game, pimple)
	for i in pimple.steps_total():
		if not is_instance_valid(pimple) or pimple.state != Pimple.State.PRESSING:
			break
		_game_step(game, pimple)
	_lift(game, pimple)


## Grips `pimple`, makes one too-hard mistake on the first step, then works every
## step and lifts.
func _work_messy(game: Game, pimple: Pimple) -> void:
	_grip(game, pimple)
	var travel := _step_travel(pimple) * 1.5
	_thumbs_to(game, pimple, travel.x, travel.y)
	_thumbs_to(game, pimple, 0.0, 0.0)
	for i in pimple.steps_total():
		if not is_instance_valid(pimple) or pimple.state != Pimple.State.PRESSING:
			break
		_game_step(game, pimple)
	_lift(game, pimple)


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
			# Long hints are wrapped; compare them as one line.
			texts.append(child.text.replace("\n", " "))
	return texts


func reset_save() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	SaveManager.reload()


## Spawns a ripe pimple of `kind`, works it (clean or with one mistake) and
## returns the score gain.
func _score_gain(game: Game, kind: Pimple.Kind = Pimple.Kind.SQUEEZE, clean: bool = true) -> int:
	var pimple := game.spawn_pimple(kind)
	pimple.set_stage(Pimple.State.RIPE)
	var before := game.score
	if clean:
		_work(game, pimple)
	else:
		_work_messy(game, pimple)
	return game.score - before


func _check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures.append(what)
		printerr("FAIL: ", what)


func _check_eq(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s (expected %s, got %s)" % [what, expected, actual])
