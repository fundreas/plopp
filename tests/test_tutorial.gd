extends "res://tests/test_base.gd"
## The tutorial (PLAN.md phases 5 and 6): when it starts, each step going on only
## when its action is done (step 5 only after the lopsided and the too hard
## reaction were both seen), nothing to lose, the ghost thumbs, skipping, the mouse
## "Weiter" path, and the whole tutorial with real touch events.

const TUTORIAL_SCENE := "res://scenes/tutorial.tscn"


func run_tests() -> void:
	await _test_steps_need_their_action()
	await _test_mistakes_step()
	await _test_nothing_to_lose()
	await _test_ghosts()
	await _test_mouse_next()
	await _test_start_and_menu()
	await _test_skip()
	await _test_routed_whole_tutorial()
	await _test_mouse_whole_tutorial()


## A tutorial in the tree, its clock stopped (tests drive it with advance()).
func _new_tutorial() -> Tutorial:
	var tutorial: Tutorial = load(TUTORIAL_SCENE).instantiate()
	get_tree().root.add_child(tutorial)
	tutorial.set_process(false)
	await get_tree().process_frame
	return tutorial


func _run(tutorial: Tutorial, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		tutorial.advance(FRAME)


## Thumbs 0 and 1 on the tutorial pimple's grip points (whole pixels).
func _tutorial_grip(tutorial: Tutorial) -> Array[Vector2]:
	var points := tutorial.grip_points()
	for i in 2:
		points[i] = points[i].round()
		tutorial.game.handle_touch(i, true, points[i])
	return points


## Moves the gripped thumbs so the sides get `left` and `right` pressure.
func _tutorial_press(tutorial: Tutorial, points: Array[Vector2], left: float, right: float) -> void:
	var pimple := tutorial.pimple
	var way := 1.0 if pimple.current_motion() == Balancing.Motion.SQUEEZE else -1.0
	var travel_left := _travel_for(pimple, left, maxf(pimple.lead, 0.0))
	var travel_right := _travel_for(pimple, right, maxf(-pimple.lead, 0.0))
	tutorial.game.handle_drag(0, points[0] + Vector2(way * travel_left, 0))
	tutorial.game.handle_drag(1, points[1] - Vector2(way * travel_right, 0))


## Works the tutorial pimple calmly (the thin side catching up first) until it
## pops or the step changes.
func _tutorial_work(tutorial: Tutorial, points: Array[Vector2], seconds: float = 10.0) -> void:
	var step := tutorial.step
	var pimple := tutorial.pimple
	var time := 0.0
	while tutorial.step == step and pimple == tutorial.pimple and time < seconds:
		var want := _calm_aim(pimple)
		_tutorial_press(tutorial, points, want, want)
		tutorial.advance(FRAME)
		time += FRAME


func _tutorial_lift(tutorial: Tutorial, points: Array[Vector2]) -> void:
	tutorial.game.handle_touch(1, false, points[1])
	tutorial.game.handle_touch(0, false, points[0])


func _next_visible(tutorial: Tutorial) -> bool:
	return tutorial.get_node("%NextButton").visible


## Every step goes on only when its action is done (touch player).
func _test_steps_need_their_action() -> void:
	GameState.uses_mouse = false
	var tutorial := await _new_tutorial()
	var game := tutorial.game
	_check_eq(tutorial.step, Tutorial.Step.RIPENESS, "starts with ripeness")
	_check_eq(tutorial.text(), Tutorial.RIPENESS_FIRST, "ripeness: first text")
	_run(tutorial, 1.0)
	_check(not _next_visible(tutorial), "ripeness: no Weiter before it ripened")
	_run(tutorial, Tutorial.RIPEN_AFTER + _balancing.unripe_time_max)
	_check(_next_visible(tutorial), "ripeness: Weiter once it ripened")
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.RIPENESS], "ripeness: text")
	tutorial.next()

	_check_eq(tutorial.step, Tutorial.Step.GRIP, "grip step")
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.GRIP], "grip text")
	_check(tutorial.pimple.targets_left > 0.0, "grip: target circles")
	game.handle_touch(0, true, tutorial.pimple.global_position)
	_run(tutorial, 30.0)
	_check_eq(tutorial.step, Tutorial.Step.GRIP, "grip: one finger is not enough (30 s)")
	game.handle_touch(0, false, tutorial.pimple.global_position)
	var points := _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "gripped: squeeze step")
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.SQUEEZE], "squeeze text")
	_check_eq(tutorial.pimple.lead, 0.0, "squeeze: an evenly grown one")
	# Some work, then lifting: "again", and it goes on where it was.
	_tutorial_press(tutorial, points, 0.3, 0.3)
	_run(tutorial, 0.5)
	_tutorial_lift(tutorial, points)
	tutorial.advance(FRAME)
	_check_eq(tutorial.text(), Tutorial.REGRIP_TEXT, "lifted: grip again")
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "lifted: same step")
	points = _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.SQUEEZE], "gripped again: squeeze text")
	_tutorial_work(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.UNEVEN, "popped: uneven step")
	_tutorial_lift(tutorial, points)

	# The uneven one: an egg; catching up makes it round, then both.
	var pimple := tutorial.pimple
	_check_eq(pimple.lead, Tutorial.UNEVEN_LEAD, "uneven: the left side is ahead")
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.UNEVEN], "uneven text")
	points = _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check(pimple.lopsided, "uneven: lopsided when gripped")
	_tutorial_press(tutorial, points, Tutorial.UNEVEN_LEAD, Tutorial.UNEVEN_LEAD)
	_run(tutorial, 0.5)
	_check(not pimple.lopsided, "the other side caught up: round")
	_check_eq(tutorial.text(), Tutorial.ROUND_TEXT, "round: both now")
	_check_eq(tutorial.step, Tutorial.Step.UNEVEN, "still the uneven step")
	_tutorial_work(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "popped: mistakes step")
	_tutorial_lift(tutorial, points)
	while tutorial.step != Tutorial.Step.PULL:
		tutorial.next()

	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.PULL], "pull text")
	_check_eq(tutorial.pimple.kind, Pimple.Kind.PULL, "a pull pimple")
	points = _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_tutorial_work(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.BLACKHEAD, "pull popped: blackhead step")
	_tutorial_lift(tutorial, points)

	var pos := tutorial.pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_touch(0, false, pos)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.BLACKHEAD, "a tap is not a swipe")
	_swipe(game, tutorial.pimple)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SORE, "swiped: sore spot step")
	_check(tutorial.pimple.is_sore(), "a sore spot")
	_run(tutorial, 20.0)
	_check(tutorial.pimple.is_sore(), "it never heals here")
	_check(_next_visible(tutorial), "sore: Weiter")
	tutorial.next()
	_check_eq(tutorial.step, Tutorial.Step.DONE, "last step")
	_check_eq(tutorial.pimple.kind, Pimple.Kind.DEEP, "the end shows a deep one")
	var next_button: IconButton = tutorial.get_node("%NextButton")
	_check(next_button.visible and next_button.kind == IconButton.Kind.NEXT, "end: the arrow")
	tutorial.free()


## Step 5 goes on only after the lopsided and then the too hard reaction were seen
## (and a moment to read "Rot heißt: Es tut weh."); working well, a pop or a crush
## do not end it.
func _test_mistakes_step() -> void:
	GameState.uses_mouse = false
	var tutorial := await _new_tutorial()
	while tutorial.step != Tutorial.Step.MISTAKES:
		tutorial.next()
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.MISTAKES], "mistakes: lopsided first")
	var points := _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	# Working well does not end it: it barely gives before both were seen.
	var first := tutorial.pimple
	_tutorial_work(tutorial, points, 5.0)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "working well does not end it")
	_check(tutorial.pimple == first, "the same pimple")
	_check(
		first.progress <= Tutorial.MISTAKES_HOLD + 0.001, "it barely gives (%.2f)" % first.progress
	)
	_tutorial_press(tutorial, points, 0.0, 0.0)
	_run(tutorial, 3.0)
	# Too hard first does not count: the text asks for lopsided.
	_tutorial_press(tutorial, points, 0.7, 0.7)
	_run(tutorial, 1.0)
	_check_eq(tutorial.seen_too_hard, 0.0, "too hard before lopsided: not counted yet")
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.MISTAKES], "still asks for lopsided")
	_tutorial_press(tutorial, points, 0.0, 0.0)
	_run(tutorial, 0.5)
	# Lopsided: one thumb.
	_tutorial_press(tutorial, points, 0.38, 0.0)
	_run(tutorial, Tutorial.SEE_TIME * 0.5)
	_check_eq(tutorial.text(), Tutorial.TEXTS[Tutorial.Step.MISTAKES], "briefly: not yet")
	_run(tutorial, Tutorial.SEE_TIME * 0.6)
	_check_eq(tutorial.text(), Tutorial.TOO_HARD_TEXT, "lopsided seen: now too hard")
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "lopsided alone does not end it")
	_tutorial_press(tutorial, points, 0.0, 0.0)
	_run(tutorial, 3.0)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "waits for too hard")
	# Too hard: both thumbs fast and far.
	var pimple := tutorial.pimple
	_tutorial_press(tutorial, points, pimple.progress + 0.7, pimple.progress + 0.7)
	_run(tutorial, Tutorial.SEE_TIME + 0.1)
	_check_eq(tutorial.text(), Tutorial.RED_TEXT, "both seen: Rot heißt: Es tut weh.")
	_tutorial_press(tutorial, points, 0.0, 0.0)
	_run(tutorial, Tutorial.MISTAKES_AFTER - 0.3)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "a moment to read")
	_run(tutorial, 0.4)
	_check_eq(tutorial.step, Tutorial.Step.PULL, "then the pull step")
	_tutorial_lift(tutorial, points)
	tutorial.free()


func _test_nothing_to_lose() -> void:
	GameState.uses_mouse = false
	var tutorial := await _new_tutorial()
	var game := tutorial.game
	var hud: Control = game.get_node("%Hud")
	_check(not hud.visible, "no HUD (time, points, Aua meter)")
	_check(game.find_child("ThumbBar", true, false) == null, "no bar")
	var pause_button: Button = game.get_node("%PauseButton")
	var pause_menu: PauseMenu = game.get_node("%PauseMenu")
	_check(pause_button.visible, "a pause button while practising")
	var home: IconButton = tutorial.get_node("%HomeButton")
	_check_eq(home.kind, IconButton.Kind.HOME, "the house instead of Überspringen")
	for button: Button in [home, pause_button, tutorial.get_node("%NextButton")]:
		var button_size := button.get_global_rect().size
		_check(minf(button_size.x, button_size.y) >= 96.0, "%s: big enough" % button.name)
	game.pause()
	_check(pause_menu.visible and game.get_tree().paused, "the tutorial pauses too")
	_check(SoundManager.quiet, "and is silent meanwhile")
	pause_menu.close()
	_check(not pause_menu.visible and not game.get_tree().paused, "and goes on")
	SoundManager.set_away(true)
	_check(pause_menu.visible and game.get_tree().paused, "leaving the page pauses it")
	SoundManager.set_away(false)
	pause_menu.close()
	var time := game.time_left
	_run(tutorial, 5.0)
	_check_eq(game.time_left, time, "no clock")
	tutorial.next()
	var points := _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "gripped")
	_tutorial_press(tutorial, points, 1.0, 0.0)
	_run(tutorial, 0.5)
	_check(tutorial.pimple.irritation > 0.2, "irritated")
	_check_eq([game.aua, game.score], [0.0, 0], "irritation: no Aua, no points")
	_run(tutorial, 5.0)
	_check_eq([game.aua, game.score], [0.0, 0], "crushed: no Aua, no points")
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "crushed in the squeeze step: same step")
	_check(
		tutorial.pimple != null and tutorial.pimple.state == Pimple.State.RIPE,
		"crushed: a fresh pimple"
	)
	_check(game.sore_spot_at(tutorial.pimple.global_position) == null, "no sore spot under it")
	_check(not _effect_texts(game).has("Zerquetscht! -50"), "no points in the texts")
	_tutorial_lift(tutorial, points)
	while tutorial.step != Tutorial.Step.SORE:
		tutorial.next()
	game.score = 0
	var spot := tutorial.pimple
	var character: Character = game.get_node("%Character")
	game.handle_touch(3, true, spot.global_position)
	_check(_effect_texts(game).has("AUAAA!"), "sore: he screams")
	_check_eq(character.shown_mood(), Character.Mood.CRY, "sore: he cries")
	_check_eq([game.aua, game.score], [0.0, 0], "sore: no Aua, no points")
	game.handle_touch(3, false, spot.global_position)
	_run(tutorial, 200.0)
	_check(not game.ended, "the tutorial never ends by itself")
	tutorial.free()


func _test_ghosts() -> void:
	GameState.uses_mouse = false
	var tutorial := await _new_tutorial()
	_check_eq(tutorial.ghost(), Tutorial.Ghost.NONE, "ripeness: no ghost thumbs")
	tutorial.next()
	_check_eq(tutorial.ghost(), Tutorial.Ghost.GRIP, "grip: ghost thumbs show the grip")
	var points := _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.PUSH, "gripped: both thumbs slowly")
	_tutorial_lift(tutorial, points)
	tutorial.advance(FRAME)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.GRIP, "lifted: the grip again")
	tutorial.next()
	_check_eq(tutorial.step, Tutorial.Step.UNEVEN, "uneven step")
	points = _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.CATCH_UP, "uneven: the thin side first")
	_tutorial_press(tutorial, points, 0.45, 0.45)
	_run(tutorial, 0.3)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.PUSH, "round: both")
	_tutorial_lift(tutorial, points)
	tutorial.next()
	points = _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.ONE_SIDE, "mistakes: one thumb")
	_tutorial_press(tutorial, points, 0.38, 0.0)
	_run(tutorial, Tutorial.SEE_TIME + 0.1)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.HARD, "then both fast")
	_tutorial_press(tutorial, points, 0.75, 0.75)
	_run(tutorial, Tutorial.SEE_TIME + 0.1)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.NONE, "both seen: no ghost")
	_tutorial_lift(tutorial, points)
	while tutorial.step != Tutorial.Step.BLACKHEAD:
		tutorial.next()
	_check_eq(tutorial.ghost(), Tutorial.Ghost.SWIPE, "blackhead: a ghost finger swipes")
	tutorial.next()
	_check_eq(tutorial.ghost(), Tutorial.Ghost.NONE, "sore: no ghost")
	tutorial.free()


## With the mouse the pimples cannot be worked: every step shows "Weiter".
func _test_mouse_next() -> void:
	GameState.uses_mouse = true
	var tutorial := await _new_tutorial()
	tutorial.advance(FRAME)
	var steps: Array[Tutorial.Step] = []
	var shown := true
	for i in Tutorial.Step.size():
		steps.append(tutorial.step)
		if i == 0:
			_run(tutorial, Tutorial.RIPEN_AFTER + _balancing.unripe_time_max)
		shown = shown and _next_visible(tutorial)
		if tutorial.step != Tutorial.Step.DONE:
			tutorial.next()
	_check(shown, "mouse: Weiter on every step")
	# Every text fits the panel (two lines) where the HUD would be.
	var label: Label = tutorial.get_node("%TextLabel")
	var panel: Control = tutorial.get_node("%TextPanel")
	var texts: Array[String] = []
	texts.assign(Tutorial.TEXTS.values())
	(
		texts
		. append_array(
			[
				Tutorial.RIPENESS_FIRST,
				Tutorial.REGRIP_TEXT,
				Tutorial.ROUND_TEXT,
				Tutorial.TOO_HARD_TEXT,
				Tutorial.RED_TEXT,
			]
		)
	)
	var figure_top: float = tutorial.game.get_node("%Character").get_global_rect().position.y
	for text in texts:
		label.text = text
		var lines := label.get_line_count()
		_check(lines <= 2, "'%s' on at most two lines (%d)" % [text.replace("\n", " "), lines])
		var height := panel.get_combined_minimum_size().y
		_check(
			panel.position.y + height <= figure_top,
			"'%s' stays above the figure (%.0f)" % [text.replace("\n", " "), height]
		)
	_check_eq(steps.size(), 9, "nine steps")
	_check_eq(steps.back(), Tutorial.Step.DONE, "Weiter goes through to the end")
	GameState.uses_mouse = false
	tutorial.advance(FRAME)
	_check(_next_visible(tutorial), "end: button for touch too")
	tutorial.free()


## The menu's backdrop: pimples come up, grow and pop; a tap pops one early.
func _test_menu_background() -> void:
	var background: MenuBackground = _scene_node("%Background")
	_check_eq(background.pimple_count(), 3, "at most three pimples in the menu's background")
	var grown := -1
	for index in background.pimple_count():
		if background.pimple_radius(index) >= MenuBackground.TAP_MIN_RADIUS:
			grown = index
	_check_eq(grown, 0, "one is there from the start, the others come later")
	var before := background.pimple_radius(grown)
	for i in 5:
		await get_tree().process_frame
	_check(background.pimple_radius(grown) != before, "they grow")
	_check(not background.pop_at(Vector2(-500.0, -500.0)), "a tap beside them pops nothing")
	_check(background.pop_at(background.pimple_center(grown)), "a tap on one pops it")
	_check_eq(background.pops, 1, "one pop counted")
	# Left alone they pop by themselves and new ones come: none grows for ever.
	for step in 400:
		background._process(0.05)
	_check_eq(background.pops, 1, "popping by itself is no tap")
	var biggest := 0.0
	for step in 400:
		background._process(0.05)
		for index in background.pimple_count():
			biggest = maxf(biggest, background.pimple_radius(index))
	_check(biggest > 0.0 and biggest <= MenuBackground.RADIUS.y, "new ones keep coming")
	_check_eq(get_tree().current_scene.name, &"MainMenu", "and the menu stays")


func _test_start_and_menu() -> void:
	reset_save()
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	_check(await _wait_for_scene("MainMenu"), "menu")
	var how_to: DancingButton = _scene_node("%HowToButton")
	var play: DancingButton = _scene_node("%PlayButton")
	_check_eq([play.label, how_to.label], ["Play", "Tutorial"], "menu has Play and Tutorial")
	_check_eq(
		[play.symbol, how_to.symbol],
		[DancingButton.Symbol.PLAY, DancingButton.Symbol.HELP],
		"each with its symbol"
	)
	_check(how_to.size.y >= 96.0, "Tutorial is big enough to tap")
	await _test_menu_background()
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("Tutorial"), "fresh save: Spielen opens the tutorial")
	_check(not SaveManager.tutorial_seen(), "only opening it does not count as seen")
	SaveManager.set_tutorial_seen()
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "back in the menu")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("LevelSelect"), "seen: Spielen opens the level select")
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "menu again")
	await _tap_button("%HowToButton")
	_check(await _wait_for_scene("Tutorial"), "So geht's opens the tutorial")
	reset_save()
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "menu once more")
	await _click_button("%HowToButton")
	_check(await _wait_for_scene("Tutorial"), "So geht's with the mouse")
	GameState.uses_mouse = false
	reset_save()


func _test_skip() -> void:
	reset_save()
	GameState.show_tutorial()
	_check(await _wait_for_scene("Tutorial"), "tutorial shown")
	var tutorial := get_tree().current_scene as Tutorial
	tutorial.set_process(false)
	for i in 3:
		tutorial.next()
	await _tap_button("%HomeButton")
	_check(await _wait_for_scene("MainMenu"), "the house in the middle: the menu")
	_check(SaveManager.tutorial_seen(), "skipped: seen")
	SaveManager.reload()
	_check(SaveManager.tutorial_seen(), "skipped: seen in the file")
	reset_save()


## The whole tutorial with real touch events, as on the phone.
func _test_routed_whole_tutorial() -> void:
	reset_save()
	GameState.uses_mouse = false
	GameState.show_tutorial()
	_check(await _wait_for_scene("Tutorial"), "routed: tutorial shown")
	var tutorial := get_tree().current_scene as Tutorial
	tutorial.set_process(false)
	_run(tutorial, Tutorial.RIPEN_AFTER + _balancing.unripe_time_max + 0.1)
	await _tap_button("%NextButton")
	_check_eq(tutorial.step, Tutorial.Step.GRIP, "routed: Weiter after ripeness")

	var points := _routed_points(tutorial)
	await _send_touch(0, true, points[0])
	await _send_touch(1, true, points[1])
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "routed: gripped")
	await _routed_work(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.UNEVEN, "routed: squeeze pimple popped")
	await _routed_lift(points)

	points = _routed_points(tutorial)
	await _send_touch(1, true, points[1])
	await _send_touch(0, true, points[0])
	tutorial.advance(FRAME)
	await _routed_work(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "routed: uneven pimple popped")
	await _routed_lift(points)

	points = _routed_points(tutorial)
	await _send_touch(0, true, points[0])
	await _send_touch(1, true, points[1])
	tutorial.advance(FRAME)
	# On purpose: one thumb (lopsided), then both fast and far (too hard).
	await _routed_press(tutorial, points, 0.38, 0.0)
	_run(tutorial, Tutorial.SEE_TIME + 0.2)
	_check_eq(tutorial.text(), Tutorial.TOO_HARD_TEXT, "routed: lopsided seen")
	await _routed_press(tutorial, points, 0.8, 0.8)
	_run(tutorial, Tutorial.SEE_TIME + 0.2)
	_check_eq(tutorial.text(), Tutorial.RED_TEXT, "routed: too hard seen")
	await _routed_press(tutorial, points, 0.0, 0.0)
	_run(tutorial, Tutorial.MISTAKES_AFTER)
	_check_eq(tutorial.step, Tutorial.Step.PULL, "routed: mistakes step done")
	await _routed_lift(points)

	points = _routed_points(tutorial)
	await _send_touch(0, true, points[0])
	await _send_touch(1, true, points[1])
	tutorial.advance(FRAME)
	await _routed_work(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.BLACKHEAD, "routed: pull pimple popped")
	await _routed_lift(points)

	var pos := tutorial.pimple.global_position
	await _send_touch(0, true, pos)
	for step in [40.0, 80.0, 120.0]:
		await _send_drag(0, pos + Vector2(step, 0), Vector2(40, 0))
	await _send_touch(0, false, pos + Vector2(120, 0))
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SORE, "routed: blackhead swiped")

	await _send_touch(2, true, tutorial.pimple.global_position)
	_check(_effect_texts(tutorial.game).has("AUAAA!"), "routed: the sore spot screams")
	await _send_touch(2, false, tutorial.pimple.global_position)
	await _tap_button("%NextButton")
	_check_eq(tutorial.step, Tutorial.Step.DONE, "routed: Weiter after the sore spot")
	await _tap_button("%NextButton")
	_check(await _wait_for_scene("LevelSelect"), "routed: Los geht's opens the level select")
	_check(SaveManager.tutorial_seen(), "routed: tutorial seen")
	reset_save()


func _routed_points(tutorial: Tutorial) -> Array[Vector2]:
	var points := tutorial.grip_points()
	for i in 2:
		points[i] = points[i].round()
	return points


## Real drags of both thumbs to side pressures `left` and `right`.
func _routed_press(tutorial: Tutorial, points: Array[Vector2], left: float, right: float) -> void:
	var pimple := tutorial.pimple
	var way := 1.0 if pimple.current_motion() == Balancing.Motion.SQUEEZE else -1.0
	var to_left := points[0] + Vector2(way * _travel_for(pimple, left, maxf(pimple.lead, 0.0)), 0)
	var to_right := (
		points[1] - Vector2(way * _travel_for(pimple, right, maxf(-pimple.lead, 0.0)), 0)
	)
	await _send_drag(0, to_left, Vector2.ZERO)
	await _send_drag(1, to_right, Vector2.ZERO)


## Works the tutorial pimple calmly with real drags until the step changes.
func _routed_work(tutorial: Tutorial, points: Array[Vector2]) -> void:
	var step := tutorial.step
	var time := 0.0
	while tutorial.step == step and time < 10.0:
		var want := _calm_aim(tutorial.pimple)
		await _routed_press(tutorial, points, want, want)
		for i in 6:
			tutorial.advance(FRAME)
		time += 6 * FRAME


func _routed_lift(points: Array[Vector2]) -> void:
	await _send_touch(1, false, points[1])
	await _send_touch(0, false, points[0])


## The mouse goes through with "Weiter" alone, with real clicks.
func _test_mouse_whole_tutorial() -> void:
	reset_save()
	GameState.show_tutorial()
	_check(await _wait_for_scene("Tutorial"), "mouse: tutorial shown")
	var tutorial := get_tree().current_scene as Tutorial
	tutorial.set_process(false)
	await _send_mouse(true, Vector2(10, 700))
	await _send_mouse(false, Vector2(10, 700))
	tutorial.advance(FRAME)
	var clicks := 0
	while tutorial.step != Tutorial.Step.DONE and clicks < 10:
		_check(_next_visible(tutorial), "mouse: Weiter on step %d" % tutorial.step)
		await _click_button("%NextButton")
		tutorial.advance(FRAME)
		clicks += 1
	_check_eq(clicks, 8, "mouse: eight clicks on Weiter to the end")
	await _click_button("%NextButton")
	_check(await _wait_for_scene("LevelSelect"), "mouse: Los geht's opens the level select")
	_check(SaveManager.tutorial_seen(), "mouse: tutorial seen")
	GameState.uses_mouse = false
	reset_save()
