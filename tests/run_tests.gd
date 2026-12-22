extends SceneTree
## Starts the headless checks (run by tools/checks.sh):
##   godot --headless --path . --script res://tests/run_tests.gd
## Exits with code 1 if a check fails.
##
## The suite is loaded only after the first frame: a --script main loop is compiled
## before the autoloads exist, and game scripts that use GameState would not compile.

const SUITE := "res://tests/test_suite.gd"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var suite: Node = load(SUITE).new()
	root.add_child(suite)
	var failed: int = await suite.run()
	suite.queue_free()
	await process_frame
	quit(1 if failed > 0 else 0)
