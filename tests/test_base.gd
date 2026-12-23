extends Node
## Shared state and helpers of the test suites (tests/test_*.gd). Game and pimples
## are driven through their public methods (advance, handle_touch, handle_drag,
## begin_press/set_travel), not the real clock; routed-input tests send real events.
## Side pressure is travel over the full travel (60 px squeeze, 90 px pull) plus
## the lead of a thick side; the helpers work in pressures where they can.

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
	"uneven_share": 0.0,
}
## The same without pimples spawning by themselves (all grown evenly).
const QUIET := {
	"squeeze_count": 100,
	"pull_count": 0,
	"blackhead_count": 0,
	"deep_count": 0,
	"boss_count": 0,
	"time_limit": 1000.0,
	"pimples_at_start": 0,
	"refill_delay": 1000.0,
	"uneven_share": 0.0,
}
## Thumbs land this far apart (px) in the helpers: enough for a squeeze.
const SPREAD := 300.0

var checks: int = 0
var failures: Array[String] = []
var _balancing: Balancing
var _rng := RandomNumberGenerator.new()
## The thumbs of _grip(): where they are, where the game measures travel from, and
## the section that was in work when it started measuring.
var _hand: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _hand_anchor: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _hand_section: int = 0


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


## A pimple of `kind` at `stage`, grown evenly unless `lead` says otherwise.
func _new_pimple(
	stage: Pimple.State, kind: Pimple.Kind = Pimple.Kind.SQUEEZE, lead: float = 0.0
) -> Pimple:
	var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(_balancing, _rng, kind)
	get_tree().root.add_child(pimple)
	pimple.set_stage(stage)
	pimple.lead = lead
	return pimple


## Records the pimple's signals as "popped clean", "irritated", "crushed", ...
## ("hurt" is left out: it comes every frame the irritation rises).
func _record(pimple: Pimple) -> Array[String]:
	var events: Array[String] = []
	pimple.popped.connect(
		func(clean: bool) -> void: events.append("popped " + ("clean" if clean else "irritated"))
	)
	pimple.failed.connect(
		func(r: int) -> void: events.append("failed " + Pimple.FailReason.keys()[r])
	)
	pimple.burst.connect(func() -> void: events.append("burst"))
	pimple.crushed.connect(func() -> void: events.append("crushed"))
	pimple.irritated.connect(func() -> void: events.append("irritated"))
	pimple.section_done.connect(func(s: int) -> void: events.append("section %d" % s))
	pimple.shifted.connect(func() -> void: events.append("shifted"))
	return events


## The side pressure a calm hand aims both sides at: a little ahead of the
## progress, and at least where the thick side of an uneven one already is (the
## thin side catches up first); a real thumb goes a little past full at the end.
func _calm_aim(pimple: Pimple, ahead: float = 0.2) -> float:
	return minf(maxf(pimple.progress + ahead, absf(pimple.lead)), 1.02)


## Travel (px) for side pressure `pressure` on a side with lead `side_lead`.
func _travel_for(pimple: Pimple, pressure: float, side_lead: float = 0.0) -> float:
	return maxf(pressure - side_lead, 0.0) * pimple.full_travel()


## Works a pressed pimple directly (no game) the calm way: each frame both sides
## a little ahead of the progress (`ahead`), the thin side of an uneven one
## catching up, until it pops or `seconds` are over. Returns the seconds it took.
func _work_pimple(
	pimple: Pimple, ahead: float = 0.2, seconds: float = 30.0, frame: float = FRAME
) -> float:
	var time := 0.0
	while pimple.state == Pimple.State.PRESSING and time < seconds:
		var want := _calm_aim(pimple, ahead)
		var left := _travel_for(pimple, want, maxf(pimple.lead, 0.0))
		var right := _travel_for(pimple, want, maxf(-pimple.lead, 0.0))
		pimple.set_travel(left, right)
		pimple.advance(frame)
		time += frame
	return time


## Puts thumb 0 left and thumb 1 right of `pimple`, `spread` px apart on the x
## axis around it (`offset` moves their midpoint). Whole pixels keep travel exact.
func _grip(
	game: Game, pimple: Pimple, spread: float = SPREAD, offset: Vector2 = Vector2.ZERO
) -> void:
	pimple.global_position = pimple.global_position.round()
	var mid := pimple.global_position + offset
	_hand = [mid - Vector2(spread / 2.0, 0), mid + Vector2(spread / 2.0, 0)]
	_hand_anchor = _hand.duplicate()
	_hand_section = pimple.section
	game.handle_touch(0, true, _hand[0])
	game.handle_touch(1, true, _hand[1])


## Moves the thumbs of _grip() so their travel in the pimple's current direction is
## `left` and `right` px. After a section switch (deep one, boss) the game measures
## from where the thumbs were then, and so does this.
func _thumbs_to(game: Game, pimple: Pimple, left: float, right: float) -> void:
	if pimple.section != _hand_section:
		_hand_section = pimple.section
		_hand_anchor = _hand.duplicate()
	var way := 1.0 if pimple.current_motion() == Balancing.Motion.SQUEEZE else -1.0
	_hand = [_hand_anchor[0] + Vector2(way * left, 0), _hand_anchor[1] - Vector2(way * right, 0)]
	game.handle_drag(0, _hand[0])
	game.handle_drag(1, _hand[1])


## Side pressures through the game: travel for `left` and `right` pressure.
func _press_to(game: Game, pimple: Pimple, left: float, right: float) -> void:
	var travel_left := _travel_for(pimple, left, maxf(pimple.lead, 0.0))
	var travel_right := _travel_for(pimple, right, maxf(-pimple.lead, 0.0))
	_thumbs_to(game, pimple, travel_left, travel_right)


func _lift(game: Game, pimple: Pimple) -> void:
	var pos := pimple.global_position if is_instance_valid(pimple) else Vector2.ZERO
	game.handle_touch(1, false, pos)
	game.handle_touch(0, false, pos)


## Grips `pimple` and works it through the game the calm way until it pops, then
## lifts the thumbs.
func _work(game: Game, pimple: Pimple, seconds: float = 30.0) -> void:
	_grip(game, pimple)
	var time := 0.0
	while is_instance_valid(pimple) and pimple.state == Pimple.State.PRESSING and time < seconds:
		var want := _calm_aim(pimple)
		_press_to(game, pimple, want, want)
		game.advance(FRAME)
		time += FRAME
	_lift(game, pimple)


## Grips `pimple`, pushes both thumbs far too hard until it is irritated past the
## clean threshold (not crushed), then works it calmly until it pops.
func _work_irritated(game: Game, pimple: Pimple) -> void:
	_grip(game, pimple)
	while pimple.peak_irritation < _balancing.clean_irritation:
		_press_to(game, pimple, 1.0, 1.0)
		game.advance(FRAME)
	_press_to(game, pimple, 0.0, 0.0)
	_lift(game, pimple)
	_work(game, pimple)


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


## Deletes the test save. The intro counts as seen for this run unless `intro_seen`
## is false (first-start tests), so the menu stays the menu; nothing is written, the
## file stays missing.
func reset_save(intro_seen: bool = true) -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	SaveManager.reload()
	if intro_seen:
		SaveManager.set_intro_seen(false)


## Spawns a ripe pimple of `kind`, works it (clean or irritated) and returns the
## score gain.
func _score_gain(game: Game, kind: Pimple.Kind = Pimple.Kind.SQUEEZE, clean: bool = true) -> int:
	var pimple := game.spawn_pimple(kind)
	pimple.set_stage(Pimple.State.RIPE)
	var before := game.score
	if clean:
		_work(game, pimple)
	else:
		_work_irritated(game, pimple)
	return game.score - before


func _check(condition: bool, what: String) -> void:
	checks += 1
	if not condition:
		failures.append(what)
		printerr("FAIL: ", what)


func _check_eq(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s (expected %s, got %s)" % [what, expected, actual])
