extends Node
## Headless logic and flow checks without a test framework, started by
## tests/run_tests.gd. Runs the suites below in order and adds up their checks.
## User arguments pick suites by file name, e.g. `-- test_pimples.gd` (default: all).

const SUITES: Array[String] = [
	"res://tests/test_pimples.gd",
	"res://tests/test_game.gd",
	"res://tests/test_thumbs.gd",
	"res://tests/test_flow.gd",
	"res://tests/test_tutorial.gd",
	"res://tests/test_install.gd",
	"res://tests/test_grip_sound.gd",
	"res://tests/test_intro.gd",
]
const BASE := preload("res://tests/test_base.gd")


## Runs all checks and returns the number of failed ones.
func run() -> int:
	await get_tree().process_frame
	# Never touch the real save file: redirect SaveManager before its first access.
	var real_save := _file_state(SaveManager.DEFAULT_PATH)
	SaveManager.save_path = BASE.TEST_SAVE_PATH
	SaveManager.reload()

	var checks := 0
	var failed := 0
	var picked := OS.get_cmdline_user_args()
	for path in SUITES:
		if not picked.is_empty() and not picked.has(path.get_file()):
			continue
		var suite: BASE = load(path).new()
		add_child(suite)
		suite.reset_save()
		await suite.run_tests()
		suite.reset_save()
		checks += suite.checks
		failed += suite.failures.size()
		print("%s: %d checks, %d failed" % [path.get_file(), suite.checks, suite.failures.size()])
		suite.free()

	SaveManager.save_path = SaveManager.DEFAULT_PATH
	SaveManager.reload()
	# Playing streams would be reported as leaks at exit.
	# (the audio thread needs a moment of real time to let go of them).
	SoundManager.stop_all()
	await get_tree().create_timer(0.3, true, false, true).timeout
	checks += 1
	if _file_state(SaveManager.DEFAULT_PATH) != real_save:
		failed += 1
		printerr("FAIL: the real save file was touched")
	print("%d checks, %d failed" % [checks, failed])
	return failed


## Whether a file exists and when it was last changed.
static func _file_state(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return [false]
	return [true, FileAccess.get_modified_time(path)]
