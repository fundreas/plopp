extends "res://tests/test_base.gd"
## The tutorial (PLAN.md phase 5): when it starts, each step going on only when its
## action is done, nothing to lose, skipping, the mouse "Weiter" path, and the
## whole tutorial with real touch events.

const TUTORIAL_SCENE := "res://scenes/tutorial.tscn"
const IDLE_WORD := "Zwei Daumen an einen reifen Pickel"


func run_tests() -> void:
	await _test_steps_need_their_action()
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


## Moves the gripped thumbs to `left`/`right` px of travel in the step's direction.
func _tutorial_thumbs(
	tutorial: Tutorial, points: Array[Vector2], left: float, right: float
) -> void:
	var pimple := tutorial.pimple
	var way := 1.0 if pimple.current_motion() == Balancing.Motion.SQUEEZE else -1.0
	tutorial.game.handle_drag(0, points[0] + Vector2(way * left, 0))
	tutorial.game.handle_drag(1, points[1] - Vector2(way * right, 0))


## Works the due step of the tutorial pimple: into green, held, back.
func _tutorial_step(tutorial: Tutorial, points: Array[Vector2]) -> void:
	var travel := _step_travel(tutorial.pimple)
	_tutorial_thumbs(tutorial, points, travel.x, travel.y)
	tutorial.advance(HOLD)
	if is_instance_valid(tutorial.pimple) and tutorial.pimple.state == Pimple.State.PRESSING:
		_tutorial_thumbs(tutorial, points, 0.0, 0.0)
		tutorial.advance(FRAME)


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
	_check(game.practice, "the real Game in practice mode")
	_check(tutorial.get_node("%SkipButton").visible, "Überspringen from the start")
	var stages: Array[Pimple.State] = []
	for one in game.active_pimples():
		stages.append(one.state)
	_check_eq(
		stages,
		[Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE],
		"three stages side by side"
	)
	_check(not _next_visible(tutorial), "ripeness: no Weiter before it ripened")
	var unripe: Pimple = game.active_pimples()[0]
	_run(tutorial, 1.5)
	_check_eq(unripe.state, Pimple.State.UNRIPE, "ripeness: still unripe at first")
	_run(tutorial, Tutorial.RIPEN_AFTER + _balancing.unripe_time_max)
	_check_eq(unripe.state, Pimple.State.RIPE, "ripeness: it ripened in front of the eyes")
	_check(tutorial.text().contains("Nur reife Pickel gehen auf."), "ripeness: text")
	_check(_next_visible(tutorial), "ripeness: Weiter once it is ripe")
	_run(tutorial, 20.0)
	_check_eq(game.active_pimples().size(), 3, "ripeness: nothing bursts")
	tutorial.next()

	_check_eq(tutorial.step, Tutorial.Step.GRIP, "then grip")
	_check(not _next_visible(tutorial), "grip: no Weiter on a phone")
	_check(tutorial.pimple.targets_left > 0.0, "grip: target circles")
	_check_eq(tutorial.text(), "Leg beide Daumen links und rechts neben den Pickel.", "grip text")
	_run(tutorial, 30.0)
	_check_eq(tutorial.step, Tutorial.Step.GRIP, "grip: waits for the thumbs")
	game.handle_touch(0, true, tutorial.pimple.global_position)
	_run(tutorial, 1.0)
	_check_eq(tutorial.step, Tutorial.Step.GRIP, "grip: one finger is not enough")
	game.handle_touch(0, false, tutorial.pimple.global_position)
	var points := _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "gripped: on to the squeeze pimple")
	_check_eq(tutorial.pimple.targets_left, 0.0, "gripped: target circles gone")

	var pimple := tutorial.pimple
	_check_eq(pimple.kind, Pimple.Kind.SQUEEZE, "squeeze: a squeeze pimple")
	_check(game.gripped() == pimple, "squeeze: the grip goes on")
	_check(tutorial.text().begins_with("Die Leiste sagt"), "squeeze: the bar explained")
	_check_eq(pimple.current_thumb(), Pimple.Thumb.LEFT, "squeeze: one thumb first")
	_tutorial_thumbs(tutorial, points, 60.0, 0.0)
	tutorial.advance(HOLD)
	_check_eq(tutorial.text(), Tutorial.RETURN_TEXT, "squeeze: Zurück!")
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "squeeze: one step is not the end")
	_tutorial_thumbs(tutorial, points, 0.0, 0.0)
	tutorial.advance(FRAME)
	_check_eq(tutorial.text(), Tutorial.SQUEEZE_BOTH_TEXT, "squeeze: Beide!")
	_tutorial_lift(tutorial, points)
	tutorial.advance(FRAME)
	_check_eq(tutorial.text(), Tutorial.REGRIP_TEXT, "squeeze: lifted, grip again")
	points = _tutorial_grip(tutorial)
	_tutorial_step(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.PULL, "popped: on to the pull pimple")
	_tutorial_lift(tutorial, points)

	pimple = tutorial.pimple
	_check_eq(pimple.kind, Pimple.Kind.PULL, "pull: a pull pimple")
	_check_eq(tutorial.text(), "Flache lila Pickel ziehst du auseinander.", "pull text")
	points = _tutorial_grip(tutorial)
	_check(game.gripped() == pimple, "pull: gripped")
	_tutorial_step(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.PULL, "pull: one step is not the end")
	_tutorial_step(tutorial, points)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "pulled out: on to mistakes")
	_tutorial_lift(tutorial, points)

	pimple = tutorial.pimple
	_check_eq(pimple.steps_total(), 3, "mistakes: three steps")
	var events := _record(pimple)
	points = _tutorial_grip(tutorial)
	_tutorial_thumbs(tutorial, points, 95.0, 0.0)
	tutorial.advance(FRAME)
	_check_eq(pimple.mistakes, 1, "mistakes: one made")
	_check_eq(tutorial.text(), Tutorial.MISTAKE_TEXT, "mistakes: three of them crush it")
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "mistakes: a mistake is not the end")
	_tutorial_thumbs(tutorial, points, 0.0, 0.0)
	_tutorial_thumbs(tutorial, points, 0.0, 50.0)
	_tutorial_thumbs(tutorial, points, 0.0, 0.0)
	_check_eq(pimple.mistakes, 2, "mistakes: a wrong thumb")
	_tutorial_thumbs(tutorial, points, 95.0, 0.0)
	tutorial.advance(FRAME)
	_check_eq(events.back(), "crushed", "mistakes: the third crushes it")
	_check_eq(tutorial.step, Tutorial.Step.BLACKHEAD, "crushed: on to the blackhead")
	_tutorial_lift(tutorial, points)

	pimple = tutorial.pimple
	_check_eq(pimple.kind, Pimple.Kind.BLACKHEAD, "a blackhead")
	var pos := pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_touch(0, false, pos)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.BLACKHEAD, "blackhead: a tap is not a swipe")
	_swipe(game, pimple)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SORE, "swiped: on to the sore spot")

	_check(game.sore_spot_at(tutorial.pimple.global_position) != null, "sore: a sore spot")
	_check(_next_visible(tutorial), "sore: Weiter (nothing to do)")
	_run(tutorial, 30.0)
	_check(game.sore_spot_at(tutorial.pimple.global_position) != null, "sore: never heals here")
	tutorial.next()
	_check_eq(tutorial.step, Tutorial.Step.DONE, "then the end")
	_check(tutorial.text().ends_with("Los geht's!"), "end text")
	_check_eq(tutorial.get_node("%NextButton").text, "Los geht's!", "end button")
	_check(_next_visible(tutorial), "end: button shows")
	tutorial.free()


## Mistakes, crushing, a burst and the sore spot cost nothing; no clock, no end.
func _test_nothing_to_lose() -> void:
	GameState.uses_mouse = false
	var tutorial := await _new_tutorial()
	var game := tutorial.game
	var hud: Control = game.get_node("%Hud")
	_check(not hud.visible, "no HUD (time, points, Aua meter)")
	_check(not _bar(game).is_idle() or _bar(game).visible, "the bar is there")
	var time := game.time_left
	_run(tutorial, 5.0)
	_check_eq(game.time_left, time, "no clock")
	tutorial.next()
	var points := _tutorial_grip(tutorial)
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "gripped")
	for i in 2:
		_tutorial_thumbs(tutorial, points, 95.0, 95.0)
		_tutorial_thumbs(tutorial, points, 0.0, 0.0)
	_check_eq(tutorial.pimple.mistakes, 2, "two mistakes made")
	_check_eq([game.aua, game.score], [0.0, 0], "mistakes: no Aua, no points")
	_tutorial_thumbs(tutorial, points, 95.0, 0.0)
	tutorial.advance(FRAME)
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
	_check_eq(tutorial.ghost(), Tutorial.Ghost.STEP, "gripped: ghost thumbs show the step")
	_tutorial_thumbs(tutorial, points, 60.0, 0.0)
	tutorial.advance(HOLD)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.RETURN, "after a step: ghost thumbs go back")
	_tutorial_lift(tutorial, points)
	tutorial.advance(FRAME)
	_check_eq(tutorial.ghost(), Tutorial.Ghost.GRIP, "lifted: ghost thumbs show the grip again")
	while tutorial.step != Tutorial.Step.BLACKHEAD:
		tutorial.next()
	_check_eq(tutorial.ghost(), Tutorial.Ghost.SWIPE, "blackhead: a ghost finger swipes")
	tutorial.next()
	_check_eq(tutorial.ghost(), Tutorial.Ghost.NONE, "sore: no ghost")
	tutorial.free()


## With the mouse the thumb steps cannot be done: every step shows "Weiter".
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
	# Every text fits the panel (two lines) and stays above the bar.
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
				Tutorial.RETURN_TEXT,
				Tutorial.SQUEEZE_BOTH_TEXT,
				Tutorial.PULL_STEP_TEXT,
				Tutorial.PULL_BOTH_TEXT,
				Tutorial.MISTAKE_TEXT,
			]
		)
	)
	for text in texts:
		label.text = text
		var lines := label.get_line_count()
		_check(lines <= 2, "'%s' on at most two lines (%d)" % [text.replace("\n", " "), lines])
		var height := panel.get_combined_minimum_size().y
		_check(
			panel.position.y + height <= ThumbBar.TOP,
			"'%s' stays above the bar (%.0f)" % [text.replace("\n", " "), height]
		)
	_check_eq(steps.size(), 8, "eight steps")
	_check_eq(steps.back(), Tutorial.Step.DONE, "Weiter goes through to the end")
	GameState.uses_mouse = false
	tutorial.advance(FRAME)
	_check(_next_visible(tutorial), "end: button for touch too")
	tutorial.free()


## First "Spielen" opens the tutorial, later ones the level select; "So geht's" always.
func _test_start_and_menu() -> void:
	reset_save()
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	_check(await _wait_for_scene("MainMenu"), "menu")
	var how_to: Button = _scene_node("%HowToButton")
	_check(how_to.text == "So geht's", "menu has So geht's")
	_check(how_to.size.y >= 96.0, "So geht's is big enough to tap")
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
	await _tap_button("%SkipButton")
	_check(await _wait_for_scene("LevelSelect"), "Überspringen in the middle: level select")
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

	# Grip, then the squeeze pimple: left, back, both.
	var points := _routed_points(tutorial)
	await _send_touch(0, true, points[0])
	await _send_touch(1, true, points[1])
	tutorial.advance(FRAME)
	_check_eq(tutorial.step, Tutorial.Step.SQUEEZE, "routed: gripped")
	await _routed_steps(tutorial, points, 2)
	_check_eq(tutorial.step, Tutorial.Step.PULL, "routed: squeeze pimple popped")
	await _routed_lift(points)

	points = _routed_points(tutorial)
	await _send_touch(1, true, points[1])
	await _send_touch(0, true, points[0])
	await _routed_steps(tutorial, points, 2)
	_check_eq(tutorial.step, Tutorial.Step.MISTAKES, "routed: pull pimple popped")
	await _routed_lift(points)

	points = _routed_points(tutorial)
	await _send_touch(0, true, points[0])
	await _send_touch(1, true, points[1])
	# One too hard, then the three steps.
	var way := 1.0
	await _send_drag(0, points[0] + Vector2(way * 95.0, 0), Vector2(95, 0))
	await _send_drag(0, points[0], Vector2(-95, 0))
	_check_eq(tutorial.pimple.mistakes, 1, "routed: a mistake")
	await _routed_steps(tutorial, points, 3)
	_check_eq(tutorial.step, Tutorial.Step.BLACKHEAD, "routed: mistakes step done")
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


## Works `count` steps of the tutorial pimple with real drags.
func _routed_steps(tutorial: Tutorial, points: Array[Vector2], count: int) -> void:
	for n in count:
		var pimple := tutorial.pimple
		var way := 1.0 if pimple.current_motion() == Balancing.Motion.SQUEEZE else -1.0
		var travel := _step_travel(pimple)
		var left := points[0] + Vector2(way * travel.x, 0)
		var right := points[1] - Vector2(way * travel.y, 0)
		await _send_drag(0, left, left - points[0])
		await _send_drag(1, right, right - points[1])
		tutorial.advance(HOLD)
		if not is_instance_valid(pimple) or pimple.state != Pimple.State.PRESSING:
			return
		await _send_drag(0, points[0], points[0] - left)
		await _send_drag(1, points[1], points[1] - right)
		tutorial.advance(FRAME)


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
	_check_eq(clicks, 7, "mouse: seven clicks on Weiter to the end")
	await _click_button("%NextButton")
	_check(await _wait_for_scene("LevelSelect"), "mouse: Los geht's opens the level select")
	_check(SaveManager.tutorial_seen(), "mouse: tutorial seen")
	GameState.uses_mouse = false
	reset_save()
