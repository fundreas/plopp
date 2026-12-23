extends SceneTree
## Saves screenshots of the main states for review (phase 6: every state of the
## pimple with the thumbs drawn as circles). Needs a real window, e.g. on Weston:
##   godot --path . --display-driver wayland --rendering-driver opengl3 \
##       --resolution 720x1280 --script tools/screenshots.gd -- reports/phase6
## The last argument is the output prefix (default: reports/shot).
##
## Game scripts are only touched through untyped variables: a --script main loop is
## compiled before the autoloads exist, so naming Game or GameState here would not compile.
## The save file is redirected to user://screenshot_save.json and deleted at the end.

# Pimple.State, Pimple.Kind and Game.EndReason values.
const UNRIPE := 0
const RIPE := 1
const OVERRIPE := 2
const PRESSING := 3
const POPPED := 4
const SQUEEZE := 0
const PULL := 1
const BLACKHEAD := 2
const DEEP := 3
const BOSS := 4
const DONE := 0
const FLED := 2
## Thumbs as drawn in the shots: a thumb's contact area (10 mm), and how far
## apart (px) a hand puts them around a pimple to squeeze and to pull.
const THUMB_RADIUS := 50.0
const SQUEEZE_SPREAD := 280.0
const PULL_SPREAD := 200.0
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
	# The menu shots show the menu, not the intro of a first start.
	save_manager.set_intro_seen(false)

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
	await _shoot_states()
	await _shoot_game_moments()
	await _shoot_types()
	await _shoot_moods()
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


## Each level a few seconds into a round, as it comes: HUD, pimples.
func _shoot_levels() -> void:
	for index in 3:
		var game = await _start_level(index, 21 + index)
		for i in 60:
			game.advance(0.1)
		await _frames(3)
		await _shoot(["face", "back", "chest"][index] + "_game")


## A held pimple in a given state, drawn as it looks with the thumbs on it: the
## rules stand still (only the look moves), the thumbs are drawn as circles.
## `case`: kind, lead, section, progress, irritation, left and right side pressure.
func _hold_state(game, at: Vector2, case: Dictionary, spread: float = 0.0) -> Array[Vector2]:
	var pimple = game.spawn_pimple(case.get("kind", SQUEEZE))
	pimple.set_stage(RIPE)
	pimple.frozen = true
	pimple.global_position = at
	pimple.lead = case.get("lead", 0.0)
	pimple.begin_press()
	pimple.section = case.get("section", 0)
	pimple.progress = case.get("progress", 0.0)
	pimple.irritation = case.get("irritation", 0.0)
	pimple.peak_irritation = pimple.irritation
	var full: float = pimple.full_travel()
	var pull: bool = pimple.current_motion() == PULL
	var left: float = maxf(case.get("left", 0.0) - maxf(pimple.lead, 0.0), 0.0) * full
	var right: float = maxf(case.get("right", 0.0) - maxf(-pimple.lead, 0.0), 0.0) * full
	pimple.set_travel(left, right, 0.0)
	for i in 150:
		pimple.look().advance(pimple, 1.0 / 60.0)
	pimple.queue_redraw()
	if spread <= 0.0:
		spread = PULL_SPREAD if pull else SQUEEZE_SPREAD
	var way := -1.0 if pull else 1.0
	return [
		at + Vector2(-spread / 2.0 + way * left, 0), at + Vector2(spread / 2.0 - way * right, 0)
	]


## Up to five held states in a column down the middle of the face, with captions.
func _column(game, cases: Array, shot_name: String) -> void:
	_free_all(game)
	var marks: Array[Vector2] = []
	_captions = []
	for i in cases.size():
		var at := Vector2(360, 390 + i * 185)
		marks.append_array(_hold_state(game, at, cases[i]))
		_captions.append([at + Vector2(0, 92), cases[i].get("caption", "")])
	_clear_texts(game)
	_mark_fingers(marks)
	await _frames(3)
	await _shoot(shot_name)
	_mark_fingers([])
	_captions = []
	_free_all(game)


## Up to six held states in two columns (thumbs a little closer: 250 px).
func _grid(game, cases: Array, shot_name: String) -> void:
	_free_all(game)
	var marks: Array[Vector2] = []
	_captions = []
	for i in cases.size():
		var at := Vector2(185 + (i % 2) * 350, 440 + (i / 2) * 270)
		var pull: bool = cases[i].get("kind", SQUEEZE) == PULL
		marks.append_array(_hold_state(game, at, cases[i], 180.0 if pull else 250.0))
		_captions.append([at + Vector2(0, 105), cases[i].get("caption", "")])
	_clear_texts(game)
	_mark_fingers(marks)
	await _frames(3)
	await _shoot(shot_name)
	_mark_fingers([])
	_captions = []
	_free_all(game)


## Every state of the pimple, held, with the thumbs on it.
func _shoot_states() -> void:
	var game = await _start_level(0, 3)
	_spawn(game, [])
	for kind in [SQUEEZE, PULL]:
		var cases: Array = []
		for progress in [0.0, 0.25, 0.5, 0.75, 0.95]:
			var press: float = minf(progress + 0.2, 1.0)
			(
				cases
				. append(
					{
						"kind": kind,
						"progress": progress,
						"left": press,
						"right": press,
						"caption": "%d %%" % roundi(progress * 100),
					}
				)
			)
		await _column(game, cases, ["squeeze", "pull"][kind] + "_progress")
	await _grid(
		game,
		[
			{"left": 0.45, "right": 0.1, "progress": 0.05, "caption": "schief links, leicht"},
			{"left": 0.1, "right": 0.45, "progress": 0.05, "caption": "schief rechts, leicht"},
			{"left": 0.65, "right": 0.05, "progress": 0.05, "caption": "schief links, stark"},
			{"left": 0.05, "right": 0.65, "progress": 0.05, "caption": "schief rechts, stark"},
			{
				"kind": PULL,
				"left": 0.6,
				"right": 0.1,
				"progress": 0.05,
				"caption": "Zieh: schief links"
			},
			{"left": 0.8, "right": 0.8, "progress": 0.1, "caption": "zu fest"},
		],
		"lopsided_too_hard"
	)
	var irritation: Array = []
	for level in [0.15, 0.35, 0.6, 0.9]:
		(
			irritation
			. append(
				{
					"left": 0.45,
					"right": 0.45,
					"progress": 0.3,
					"irritation": level,
					"caption": "Reizung %d %%" % roundi(level * 100),
				}
			)
		)
	await _grid(game, irritation, "irritation")
	await _grid(
		game,
		[
			{"lead": 0.4, "caption": "schief gewachsen, Ruhe"},
			{"lead": 0.4, "left": 0.4, "right": 0.0, "caption": "gegriffen"},
			{"lead": 0.4, "left": 0.4, "right": 0.25, "caption": "holt auf"},
			{"lead": 0.4, "left": 0.45, "right": 0.45, "progress": 0.2, "caption": "rund"},
			{
				"kind": PULL,
				"lead": -0.4,
				"left": 0.0,
				"right": 0.4,
				"caption": "Zieh, schief gewachsen"
			},
			{
				"kind": PULL,
				"lead": -0.4,
				"left": 0.45,
				"right": 0.45,
				"progress": 0.2,
				"caption": "Zieh, rund"
			},
		],
		"uneven"
	)
	# Not held: an uneven one at rest shows which side must catch up.
	await _column(
		game,
		[
			{"progress": 0.9, "left": 1.0, "right": 1.0, "caption": "gleich ploppt er"},
			{
				"kind": PULL,
				"progress": 0.92,
				"left": 1.0,
				"right": 1.0,
				"caption": "Zieh: gleich ploppt er"
			},
		],
		"before_pop"
	)
	await _column(
		game,
		[
			{
				"kind": DEEP,
				"progress": 0.4,
				"left": 0.6,
				"right": 0.6,
				"caption": "Brocken: quetschen"
			},
			{
				"kind": DEEP,
				"section": 1,
				"progress": 0.3,
				"left": 0.5,
				"right": 0.5,
				"caption": "Brocken: ziehen"
			},
			{"kind": BOSS, "progress": 0.4, "left": 0.55, "right": 0.55, "caption": "Boss"},
			{
				"kind": BOSS,
				"section": 1,
				"progress": 0.5,
				"left": 0.7,
				"right": 0.7,
				"irritation": 0.5,
				"caption": "Boss, gereizt"
			},
		],
		"deep_boss"
	)
	await _shoot_shift(game)
	await _shoot_magnifier(game)


## The deep one's shift: the thick side moves over, thumbs held where they were.
func _shoot_shift(game) -> void:
	_free_all(game)
	var deep = game.spawn_pimple(DEEP)
	deep.set_stage(RIPE)
	deep.frozen = true
	deep.global_position = Vector2(360, 700)
	game.advance(0.0)
	_clear_texts(game)
	deep.lead = 0.4
	_fingers(game, deep.global_position, SQUEEZE_SPREAD, 0.0)
	var left: Vector2 = deep.global_position - Vector2(SQUEEZE_SPREAD / 2.0, 0)
	var right: Vector2 = deep.global_position + Vector2(SQUEEZE_SPREAD / 2.0, 0)
	# Through the squeeze section, then pull to the shift.
	var marks: Array[Vector2] = [left, right]
	var time := 0.0
	while deep.section == 0 and time < 20.0:
		var aim: float = minf(maxf(deep.progress + 0.25, 0.4), 1.05)
		marks = _move_to(game, deep, left, right, aim)
		game.advance(1.0 / 60.0)
		time += 1.0 / 60.0
	left = marks[0]
	right = marks[1]
	while deep.shifts.size() > 0 and time < 40.0:
		var aim: float = minf(maxf(deep.progress + 0.25, absf(deep.lead)), 1.05)
		marks = _move_to(game, deep, left, right, aim)
		game.advance(1.0 / 60.0)
		time += 1.0 / 60.0
	_clear_texts(game)
	_mark_fingers(marks)
	await _frames(2)
	await _shoot("deep_shift_start")
	for i in roundi(1.5 * 60):
		game.advance(1.0 / 60.0)
	_clear_texts(game)
	await _frames(2)
	await _shoot("deep_shift_middle")
	for i in roundi(1.5 * 60):
		game.advance(1.0 / 60.0)
	_clear_texts(game)
	await _frames(2)
	await _shoot("deep_shift_after")
	_mark_fingers([])
	_lift(game, deep.global_position)
	_free_all(game)


## Moves thumbs 0 and 1 (down at `left` and `right` when the current section
## started) so both sides get side pressure `aim`; returns where they are.
func _move_to(game, pimple, left: Vector2, right: Vector2, aim: float) -> Array[Vector2]:
	var full: float = pimple.full_travel()
	var way := 1.0 if pimple.current_motion() == SQUEEZE else -1.0
	var travel_left: float = maxf(aim - maxf(pimple.lead, 0.0), 0.0) * full
	var travel_right: float = maxf(aim - maxf(-pimple.lead, 0.0), 0.0) * full
	var a := left + Vector2(way * travel_left, 0)
	var b := right - Vector2(way * travel_right, 0)
	game.handle_drag(0, a)
	game.handle_drag(1, b)
	return [a, b]


## The gripped pimple next to the same kind resting, through the real game.
func _shoot_magnifier(game) -> void:
	_free_all(game)
	var rest = game.spawn_pimple(SQUEEZE)
	rest.set_stage(RIPE)
	rest.frozen = true
	rest.global_position = Vector2(170, 560)
	rest.lead = 0.0
	var held = game.spawn_pimple(SQUEEZE)
	held.set_stage(RIPE)
	held.frozen = true
	held.global_position = Vector2(470, 760)
	held.lead = 0.0
	var pull_rest = game.spawn_pimple(PULL)
	pull_rest.set_stage(RIPE)
	pull_rest.frozen = true
	pull_rest.global_position = Vector2(170, 1000)
	pull_rest.lead = 0.0
	game.advance(0.0)
	_clear_texts(game)
	_fingers(game, held.global_position, SQUEEZE_SPREAD, 0.0)
	var marks: Array[Vector2] = []
	for i in 40:
		marks = _move_to(
			game,
			held,
			held.global_position - Vector2(SQUEEZE_SPREAD / 2.0, 0),
			held.global_position + Vector2(SQUEEZE_SPREAD / 2.0, 0),
			0.35
		)
		game.advance(1.0 / 60.0)
	_captions = [
		[rest.global_position + Vector2(0, 70), "in Ruhe"],
		[held.global_position + Vector2(0, 110), "gegriffen"],
		[pull_rest.global_position + Vector2(0, 60), "Zieh in Ruhe"],
	]
	_clear_texts(game)
	_mark_fingers(marks)
	await _frames(2)
	await _shoot("magnifier")
	_mark_fingers([])
	_captions = []
	_lift(game, held.global_position)
	_free_all(game)


## Through the real game: lopsided hint, the squint, pops (clean, irritated),
## the relief, a crushed one and its sore spot, the scream, the target circles,
## the unripe hint, the mouse hint, the blackhead swipe.
func _shoot_game_moments() -> void:
	var game = await _start_level(0, 3)
	_spawn(game, [])
	var pimple = game.spawn_pimple(SQUEEZE)
	pimple.set_stage(RIPE)
	pimple.global_position = Vector2(360, 760)
	pimple.lead = 0.0
	game.advance(0.0)
	_clear_texts(game)
	var center: Vector2 = pimple.global_position
	var left := center - Vector2(SQUEEZE_SPREAD / 2.0, 0)
	var right := center + Vector2(SQUEEZE_SPREAD / 2.0, 0)
	_fingers(game, center, SQUEEZE_SPREAD, 0.0)
	# One thumb only: lopsided, "Schief!", he squints.
	var marks: Array[Vector2] = []
	for i in 30:
		marks = [left + Vector2(33, 0), right]
		game.handle_drag(0, marks[0])
		game.advance(1.0 / 60.0)
	_mark_fingers(marks)
	await _frames(2)
	await _shoot("game_lopsided_hint")
	_mark_fingers([])
	game.handle_drag(0, left)
	game.advance(1.0)
	_clear_texts(game)
	# Calmly to just before the pop, then the clean pop.
	var time := 0.0
	while pimple.progress < 0.97 and time < 10.0:
		marks = _move_to(game, pimple, left, right, minf(pimple.progress + 0.25, 1.0))
		game.advance(1.0 / 60.0)
		time += 1.0 / 60.0
	_clear_texts(game)
	_mark_fingers(marks)
	await _frames(2)
	await _shoot("game_before_pop")
	while pimple.state == PRESSING:
		marks = _move_to(game, pimple, left, right, 1.03)
		game.advance(1.0 / 60.0)
	game.advance(0.08)
	await _frames(1)
	await _shoot("pop_clean")
	game.advance(0.35)
	await _frames(1)
	await _shoot("pop_clean_relief")
	_mark_fingers([])
	_lift(game, center)
	game.advance(2.5)
	_clear_texts(game)
	_free_all(game)

	# Too hard, then an irritated pop.
	pimple = game.spawn_pimple(PULL)
	pimple.set_stage(RIPE)
	pimple.global_position = Vector2(360, 760)
	pimple.lead = 0.0
	game.advance(0.0)
	_clear_texts(game)
	center = pimple.global_position
	left = center - Vector2(PULL_SPREAD / 2.0, 0)
	right = center + Vector2(PULL_SPREAD / 2.0, 0)
	_fingers(game, center, PULL_SPREAD, 0.0)
	for i in 75:
		marks = _move_to(game, pimple, left, right, 1.0)
		game.advance(1.0 / 60.0)
	_mark_fingers(marks)
	await _frames(2)
	await _shoot("game_too_hard_hint")
	game.advance(1.5)
	_clear_texts(game)
	while pimple.state == PRESSING:
		marks = _move_to(game, pimple, left, right, minf(pimple.progress + 0.3, 1.03))
		game.advance(1.0 / 60.0)
	game.advance(0.1)
	_mark_fingers(marks)
	await _frames(1)
	await _shoot("pop_irritated")
	_mark_fingers([])
	_lift(game, center)
	game.advance(2.5)
	_clear_texts(game)
	_free_all(game)

	# Crushed: one thumb all the way in until it gives up; then its sore spot.
	pimple = game.spawn_pimple(SQUEEZE)
	pimple.set_stage(RIPE)
	pimple.global_position = Vector2(360, 760)
	pimple.lead = 0.0
	game.advance(0.0)
	center = pimple.global_position
	left = center - Vector2(SQUEEZE_SPREAD / 2.0, 0)
	right = center + Vector2(SQUEEZE_SPREAD / 2.0, 0)
	_fingers(game, center, SQUEEZE_SPREAD, 0.0)
	game.aua = 0.0
	while pimple.state == PRESSING:
		game.handle_drag(0, left + Vector2(65, 0))
		game.advance(1.0 / 60.0)
	game.advance(0.05)
	_mark_fingers([left + Vector2(65, 0), right])
	await _frames(2)
	await _shoot("crushed")
	_mark_fingers([])
	_lift(game, center)
	game.aua = 0.0
	game.advance(2.0)
	_clear_texts(game)
	await _frames(20)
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
	_free_all(game)

	# Target circles: thumbs too close for a squeeze, and a single thumb.
	var held = game.spawn_pimple(SQUEEZE)
	held.set_stage(RIPE)
	held.global_position = Vector2(360, 880)
	game.advance(0.0)
	_clear_texts(game)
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
	unripe.global_position = Vector2(360, 600)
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
	_free_all(game)

	var blackhead = game.spawn_pimple(BLACKHEAD)
	blackhead.global_position = Vector2(190, 1000)
	game.advance(0.0)
	_clear_texts(game)
	var start: Vector2 = blackhead.global_position
	game.handle_touch(0, true, start)
	game.handle_drag(0, start + Vector2(55, -20))
	game.advance(0.0)
	_mark_fingers([start + Vector2(55, -20)])
	await _frames(2)
	await _shoot("blackhead_swipe")
	_mark_fingers([])
	game.handle_drag(0, start + Vector2(100, -30))
	game.handle_touch(0, false, start + Vector2(100, -30))
	await _frames(30)
	_clear_texts(game)
	_free_all(game)


## The ripeness stages and the types side by side (Rücken), with captions.
func _shoot_types() -> void:
	var game = await _start_level(1, 5)
	var pimples: Array = _spawn(game, [DEEP, BOSS, SQUEEZE, PULL, BLACKHEAD])
	game.advance(0.05)
	await _frames(4)
	await _shoot("back_hints")
	await _frames(110)
	_clear_texts(game)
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
		pimple.frozen = true
		pimple.lead = 0.0
		pimple.global_position = places[i]
		_captions.append([places[i] + Vector2(0, 110 if i == 3 else 75), row[i][1]])
	var stages: Array = []
	for kind in [SQUEEZE, PULL]:
		for stage in [UNRIPE, RIPE, OVERRIPE]:
			var one = game.spawn_pimple(kind)
			one.set_stage(stage)
			one.frozen = true
			one.lead = 0.0
			stages.append(one)
	for i in stages.size():
		var x := 140 + (i % 3) * 220
		var y := 830 + (i / 3) * 170
		stages[i].global_position = Vector2(x, y)
		_captions.append([Vector2(x, y + 80), ["unreif", "reif", "überreif"][i % 3]])
	_clear_texts(game)
	game.advance(0.5)
	await _frames(3)
	await _shoot("types")
	_captions = []
	# Uneven ones at rest, not held: the big arrow on the side that must catch up.
	_free_all(game)
	var uneven := [[SQUEEZE, 0.4], [SQUEEZE, -0.55], [PULL, 0.4], [PULL, -0.55]]
	for i in uneven.size():
		var one = game.spawn_pimple(uneven[i][0])
		one.set_stage(RIPE)
		one.frozen = true
		one.lead = uneven[i][1]
		one.global_position = Vector2(190 + (i % 2) * 340, 600 + (i / 2) * 260)
		_captions.append([one.global_position + Vector2(0, 80), "Vorsprung %+.2f" % uneven[i][1]])
	_clear_texts(game)
	game.advance(0.5)
	await _frames(3)
	await _shoot("uneven_at_rest")
	_captions = []
	_free_all(game)


## Moods on every level, the squint while irritation rises, the relief.
func _shoot_moods() -> void:
	for index in 3:
		var game = await _start_level(index, 9)
		_spawn(game, [])
		var region: String = ["face", "back", "chest"][index]
		for mood in [["%s_twitch" % region, 50.0], ["%s_cry" % region, 85.0]]:
			game.aua = mood[1]
			game.advance(0.0)
			await _frames(2)
			await _shoot(mood[0])
		if index == 0:
			game.aua = 0.0
			game.advance(0.0)
			var character = game.get_node("%Character")
			character.set_debug_overlay(true)
			await _frames(2)
			await _shoot("face_zones")
			character.set_debug_overlay(false)
		if index == 1:
			game.aua = 0.0
			var character = game.get_node("%Character")
			while character.next_twitch_in() > 0.0:
				game.advance(0.1)
			game.advance(0.25)
			await _frames(2)
			await _shoot("back_twitch")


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
	_clear_texts(game)
	_advance(tutorial, 0.7)
	await _frames(2)
	await _shoot("tutorial_2_grip")
	var points: Array = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_finger_marks = [points[0], points[1]]
	_advance(tutorial, 0.1)
	_tutorial_press(tutorial, points, 0.35, 0.35)
	_advance(tutorial, 0.6)
	await _tutorial_shot("tutorial_3_squeeze")
	_tutorial_work(tutorial, points)
	_lift(game, points[0])
	_finger_marks = []
	_clear_texts(game)
	_advance(tutorial, 0.3)
	await _frames(2)
	await _shoot("tutorial_4_uneven")
	points = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_finger_marks = [points[0], points[1]]
	_advance(tutorial, 1.0)
	await _tutorial_shot("tutorial_4_uneven_gripped")
	_tutorial_press(tutorial, points, 0.42, 0.42)
	_advance(tutorial, 0.6)
	await _tutorial_shot("tutorial_4_round")
	_tutorial_work(tutorial, points)
	_lift(game, points[0])
	_finger_marks = []
	_clear_texts(game)
	_advance(tutorial, 0.3)
	points = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_finger_marks = [points[0], points[1]]
	_advance(tutorial, 1.0)
	await _tutorial_shot("tutorial_5_mistakes")
	_tutorial_press(tutorial, points, 0.38, 0.0)
	_advance(tutorial, 0.6)
	await _tutorial_shot("tutorial_5_lopsided")
	_tutorial_press(tutorial, points, 0.9, 0.9)
	_advance(tutorial, 0.6)
	await _tutorial_shot("tutorial_5_too_hard")
	_tutorial_press(tutorial, points, 0.0, 0.0)
	while tutorial.step == 4:
		_advance(tutorial, 0.1)
	_lift(game, points[0])
	_finger_marks = []
	_clear_texts(game)
	_advance(tutorial, 0.5)
	await _frames(2)
	await _shoot("tutorial_6_pull")
	points = tutorial.grip_points()
	game.handle_touch(0, true, points[0])
	game.handle_touch(1, true, points[1])
	_finger_marks = [points[0], points[1]]
	_advance(tutorial, 0.1)
	_tutorial_press(tutorial, points, 0.3, 0.3)
	_advance(tutorial, 0.8)
	await _tutorial_shot("tutorial_6_pull_gripped")
	_lift(game, points[0])
	_finger_marks = []
	_clear_texts(game)
	tutorial.next()
	_clear_texts(game)
	_advance(tutorial, 0.8)
	await _frames(2)
	await _shoot("tutorial_7_blackhead")
	tutorial.next()
	_clear_texts(game)
	_advance(tutorial, 0.5)
	await _frames(2)
	await _shoot("tutorial_8_sore")
	var spot: Vector2 = tutorial.pimple.global_position
	game.handle_touch(2, true, spot)
	_advance(tutorial, 0.1)
	_mark_fingers([spot])
	await _frames(3)
	await _shoot("tutorial_8_sore_touched")
	_mark_fingers([])
	game.handle_touch(2, false, spot)
	tutorial.next()
	_clear_texts(game)
	_advance(tutorial, 0.5)
	await _frames(2)
	await _shoot("tutorial_9_done")


## Moves the tutorial thumbs so both sides get `left` / `right` side pressure.
func _tutorial_press(tutorial, points: Array, left: float, right: float) -> void:
	var pimple = tutorial.pimple
	var way := 1.0 if pimple.current_motion() == SQUEEZE else -1.0
	var full: float = pimple.full_travel()
	var travel_left: float = maxf(left - maxf(pimple.lead, 0.0), 0.0) * full
	var travel_right: float = maxf(right - maxf(-pimple.lead, 0.0), 0.0) * full
	var a: Vector2 = points[0] + Vector2(way * travel_left, 0)
	var b: Vector2 = points[1] - Vector2(way * travel_right, 0)
	tutorial.game.handle_drag(0, a)
	tutorial.game.handle_drag(1, b)
	_finger_marks = [a, b]


## Works the tutorial pimple calmly until the step changes.
func _tutorial_work(tutorial, points: Array) -> void:
	var step: int = tutorial.step
	var time := 0.0
	while tutorial.step == step and time < 15.0:
		var pimple = tutorial.pimple
		var aim: float = minf(maxf(pimple.progress + 0.25, absf(pimple.lead)), 1.03)
		_tutorial_press(tutorial, points, aim, aim)
		tutorial.advance(1.0 / 60.0)
		time += 1.0 / 60.0
	_finger_marks = []
	# Let the "Aaah…" of the pop come and go before the next step's shots.
	_advance(tutorial, 0.6)
	_clear_texts(tutorial.game)


func _advance(tutorial, seconds: float) -> void:
	for i in roundi(seconds / (1.0 / 60.0)):
		tutorial.advance(1.0 / 60.0)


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
		_finger_layer.draw_circle(point, THUMB_RADIUS, Color(1, 1, 1, 0.3))
		_finger_layer.draw_circle(point, THUMB_RADIUS, Color(0.1, 0.1, 0.1, 0.6), false, 4.0, true)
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
func _spawn(game, kinds: Array) -> Array:
	var level = game.level.duplicate()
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


func _free_all(game) -> void:
	for pimple in game.pimples():
		pimple.free()
