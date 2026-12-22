extends SceneTree
## Saves screenshots of the main states for review. Needs a real window, e.g. on Weston:
##   godot --path . --display-driver wayland --rendering-driver opengl3 \
##       --resolution 720x1280 --script tools/screenshots.gd -- reports/phase2
## The last argument is the output prefix (default: reports/shot).
##
## Game scripts are only touched through untyped variables: a --script main loop is
## compiled before the autoloads exist, so naming Game or GameState here would not compile.
## The save file is redirected to user://screenshot_save.json and deleted at the end.

# Pimple.State, Pimple.Kind and Game.EndReason values.
const UNRIPE := 0
const RIPE := 1
const OVERRIPE := 2
const NORMAL := 0
const BLACKHEAD := 1
const DEEP := 2
const BOSS := 3
const DONE := 0
const SAVE_PATH := "user://screenshot_save.json"

var _prefix := "reports/shot"
var _game_state: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_prefix = args[0]
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_game_state = root.get_node("GameState")
	var save_manager: Node = root.get_node("SaveManager")
	save_manager.save_path = SAVE_PATH
	save_manager.reload()

	change_scene_to_file(_game_state.MENU_SCENE)
	await _frames(3)
	await _shoot("menu")

	# Gesicht has two stars, so Rücken is open and Brust is locked.
	save_manager.record("face", 2350, 2)
	_game_state.go_to_level_select()
	await _frames(3)
	_report_buttons()
	await _shoot("level_select")

	await _shoot_face()
	await _shoot_back()
	await _shoot_chest()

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

	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	quit.call_deferred()


## Gesicht: the stages, the new ring, the blackhead swipe and the hints.
func _shoot_face() -> void:
	var game = await _start_level(0, 3)
	var pimples: Array = _spawn(game, [NORMAL, NORMAL, BLACKHEAD])
	pimples[0].set_stage(RIPE)
	pimples[1].set_stage(OVERRIPE)
	game.advance(0.05)
	await _frames(4)
	await _shoot("face_hint")

	await _frames(60)
	var pressed = pimples[0]
	game.handle_touch(0, true, pressed.global_position)
	pressed.pressure = 0.72
	game.advance(0.0)
	await _shoot("ring")
	game.handle_touch(0, false, pressed.global_position)

	var blackhead = pimples[2]
	var start: Vector2 = blackhead.global_position
	game.handle_touch(0, true, start)
	game.handle_drag(0, start + Vector2(55, -20))
	game.advance(0.0)
	await _frames(2)
	await _shoot("blackhead_swipe")
	game.handle_drag(0, start + Vector2(100, -30))
	game.handle_touch(0, false, start + Vector2(100, -30))
	await _frames(8)
	await _shoot("blackhead_out")

	var character = game.get_node("%Character")
	for mood in [["face_twitch", 50.0], ["face_cry", 85.0]]:
		game.aua = mood[1]
		game.advance(0.0)
		await _frames(2)
		await _shoot(mood[0])
	game.aua = 0.0
	game.advance(0.0)
	character.set_debug_overlay(true)
	await _frames(2)
	await _shoot("face_zones")


## Rücken: the deep one in its looks, the boss and a twitch.
func _shoot_back() -> void:
	var game = await _start_level(1, 5)
	var pimples: Array = _spawn(game, [DEEP, DEEP, DEEP, BOSS])
	pimples[0].set_stage(UNRIPE)
	pimples[1].set_stage(RIPE)
	pimples[2].set_stage(RIPE)
	game.advance(0.05)
	await _frames(4)
	await _shoot("back_hints")
	await _frames(70)

	game.handle_touch(0, true, pimples[2].global_position)
	pimples[2].pressure = 0.7
	game.handle_touch(0, false, pimples[2].global_position)
	await _frames(10)
	await _shoot("back_types")

	var boss = pimples[3]
	for pressure in [0.7, 0.75]:
		game.handle_touch(0, true, boss.global_position)
		boss.pressure = pressure
		game.handle_touch(0, false, boss.global_position)
	await _frames(70)
	game.handle_touch(0, true, boss.global_position)
	boss.pressure = 0.74
	game.advance(0.0)
	await _frames(2)
	await _shoot("boss_narrow_ring")
	game.handle_touch(0, false, boss.global_position)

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


## Brust: a normal round after a few seconds.
func _shoot_chest() -> void:
	var game = await _start_level(2, 11)
	for i in 40:
		game.advance(0.25)
	for pimple in game.active_pimples():
		if pimple.kind == NORMAL and pimple.state == UNRIPE:
			pimple.set_stage(RIPE)
	game.advance(0.05)
	await _frames(4)
	await _shoot("chest")
	for mood in [["chest_twitch", 50.0], ["chest_cry", 85.0]]:
		game.aua = mood[1]
		game.advance(0.0)
		await _frames(2)
		await _shoot(mood[0])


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
