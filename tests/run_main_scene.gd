extends SceneTree
## Starts the main scene headless, lets it run for a moment and quits (run by
## tools/checks.sh): godot --headless --path . --script res://tests/run_main_scene.gd
##
## The menu starts the music (on a first start the intro its own and its memo), and
## whatever still plays when the engine shuts down is reported as leaked: so the scene
## is unloaded (the intro stops its memo), the sounds are stopped and get a moment of
## real time.
## Autoloads are reached through the tree: a --script main loop is compiled before
## they exist (see run_tests.gd).

const FRAMES := 120
const SILENCE_TIME := 0.3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	for i in FRAMES:
		await process_frame
	var failed := current_scene == null
	if failed:
		printerr("ERROR: the main scene did not start")
	unload_current_scene()
	root.get_node("SoundManager").call("stop_all")
	await create_timer(SILENCE_TIME, true, false, true).timeout
	quit(1 if failed else 0)
