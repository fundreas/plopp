extends SceneTree
## Saves screenshots of the main states for review. Needs a real window, e.g. on Weston:
##   godot --path . --display-driver wayland --rendering-driver opengl3 \
##       --resolution 720x1280 --script tools/screenshots.gd -- reports/phase5
## The last argument is the output prefix (default: reports/shot).
##
## Game scripts are only touched through untyped variables: a --script main loop is
## compiled before the autoloads exist, so naming Game or GameState here would not compile.
## The save file is redirected to user://screenshot_save.json and deleted at the end.

# Pimple.State, Pimple.Kind, Pimple.Thumb and Game.EndReason values.
const UNRIPE := 0
const RIPE := 1
const OVERRIPE := 2
const SQUEEZE := 0
const PULL := 1
const BLACKHEAD := 2
const DEEP := 3
const BOSS := 4
const LEFT := 0
const RIGHT := 1
const DONE := 0
const FLED := 2
const SAVE_PATH := "user://screenshot_save.json"

var _prefix := "reports/shot"
var _game_state: Node
## Where the fingers are, drawn as circles in the thumb shots (no thumbs on screen),
## and captions ([position, text]) for the side-by-side shots.
var _finger_marks: Array[Vector2] = []
var _captions: Array = []
var _finger_layer: Node2D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_prefix = args[0]
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_game_state = root.get_node("GameState")
	# Touch hints, as on the phone.
	_game_state.uses_mouse = false
	var save_manager: Node = root.get_node("SaveManager")
	save_manager.save_path = SAVE_PATH
	save_manager.reload()

	_finger_layer = Node2D.new()
	_finger_layer.z_index = 100
	_finger_layer.draw.connect(_draw_fingers)
	root.add_child.call_deferred(_finger_layer)
	change_scene_to_file(_game_state.MENU_SCENE)
	await _frames(3)
	await _shoot("menu")

	# Gesicht has two stars, so Rücken is open and Brust is locked.
	save_manager.record("face", 2350, 2)
	_game_state.go_to_level_select()
	await _frames(3)
	_report_buttons()
	await _shoot("level_select")

	await _shoot_levels()
	await _shoot_face()
	await _shoot_back()
	await _shoot_chest()
	await _shoot_tutorial()

	_game_state.current_index = 0
	_game_state.finish_level(_game_state.levels[0], 2350, 2, DONE)
	_game_state.show_result()
	await _frames(3)
	_report_buttons()
	await _shoot("result_next")

	_game_state.finish_level(_game_state.levels[0], 450, 0, DONE)
	_game_state.show_result()
	await _frames(3)
	await _shoot("result_nix")

	_game_state.finish_level(_game_state.levels[0], 3000, 0, FLED)
	_game_state.show_result()
	await _frames(3)
	await _shoot("result_fled")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit.call_deferred()


## Each level a few seconds into a round, as it comes: HUD, idle bar, pimples.
func _shoot_levels() -> void:
	for index in 3:
		var game = await _start_level(index, 21 + index)
		for i in 60:
			game.advance(0.1)
		await _frames(3)
		await _shoot(["face", "back", "chest"][index] + "_game")


## Gesicht: the idle bar, the bar in every state for squeeze and pull, the
## ripeness stages, the gripped ring, target circles, pops, the blackhead swipe,
## the moods.
func _shoot_face() -> void:
	var game = await _start_level(0, 3)
	# Three steps instead of the face's two, so the bar shows a left, a right and a both step.
	var pimples: Array = _spawn(game, [SQUEEZE, PULL, BLACKHEAD], 3)
	pimples[0].set_stage(RIPE)
	pimples[1].set_stage(RIPE)
	pimples[0].global_position = Vector2(360, 900)
	pimples[1].global_position = Vector2(360, 620)
	pimples[2].global_position = Vector2(190, 1040)
	game.advance(0.05)
	await _frames(4)
	await _shoot("bar_idle")

	await _shoot_bar(game, pimples[0], "squeeze", 320.0)
	await _shoot_bar(game, pimples[1], "pull", 180.0)

	var blackhead = pimples[2]
	var start: Vector2 = blackhead.global_position
	game.handle_touch(0, true, start)
	game.handle_drag(0, start + Vector2(55, -20))
	game.advance(0.0)
	await _frames(2)
	await _shoot("blackhead_swipe")
	game.handle_drag(0, start + Vector2(100, -30))
	game.handle_touch(0, false, start + Vector2(100, -30))
	await _frames(50)
	_clear_texts(game)
	_free_all(game)

	# The three stages of both types side by side, no captions: what does a
	# first-time player see?
	var row := 0
	for kind in [SQUEEZE, PULL]:
		var column := 0
		for stage in [UNRIPE, RIPE, OVERRIPE]:
			var one = game.spawn_pimple(kind)
			one.set_stage(stage)
			one.frozen = true
			one.global_position = Vector2(170 + column * 190, 640 + row * 230)
			column += 1
		row += 1
	_clear_texts(game)
	game.advance(0.5)
	await _frames(3)
	await _shoot("ripeness")
	# The short pop-up when one turns ripe.
	_free_all(game)
	var ripening = game.spawn_pimple(SQUEEZE)
	ripening.set_stage(UNRIPE)
	ripening.global_position = Vector2(360, 760)
	while ripening.state == UNRIPE:
		game.advance(0.05)
	game.advance(0.1)
	await _frames(2)
	await _shoot("ripe_pop")
	_free_all(game)

	# The gripped pimple's ring, a neighbour without one.
	var held = game.spawn_pimple(SQUEEZE)
	held.set_stage(RIPE)
	held.global_position = Vector2(360, 880)
	var other = game.spawn_pimple(PULL)
	other.set_stage(RIPE)
	other.global_position = Vector2(360, 620)
	_clear_texts(game)
	_fingers(game, held.global_position + Vector2(0, 30), 320.0, 0.0)
	game.advance(0.3)
	_mark_fingers(
		[held.global_position + Vector2(-160, 30), held.global_position + Vector2(160, 30)]
	)
	await _frames(3)
	await _shoot("grip_ring")
	_mark_fingers([])
	_lift(game, held.global_position)
	_clear_texts(game)

	# Target circles: thumbs too close for a squeeze, and a single thumb.
	_fingers(game, held.global_position, 200.0, 0.0)
	_mark_fingers([held.global_position - Vector2(100, 0), held.global_position + Vector2(100, 0)])
	game.advance(0.3)
	await _frames(6)
	await _shoot("targets_too_close")
	_mark_fingers([])
	_lift(game, held.global_position)
	game.advance(3.0)
	_clear_texts(game)
	game.handle_touch(0, true, held.global_position)
	game.advance(0.6)
	_mark_fingers([held.global_position])
	await _frames(4)
	await _shoot("targets_one_thumb")
	_mark_fingers([])
	game.handle_touch(0, false, held.global_position)
	game.advance(3.0)
	_clear_texts(game)

	# Unripe: no grip, only the hint.
	var unripe = game.spawn_pimple(PULL)
	unripe.set_stage(UNRIPE)
	unripe.global_position = Vector2(360, 1060)
	_clear_texts(game)
	_fingers(game, unripe.global_position, 200.0, 0.0)
	_mark_fingers(
		[unripe.global_position - Vector2(100, 0), unripe.global_position + Vector2(100, 0)]
	)
	game.advance(0.2)
	await _frames(4)
	await _shoot("unripe_hint")
	_mark_fingers([])
	_lift(game, unripe.global_position)
	game.advance(2.0)
	_clear_texts(game)

	# The mouse on a pimple.
	game.handle_mouse_button(true, held.global_position)
	game.handle_mouse_button(false, held.global_position)
	game.advance(0.2)
	await _frames(6)
	await _shoot("mouse_hint")
	game.advance(2.0)
	_clear_texts(game)

	for mood in [["face_twitch", 50.0], ["face_cry", 85.0]]:
		game.aua = mood[1]
		game.advance(0.0)
		await _frames(2)
		await _shoot(mood[0])
	game.aua = 0.0
	game.advance(0.0)
	var character = game.get_node("%Character")
	character.set_debug_overlay(true)
	await _frames(2)
	await _shoot("face_zones")
	character.set_debug_overlay(false)


func _free_all(game) -> void:
	for pimple in game.pimples():
		pimple.free()


## The bar on `pimple` (thumbs `spread` px apart, a bit below it), every state:
## a one-thumb step on its way, in green, going back, the other thumb, a mistake,
## both thumbs; shots named <motion>_left and so on.
func _shoot_bar(game, pimple, motion: String, spread: float) -> void:
	pimple.set_thumbs([LEFT, RIGHT])
	pimple.global_position = pimple.global_position.round()
	var center: Vector2 = pimple.global_position
	var left := center + Vector2(-spread / 2.0, 30)
	var right := center + Vector2(spread / 2.0, 30)
	game.handle_touch(0, true, left)
	game.handle_touch(1, true, right)
	var bar = game.get_node("%ThumbBar")
	var inward_left := left.direction_to(center)
	var inward_right := right.direction_to(center)
	var way := 1.0 if motion == "squeeze" else -1.0
	var move := func(l: float, r: float) -> Array[Vector2]:
		return _thumbs(game, left, right, inward_left, inward_right, way, l, r)
	# On its way to green: the big arrow shows the way.
	var spots: Array[Vector2] = move.call(14.0, 3.0)
	bar.advance(1.0)
	game.advance(0.0)
	await _shot_with(spots, "%s_left" % motion)
	# In green, half of the dwell done.
	spots = move.call(62.0, 3.0)
	bar.advance(1.0)
	game.advance(0.06)
	await _shot_with(spots, "%s_left_green" % motion)
	game.advance(0.1)
	# Going back: the left one still out, the right one home.
	spots = move.call(45.0, 4.0)
	bar.advance(1.0)
	game.advance(0.0)
	await _shot_with(spots, "%s_back" % motion)
	spots = move.call(0.0, 0.0)
	spots = move.call(3.0, 30.0)
	bar.advance(1.0)
	game.advance(0.0)
	await _shot_with(spots, "%s_right" % motion)
	# Too far: red flash, a plaster, back.
	spots = move.call(3.0, 96.0)
	bar.advance(0.03)
	game.advance(0.0)
	await _shot_with(spots, "%s_mistake" % motion)
	spots = move.call(0.0, 0.0)
	game.advance(0.6)
	spots = move.call(3.0, 62.0)
	game.advance(0.15)
	spots = move.call(0.0, 0.0)
	spots = move.call(40.0, 50.0)
	bar.advance(1.0)
	game.advance(0.0)
	_clear_texts(game)
	await _shot_with(spots, "%s_both" % motion)
	# Pop it and catch the pop: clean for squeeze (its mistake forgotten), messy for pull.
	if motion == "squeeze":
		pimple.mistakes = 0
	move.call(62.0, 62.0)
	_mark_fingers([])
	game.advance(0.15)
	await _frames(5)
	await _shoot("pop_clean" if motion == "squeeze" else "pop_messy")
	_lift(game, center)
	game.advance(1.5)
	await _frames(10)
	_clear_texts(game)


func _shot_with(spots: Array[Vector2], shot_name: String) -> void:
	_mark_fingers(spots)
	await _frames(2)
	await _shoot(shot_name)
	_mark_fingers([])


## Moves the thumbs to `left_travel` and `right_travel` px (squeeze way: inward)
## and returns where they are.
func _thumbs(
	game,
	left: Vector2,
	right: Vector2,
	inward_left: Vector2,
	inward_right: Vector2,
	way: float,
	left_travel: float,
	right_travel: float
) -> Array[Vector2]:
	var a := left + inward_left * left_travel * way
	var b := right + inward_right * right_travel * way
	game.handle_drag(0, a)
	game.handle_drag(1, b)
	return [a, b]


## Rücken: the types side by side, progress and mistakes, the trembling last step, a
## messy pop, a crushed pimple's sore spot, the scream and a twitch.
func _shoot_back() -> void:
	var game = await _start_level(1, 5)
	var pimples: Array = _spawn(game, [DEEP, BOSS, SQUEEZE, PULL, BLACKHEAD])
	game.advance(0.05)
	await _frames(4)
	await _shoot("back_hints")
	await _frames(110)
	_clear_texts(game)

	# Every type side by side, ripe, and the stages of squeeze and pull pimples.
	for pimple in game.pimples():
		if not pimples.has(pimple):
			pimple.free()
	var row := [
		[pimples[2], "Quetsch-Pickel"],
		[pimples[3], "Zieh-Pickel"],
		[pimples[0], "Tiefer Brocken"],
		[pimples[1], "Boss"],
		[pimples[4], "Mitesser"]
	]
	var places := [
		Vector2(180, 470),
		Vector2(540, 470),
		Vector2(140, 640),
		Vector2(360, 640),
		Vector2(580, 640)
	]
	for i in row.size():
		var pimple = row[i][0]
		pimple.set_stage(RIPE)
		pimple.global_position = places[i]
		_captions.append([places[i] + Vector2(0, 110 if i == 3 else 75), row[i][1]])
	var stages: Array = []
	for kind in [SQUEEZE, PULL]:
		for stage in [UNRIPE, RIPE, OVERRIPE]:
			var one = game.spawn_pimple(kind)
			one.set_stage(stage)
			stages.append(one)
	for i in stages.size():
		var x := 140 + (i % 3) * 220
		var y := 830 + (i / 3) * 170
		stages[i].global_position = Vector2(x, y)
		_captions.append([Vector2(x, y + 80), ["unreif", "reif", "überreif"][i % 3]])
	_clear_texts(game)
	game.advance(0.0)
	await _frames(3)
	await _shoot("types")
	_captions = []
	for pimple in game.pimples():
		pimple.free()

	# Progress: steps done 0, 1, 2 of 3 (the last one trembles), for both motions;
	# mistakes 0, 1, 2.
	var grid: Array = []
	for kind in [SQUEEZE, PULL]:
		for done in 3:
			var one = game.spawn_pimple(kind)
			one.set_stage(RIPE)
			one.steps_done = done
			grid.append([one, "%d/3" % done])
	for kind in [SQUEEZE, PULL]:
		for mistakes in 3:
			var one = game.spawn_pimple(kind)
			one.set_stage(RIPE)
			one.mistakes = mistakes
			grid.append([one, "%d Fehler" % mistakes])
	for i in grid.size():
		var x := 140 + (i % 3) * 220
		var y := 420 + (i / 3) * 190
		grid[i][0].global_position = Vector2(x, y)
		_captions.append([Vector2(x, y + 85), grid[i][1]])
	_clear_texts(game)
	game.advance(0.0)
	await _frames(3)
	await _shoot("progress_mistakes")
	game.advance(0.03)
	await _frames(2)
	await _shoot("progress_mistakes_b")
	_captions = []
	for pimple in game.pimples():
		pimple.free()

	# The last step due, gripped: trembling, both halves lit.
	var last = game.spawn_pimple(SQUEEZE)
	last.set_stage(RIPE)
	last.global_position = Vector2(360, 820)
	last.steps_done = 2
	_clear_texts(game)
	_fingers(game, last.global_position + Vector2(0, 30), 320.0, 0.0)
	game.handle_drag(0, last.global_position + Vector2(-160 + 30, 30))
	game.handle_drag(1, last.global_position + Vector2(160 - 25, 30))
	game.advance(0.0)
	_mark_fingers(
		[last.global_position + Vector2(-130, 30), last.global_position + Vector2(135, 30)]
	)
	await _frames(3)
	await _shoot("last_step")
	_mark_fingers([])
	_lift(game, last.global_position)
	last.free()

	# A messy pop: one mistake, then both steps.
	var messy = game.spawn_pimple(PULL)
	messy.set_stage(RIPE)
	messy.global_position = Vector2(360, 820)
	messy.mistakes = 1
	messy.steps_done = 2
	_clear_texts(game)
	_fingers(game, messy.global_position, 200.0, 0.0)
	game.handle_drag(0, messy.global_position + Vector2(-100 - 66, 0))
	game.handle_drag(1, messy.global_position + Vector2(100 + 66, 0))
	game.advance(0.15)
	await _frames(5)
	await _shoot("pop_messy")
	_lift(game, messy.global_position)
	await _frames(60)
	_clear_texts(game)

	# A crushed pimple leaves a sore spot; a finger on it makes him scream.
	var crushed = game.spawn_pimple(SQUEEZE)
	crushed.set_stage(RIPE)
	crushed.global_position = Vector2(360, 700)
	crushed.set_thumbs([LEFT, LEFT])
	_clear_texts(game)
	var center: Vector2 = crushed.global_position
	_fingers(game, center, 320.0, 0.0)
	for i in 3:
		game.handle_drag(0, center + Vector2(-160 + 90, 0))
		game.handle_drag(0, center + Vector2(-160, 0))
	_lift(game, center)
	game.advance(0.05)
	await _frames(4)
	await _shoot("crushed")
	game.aua = 0.0
	game.advance(2.0)
	_clear_texts(game)
	await _frames(40)
	await _shoot("sore_spot")
	game.handle_touch(0, true, center + Vector2(8, 4))
	_mark_fingers([center + Vector2(8, 4)])
	game.advance(0.05)
	await _frames(8)
	await _shoot("scream")
	_mark_fingers([])
	game.handle_touch(0, false, center)
	game.advance(2.0)
	_clear_texts(game)

	var character = game.get_node("%Character")
	while character.next_twitch_in() > 0.0:
		game.advance(0.1)
	game.advance(0.25)
	await _frames(2)
	await _shoot("back_twitch")
	game.advance(1.0)
	for mood in [["back_twitch_mood", 50.0], ["back_cry", 85.0]]:
		game.aua = mood[1]
		game.advance(0.0)
		await _frames(2)
		await _shoot(mood[0])


## Brust: a round after a few seconds, with the deep one in its pull steps.
func _shoot_chest() -> void:
	var game = await _start_level(2, 11)
	for i in 40:
		game.advance(0.25)
	for pimple in game.active_pimples():
		if pimple.state == UNRIPE:
			pimple.set_stage(RIPE)
	game.advance(0.05)
	await _frames(4)
	await _shoot("chest")
	for mood in [["chest_twitch", 50.0], ["chest_cry", 85.0]]:
		game.aua = mood[1]
		game.advance(0.0)
		await _frames(2)
		await _shoot(mood[0])


## Every tutorial step, played through the real tutorial with the game's input calls.
func _shoot_tutorial() -> void:
	_game_state.uses_mouse = false
	_game_state.show_tutorial()
	await _frames(3)
	var tutorial = current_scene
	tutorial.set_process(false)
	var game = tutorial.game
	_advance(tutorial, 1.0)
	await _frames(2)
	await _shoot("tutorial_1_ripeness")
	_advance(tutorial, 4.5)
	await _frames(2)
	await _shoot("tutorial_1_ripened")
	tutorial.next()
	_advance(tutorial, 0.7)
	await _frames(2)
	await _shoot("tutorial_2_grip")
	var points: Array = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_advance(tutorial, 0.1)
	_tutorial_move(tutorial, points, 25.0, 0.0)
	_advance(tutorial, 0.6)
	await _tutorial_shot("tutorial_3_squeeze")
	_tutorial_move(tutorial, points, 62.0, 0.0)
	_advance(tutorial, 0.15)
	_tutorial_move(tutorial, points, 40.0, 0.0)
	_advance(tutorial, 0.5)
	await _tutorial_shot("tutorial_3_back")
	_tutorial_move(tutorial, points, 0.0, 0.0)
	_tutorial_move(tutorial, points, 30.0, 30.0)
	_advance(tutorial, 0.5)
	await _tutorial_shot("tutorial_3_both")
	_tutorial_move(tutorial, points, 62.0, 62.0)
	_advance(tutorial, 0.15)
	_lift(game, points[0])
	_advance(tutorial, 0.6)
	await _frames(2)
	await _shoot("tutorial_4_pull")
	points = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_advance(tutorial, 0.1)
	_tutorial_move(tutorial, points, 0.0, 25.0)
	_advance(tutorial, 0.6)
	await _tutorial_shot("tutorial_4_pull_step")
	_lift(game, points[0])
	tutorial.next()
	points = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_advance(tutorial, 0.1)
	_tutorial_move(tutorial, points, 96.0, 0.0)
	_advance(tutorial, 0.1)
	await _tutorial_shot("tutorial_5_mistakes")
	_lift(game, points[0])
	tutorial.next()
	_advance(tutorial, 0.8)
	await _frames(2)
	await _shoot("tutorial_6_blackhead")
	tutorial.next()
	_advance(tutorial, 0.5)
	await _frames(2)
	await _shoot("tutorial_7_sore")
	var spot: Vector2 = tutorial.pimple.global_position
	game.handle_touch(2, true, spot)
	_advance(tutorial, 0.1)
	_mark_fingers([spot])
	await _frames(3)
	await _shoot("tutorial_7_sore_touched")
	_mark_fingers([])
	game.handle_touch(2, false, spot)
	tutorial.next()
	_advance(tutorial, 0.5)
	await _frames(2)
	await _shoot("tutorial_8_done")


func _advance(tutorial, seconds: float) -> void:
	for i in roundi(seconds / (1.0 / 60.0)):
		tutorial.advance(1.0 / 60.0)


## Moves the tutorial thumbs to `left`/`right` px of travel in the step's direction.
func _tutorial_move(tutorial, points: Array, left: float, right: float) -> void:
	var way := 1.0 if tutorial.pimple.current_motion() == SQUEEZE else -1.0
	tutorial.game.handle_drag(0, points[0] + Vector2(way * left, 0))
	tutorial.game.handle_drag(1, points[1] - Vector2(way * right, 0))
	_finger_marks = [points[0] + Vector2(way * left, 0), points[1] - Vector2(way * right, 0)]


func _tutorial_shot(shot_name: String) -> void:
	_finger_layer.queue_redraw()
	await _frames(2)
	await _shoot(shot_name)
	_mark_fingers([])


## Puts fingers 0 and 1 `distance` px apart around `center` along `angle`.
func _fingers(game, center: Vector2, distance: float, angle: float) -> void:
	var half := Vector2.from_angle(angle) * distance / 2.0
	game.handle_touch(0, true, center - half)
	game.handle_touch(1, true, center + half)


func _clear_texts(game) -> void:
	for child in game.get_node("%Effects").get_children():
		child.free()


func _mark_fingers(points: Array[Vector2]) -> void:
	_finger_marks = points
	_finger_layer.queue_redraw()


func _set_captions(captions: Array) -> void:
	_captions = captions
	_finger_layer.queue_redraw()


func _draw_fingers() -> void:
	for point in _finger_marks:
		_finger_layer.draw_circle(point, 34.0, Color(1, 1, 1, 0.35))
		_finger_layer.draw_circle(point, 34.0, Color(0.1, 0.1, 0.1, 0.6), false, 4.0, true)
	var font := ThemeDB.fallback_font
	for caption in _captions:
		var width := font.get_string_size(caption[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var pos: Vector2 = caption[0] - Vector2(width / 2.0, 0)
		_finger_layer.draw_string_outline(
			font, pos, caption[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color.WHITE
		)
		_finger_layer.draw_string(
			font, pos, caption[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.BLACK
		)


func _lift(game, center: Vector2) -> void:
	game.handle_touch(1, false, center)
	game.handle_touch(0, false, center)


func _start_level(index: int, seed_value: int):
	_game_state.start_level(index)
	await _frames(3)
	var game = current_scene
	game.set_process(false)
	game.set_seed(seed_value)
	return game


## Starts the round without its own spawns and places pimples of the given kinds.
## `steps` (if not 0) replaces the level's steps per squeeze or pull pimple.
func _spawn(game, kinds: Array, steps: int = 0) -> Array:
	var level = game.level.duplicate()
	if steps > 0:
		level.steps_per_pimple = steps
	level.pimples_at_start = 0
	game.level = level
	game.advance(0.0)
	var result: Array = []
	for kind in kinds:
		result.append(game.spawn_pimple(kind))
	return result


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _shoot(shot_name: String) -> void:
	_finger_layer.queue_redraw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	# The window may be scaled (Weston's kiosk shell maximizes it); save at base size.
	var base := Vector2i(root.get_visible_rect().size)
	if image.get_size() != base:
		image.resize(base.x, base.y, Image.INTERPOLATE_LANCZOS)
	var path := "%s_%s.png" % [_prefix, shot_name]
	image.save_png(path)
	print("saved %s (%dx%d)" % [path, image.get_width(), image.get_height()])
	# Continue from the main loop, not from inside the frame_post_draw emission.
	await process_frame


func _report_buttons() -> void:
	for node in current_scene.find_children("*", "Button", true, false):
		var button := node as Button
		print("button '%s': %s px, disabled %s" % [button.name, button.size, button.disabled])
