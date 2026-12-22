extends SceneTree
## Saves screenshots of the main states for review. Needs a real window, e.g. on Weston:
##   godot --path . --display-driver wayland --rendering-driver opengl3 \
##       --resolution 720x1280 --script tools/screenshots.gd -- reports/phase1
## The last argument is the output prefix (default: reports/shot).
##
## Game scripts are only touched through untyped variables: a --script main loop is
## compiled before the autoloads exist, so naming Game or GameState here would not compile.

const RIPE := 1
const OVERRIPE := 2
const UNRIPE := 0
const DONE := 0

var _prefix := "reports/shot"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_prefix = args[0]
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var game_state: Node = root.get_node("GameState")

	change_scene_to_file(game_state.MENU_SCENE)
	await _frames(3)
	_report_buttons()
	await _shoot("menu")

	game_state.start_game()
	await _frames(3)
	var game = current_scene
	game.set_process(false)
	game.set_seed(3)
	game.advance(0.0)
	game.spawn_pimple()
	var pimples: Array = game.active_pimples()
	pimples[0].set_stage(UNRIPE)
	pimples[1].set_stage(RIPE)
	pimples[2].set_stage(OVERRIPE)
	pimples[3].set_stage(RIPE)
	game.advance(0.05)
	await _shoot("game_stages")

	var pressed = pimples[1]
	game.handle_touch(0, true, pressed.global_position)
	pressed.pressure = 0.72
	game.advance(0.0)
	await _shoot("pressure_ring")

	game.handle_touch(0, false, pressed.global_position)
	await _frames(8)
	await _shoot("pop_perfect")

	pimples[3].set_stage(RIPE)
	game.handle_touch(0, true, pimples[3].global_position)
	pimples[3].pressure = 0.4
	game.handle_touch(0, false, pimples[3].global_position)
	game.handle_touch(0, true, pimples[2].global_position)
	pimples[2].pressure = 0.95
	game.handle_touch(0, false, pimples[2].global_position)
	var bursting = game.spawn_pimple()
	bursting.set_stage(OVERRIPE)
	bursting.advance(10.0)
	await _frames(10)
	await _shoot("weak_hard_burst")

	var character = game.get_node("%Character")
	for mood in [["face_neutral", 0.0], ["face_twitch", 50.0], ["face_cry", 85.0]]:
		game.aua = mood[1]
		game.advance(0.0)
		await _frames(2)
		await _shoot(mood[0])

	game.aua = 0.0
	game.advance(0.0)
	character.set_debug_overlay(true)
	await _frames(2)
	await _shoot("debug_overlay")

	game_state.finish_level(1850, 2, DONE)
	game_state.show_result()
	await _frames(3)
	_report_buttons()
	await _shoot("result")
	quit.call_deferred()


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
	for node in current_scene.find_children("*", "Button"):
		var button := node as Button
		print("button '%s': %s px" % [button.text, button.size])
