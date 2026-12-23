extends SceneTree
## Screenshots of the intro's five cards (INTRO_PLAN.md 3.5), each at two moments of its
## animation, saved at 720 x 1280:
##
##   godot --path . --display-driver wayland --rendering-driver opengl3 --resolution 720x1280 \
##       --script tools/intro_screenshots.gd -- reports/intro
##
## (portrait Weston, see CLAUDE.md). Writes <prefix>_card<N>.png and <prefix>_card<N>_b.png
## (a second moment of the animation), and two shots of the whole intro scene:
## <prefix>_play.png (card 1 waiting for the tap) and <prefix>_buttons.png (replay and next
## after the memo). The cards are drawn on their own, so no memo plays; `talking` makes
## card 2 move its mouth as it does while the memo plays. A second argument picks one card.

## Card number, seconds into the card, talking, file suffix.
const SHOTS: Array = [
	[1, 0.35, false, ""],
	[1, 0.9, false, "_b"],
	[2, 1.6, true, ""],
	[2, 3.4, true, "_b"],
	[3, 0.3, false, ""],
	[3, 1.45, false, "_b"],
	[4, 0.52, false, ""],
	[4, 0.566, false, "_b"],
	[5, 0.5, false, ""],
	[5, 2.2, false, "_b"],
]
const STEP := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var prefix: String = args[0] if not args.is_empty() else "reports/intro"
	# Loaded after the first frame: the intro's scripts name autoloads.
	var cards: Array = load("res://scripts/intro.gd").CARDS
	var only := int(args[1]) if args.size() > 1 else 0
	for shot: Array in SHOTS:
		var number: int = shot[0]
		if only > 0 and number != only:
			continue
		var card: Control = (cards[number - 1] as GDScript).new()
		root.add_child(card)
		card.talking = shot[2]
		var left: float = shot[1]
		while left > 0.0:
			card.advance(minf(STEP, left))
			left -= STEP
		await _save("%s_card%d%s.png" % [prefix, number, shot[3]])
		card.free()
	if only == 0:
		await _shoot_intro(prefix)
	# Nothing may still play when the engine shuts down.
	root.get_node("SoundManager").call("stop_all")
	await create_timer(0.3, true, false, true).timeout
	quit()


func _shoot_intro(prefix: String) -> void:
	var intro: Control = load("res://scenes/intro.tscn").instantiate()
	root.add_child(intro)
	intro.set_process(false)
	intro.call("start", true)
	intro.call("advance", 0.6)
	await _save(prefix + "_play.png")
	# Without sound the card stays a moment, then the buttons pop in.
	var sounds := root.get_node("SoundManager")
	sounds.set("effects_on", false)
	intro.call("start", false)
	intro.call("advance", 3.0)
	await _save(prefix + "_buttons.png")
	sounds.set("effects_on", true)
	intro.free()


func _save(path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(720, 1280, Image.INTERPOLATE_LANCZOS)
	image.save_png(path)
	print("saved ", path)
