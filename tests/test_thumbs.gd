extends "res://tests/test_base.gd"
## Input: two thumbs grip a ripe pimple and the game hands each thumb's travel to
## it (phase 6: no bar, the pimple is the display), target circles, the blackhead
## under a thumb, the swipe and the mouse. Fingers go through
## Game.handle_touch/handle_drag, the mouse through Game.handle_mouse_button/motion.


func run_tests() -> void:
	await _test_pairing_limits()
	await _test_pairing_picks_nearest()
	await _test_squeeze_needs_room()
	await _test_left_is_left()
	await _test_travel_along_line()
	await _test_full_pimple()
	await _test_section_switch()
	await _test_lifting_in_game()
	await _test_unripe_in_game()
	await _test_no_bar()
	await _test_zones_below_hud()
	await _test_magnifier()
	await _test_lone_finger_hint()
	await _test_third_finger_ignored()
	await _test_blackhead_under_thumb()
	await _test_swipe_unchanged()
	await _test_mouse()
	await _test_level_end_during_grip()
	await _test_pause_during_grip()


## A quiet game with only `kind` on it, in `stage`, at a whole-pixel position.
func _game_with(kind: Pimple.Kind, stage: Pimple.State = Pimple.State.RIPE) -> Array:
	var game := await _new_game(QUIET)
	var pimple := _only(game, kind, stage)
	return [game, pimple]


## Removes every pimple and floating text and spawns a single `kind` in `stage`.
func _only(game: Game, kind: Pimple.Kind, stage: Pimple.State = Pimple.State.RIPE) -> Pimple:
	for other in game.pimples():
		other.free()
	_clear_texts(game)
	var pimple := game.spawn_pimple(kind)
	_clear_texts(game)
	pimple.set_stage(stage)
	pimple.global_position = pimple.global_position.round()
	return pimple


func _clear_texts(game: Game) -> void:
	for child in game.get_node("%Effects").get_children():
		child.free()


func _test_pairing_limits() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_check_eq(_balancing.grip_max_center_distance, 90.0, "grip: midpoint at most 90 px")
	_check_eq(_balancing.grip_max_center_distance_boss, 120.0, "grip: boss 120 px")
	_check_eq(_balancing.grip_min_finger_distance, 100.0, "grip: fingers 100 px apart")
	var cases := [
		[Pimple.Kind.SQUEEZE, Vector2(0, 90), SPREAD, true, "midpoint 90 px below"],
		[Pimple.Kind.SQUEEZE, Vector2(0, 91), SPREAD, false, "midpoint 91 px below"],
		[Pimple.Kind.SQUEEZE, Vector2(-60, 60), SPREAD, true, "midpoint 85 px diagonal"],
		[Pimple.Kind.BOSS, Vector2(0, 120), SPREAD, true, "boss: midpoint 120 px"],
		[Pimple.Kind.BOSS, Vector2(0, 121), SPREAD, false, "boss: midpoint 121 px"],
		[Pimple.Kind.PULL, Vector2.ZERO, 100.0, true, "pull: fingers 100 px apart"],
		[Pimple.Kind.PULL, Vector2.ZERO, 98.0, false, "pull: fingers 98 px apart"],
	]
	for case in cases:
		pimple = _only(game, case[0])
		_grip(game, pimple, case[2], case[1])
		_check_eq(game.gripped() == pimple, case[3], "grip: %s" % case[4])
		_lift(game, pimple)
	# Moving fingers into place does not grip; a finger going down again does.
	pimple = _only(game, Pimple.Kind.SQUEEZE)
	_grip(game, pimple, SPREAD, Vector2(0, 200))
	game.handle_drag(0, pimple.global_position - Vector2(150, 0))
	game.handle_drag(1, pimple.global_position + Vector2(150, 0))
	_check(game.gripped() == null, "moving fingers into place does not grip")
	game.handle_touch(1, false, pimple.global_position)
	game.handle_touch(1, true, pimple.global_position + Vector2(150, 0))
	_check(game.gripped() == pimple, "a finger going down again grips")
	_lift(game, pimple)
	# Popped pimples and blackheads are never gripped.
	pimple = _only(game, Pimple.Kind.BLACKHEAD)
	_grip(game, pimple)
	_check(game.gripped() == null, "a blackhead is not gripped")
	_lift(game, pimple)
	game.free()


func _test_pairing_picks_nearest() -> void:
	var game := await _new_game(QUIET)
	var near := game.spawn_pimple()
	var far := game.spawn_pimple()
	near.set_stage(Pimple.State.RIPE)
	far.set_stage(Pimple.State.RIPE)
	near.global_position = Vector2(300, 600)
	far.global_position = Vector2(360, 600)
	_grip(game, near, SPREAD, Vector2(20, 0))
	_check(game.gripped() == near, "the pimple nearer the midpoint is gripped")
	_lift(game, near)
	game.free()


func _test_squeeze_needs_room() -> void:
	_check_eq(_balancing.squeeze_min_finger_distance, 240.0, "squeeze: thumbs 240 px apart")
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple, 239.0)
	_check(game.gripped() == null, "squeeze at 239 px: no grip")
	_check_eq(_effect_texts(game), ["Weiter außen ansetzen!"], "squeeze at 239 px: hint")
	_check(pimple.targets_left > 0.0, "too close: target circles show")
	var x := pimple.target_offset
	_check(x * 2.0 >= 240.0, "target circles at least 240 px apart (%.0f)" % (x * 2.0))
	_check_eq(game.aua, 0.0, "too close: no Aua")
	_lift(game, pimple)
	game.advance(Game.TARGET_TIME + 0.05)
	_check_eq(pimple.targets_left, 0.0, "target circles go after 2 s")
	_clear_texts(game)
	_grip(game, pimple, 240.0)
	_check(game.gripped() == pimple, "squeeze at 240 px: grip")
	_check_eq(_effect_texts(game), [], "squeeze at 240 px: no hint")
	_lift(game, pimple)
	# Thumbs on the target circles grip it, and the circles go.
	pimple.targets_left = 2.0
	_grip(game, pimple, pimple.target_offset * 2.0)
	_check(game.gripped() == pimple, "thumbs on the target circles: grip")
	_check_eq(pimple.targets_left, 0.0, "grip: target circles gone")
	_lift(game, pimple)

	pimple = _only(game, Pimple.Kind.PULL)
	_grip(game, pimple, 120.0)
	_check(game.gripped() == pimple, "pull at 120 px: grip")
	_check_eq(pimple.targets_left, 0.0, "pull: no target circles")
	_lift(game, pimple)

	# The deep one needs room for its squeeze section, not for its pull section.
	pimple = _only(game, Pimple.Kind.DEEP)
	_grip(game, pimple, 200.0)
	_check(game.gripped() == null, "deep, squeeze section at 200 px: no grip")
	_check_eq(_effect_texts(game), ["Weiter außen ansetzen!"], "deep: hint")
	_lift(game, pimple)
	pimple.section = 1
	_grip(game, pimple, 200.0)
	_check(game.gripped() == pimple, "deep, pull section at 200 px: grip")
	_lift(game, pimple)
	game.free()


func _test_left_is_left() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var center := pimple.global_position
	# Finger 0 goes down on the right, finger 1 on the left.
	game.handle_touch(0, true, center + Vector2(150, 0))
	game.handle_touch(1, true, center - Vector2(150, 0))
	_check(game.gripped() == pimple, "grip with the fingers the other way round")
	game.handle_drag(1, center - Vector2(150 - 30, 0))
	_check_eq(game.thumb_travel(), Vector2(30, 0), "the finger on the left is the left thumb")
	_check(absf(pimple.pressure_left - 0.5) < 0.001, "left side pressure from the left finger")
	_check_eq(pimple.pressure_right, 0.0, "right side untouched")
	game.handle_drag(1, center - Vector2(150, 0))
	game.handle_drag(0, center + Vector2(150 - 40, 0))
	_check_eq(game.thumb_travel(), Vector2(0, 40), "the finger on the right is the right thumb")
	_check(absf(pimple.pressure_right - 40.0 / 60.0) < 0.001, "right side pressure")
	_lift(game, pimple)
	game.free()


func _test_travel_along_line() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var center := pimple.global_position
	# Thumbs below the pimple on a slant: travel counts along the line to the pimple.
	var left_start := center + Vector2(-150, 80)
	var right_start := center + Vector2(150, 80)
	game.handle_touch(0, true, left_start)
	game.handle_touch(1, true, right_start)
	_check(game.gripped() == pimple, "slanted grip")
	var inward := left_start.direction_to(center)
	game.handle_drag(0, left_start + inward * 40.0)
	_check(is_equal_approx(game.thumb_travel().x, 40.0), "40 px toward the pimple: 40")
	game.handle_drag(0, left_start + inward.orthogonal() * 25.0)
	_check(absf(game.thumb_travel().x) < 0.001, "across the line: no travel")
	game.handle_drag(0, left_start - inward * 20.0)
	_check(is_equal_approx(game.thumb_travel().x, -20.0), "away from it: negative")
	_lift(game, pimple)

	# A pull step counts away from the pimple.
	pimple = _only(game, Pimple.Kind.PULL)
	center = pimple.global_position
	_grip(game, pimple, 160.0)
	game.handle_drag(1, center + Vector2(80 + 50, 0))
	_check_eq(game.thumb_travel(), Vector2(0, 50), "pull: 50 px outward is 50")
	game.handle_drag(1, center + Vector2(80 - 10, 0))
	_check_eq(game.thumb_travel(), Vector2(0, -10), "pull: inward is negative")
	_lift(game, pimple)
	game.free()


## A squeeze and a pull pimple worked through the game until they pop clean.
func _test_full_pimple() -> void:
	var back: LevelData = GameState.levels[1]
	var game := await _new_game(QUIET, back)
	game.level.twitch_interval_max = 0.0
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.PULL]:
		var name: String = Pimple.Kind.keys()[kind]
		var pimple := _only(game, kind)
		var events := _record(pimple)
		_grip(game, pimple, SPREAD if kind == Pimple.Kind.SQUEEZE else 160.0)
		_check_eq(pimple.state, Pimple.State.PRESSING, "%s: gripped" % name)
		var time := 0.0
		while pimple.state == Pimple.State.PRESSING and time < 10.0:
			var want := _calm_aim(pimple)
			_press_to(game, pimple, want, want)
			game.advance(FRAME)
			time += FRAME
		_check_eq(events, ["popped clean"], "%s: worked to a clean pop" % name)
		_check(game.gripped() == null, "%s: grip ends with the pop" % name)
		_lift(game, pimple)
	_check_eq(game.score, 100 + 150, "two clean pops: 100, then 100 x 1.5")
	_check_eq(game.streak, 2, "combo +1 each")
	game.free()


## The deep one switches from squeeze to pull: the travel is measured anew from
## where the thumbs are then, outward.
func _test_section_switch() -> void:
	var made := await _game_with(Pimple.Kind.DEEP)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.lead = 0.0
	var center := pimple.global_position
	_grip(game, pimple)
	var time := 0.0
	while pimple.section == 0 and time < 10.0:
		var want := _calm_aim(pimple)
		_press_to(game, pimple, want, want)
		game.advance(FRAME)
		time += FRAME
	_check_eq(pimple.section, 1, "deep: head out")
	_check_eq(game.thumb_travel(), Vector2.ZERO, "pull: travel starts at the thumbs' place")
	_check_eq([pimple.pressure_left, pimple.pressure_right], [0.0, 0.0], "pull: no pressure yet")
	var left := _hand[0]
	game.handle_drag(0, left - Vector2(45, 0))
	_check_eq(game.thumb_travel(), Vector2(45, 0), "pull: outward counts")
	_check(absf(pimple.pressure_left - 0.5) < 0.001, "pull: 45 of 90 px is half")
	game.handle_drag(0, left + Vector2(20, 0))
	_check_eq(game.thumb_travel(), Vector2(-20, 0), "pull: inward is negative now")
	_check(left.x > center.x - SPREAD / 2.0, "the thumbs were pushed in before")
	_lift(game, pimple)
	game.free()


func _test_lifting_in_game() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple)
	_press_to(game, pimple, 0.4, 0.4)
	for i in int(1.0 / FRAME):
		game.advance(FRAME)
	var progress := pimple.progress
	_check(absf(progress - 0.4) < 0.01, "some progress (%.2f)" % progress)
	var aua := game.aua
	_lift(game, pimple)
	_check_eq(pimple.state, Pimple.State.RIPE, "lifted: let go")
	_check_eq(game.aua, aua, "lifted: no Aua")
	_check_eq([pimple.pressure_left, pimple.pressure_right], [0.0, 0.0], "lifted: no pressure")
	game.advance(0.5)
	_check_eq(pimple.progress, progress, "lifted: progress kept")
	# Gripped again from another place: travel starts at 0 there.
	_grip(game, pimple, 360.0, Vector2(0, 30))
	_check_eq(game.thumb_travel(), Vector2.ZERO, "gripped again: thumbs at rest")
	_check_eq(pimple.progress, progress, "gripped again: progress kept")
	_lift(game, pimple)
	game.free()


## Unripe pimples cannot be gripped (phase 5): "Noch nicht reif!", nothing else.
func _test_unripe_in_game() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE, Pimple.State.UNRIPE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	game.streak = 2
	game.score = 300
	_grip(game, pimple)
	_check(game.gripped() == null, "unripe: no grip")
	_check_eq(pimple.state, Pimple.State.UNRIPE, "unripe: not pressed")
	_check_eq(_effect_texts(game), ["Noch nicht reif!"], "unripe: hint")
	_thumbs_to(game, pimple, 60, 0)
	game.advance(0.5)
	_check_eq([game.aua, game.streak, game.score], [0.0, 2, 300], "unripe: no Aua, combo, points")
	_check_eq(
		[pimple.progress, pimple.irritation], [0.0, 0.0], "unripe: no progress, no irritation"
	)
	_lift(game, pimple)
	# One finger resting on it says the same, no "Zwei Daumen!".
	_clear_texts(game)
	game.handle_touch(0, true, pimple.global_position)
	game.advance(0.55)
	_check_eq(_effect_texts(game), ["Noch nicht reif!"], "unripe, one finger: hint")
	_check_eq(pimple.targets_left, 0.0, "unripe: no target circles")
	game.handle_touch(0, false, pimple.global_position)
	# Once ripe it grips normally.
	_clear_texts(game)
	pimple.set_stage(Pimple.State.RIPE)
	_grip(game, pimple)
	_check(game.gripped() == pimple, "ripe now: grip")
	_check_eq(_effect_texts(game), [], "ripe now: no hint")
	_lift(game, pimple)
	_check_eq(game.aua, 0.0, "no Aua at all")
	game.free()


## Phase 6: no bar. Texts about a pimple start at it and stay out of the HUD.
func _test_no_bar() -> void:
	var game := await _new_game(QUIET)
	_check(game.find_child("ThumbBar", true, false) == null, "no ThumbBar node in the game scene")
	_check(not ResourceLoader.exists("res://scripts/thumb_bar.gd"), "no thumb bar script")
	for key in ["rest_travel", "green_min", "still_travel", "step_dwell_time", "mistakes_to_crush"]:
		_check(not key in _balancing, "no %s any more" % key)
	_check(not "steps_per_pimple" in game.level, "no steps per pimple")
	var hud_panel: Control = game.get_node("%Hud").get_node("%Top")
	_check_eq(hud_panel.get_global_rect().end.y, Game.TOP_AREA, "TOP_AREA is the HUD's bottom")
	var pimple := _only(game, Pimple.Kind.SQUEEZE)
	pimple.global_position = Vector2(640, 300)
	_grip(game, pimple)
	_press_to(game, pimple, 0.6, 0.0)
	for i in int(0.5 / FRAME):
		game.advance(FRAME)
	var found := false
	for label in game.get_node("%Effects").get_children():
		if label is Label and label.text == "Schief!":
			found = true
			_check(label.position.y > Game.TOP_AREA, "'Schief!' starts below the HUD")
			var end: float = maxf(
				label.position.y - Game.TEXT_RISE, Game.TOP_AREA + Game.TEXT_MARGIN
			)
			_check(end > Game.TOP_AREA, "'Schief!' stays below the HUD")
			_check(absf(label.get_rect().get_center().x - 640.0) < 1.0, "'Schief!' at the pimple")
	_check(found, "'Schief!' shown")
	_lift(game, pimple)
	game.free()


## No spawn zone lies under the HUD: at 720 x 1280 and on taller screens, for every
## level (a pimple's touch area included); the figure fills the width.
func _test_zones_below_hud() -> void:
	for view_size: Vector2 in [Vector2(720, 1280), Vector2(720, 1560), Vector2(1280, 1280)]:
		for level in GameState.levels:
			var game := await _new_game(QUIET, level)
			game.size = view_size
			game.advance(0.0)
			var character: Character = game.get_node("%Character")
			var layer := character.pimple_layer()
			var lowest := Game.TOP_AREA + Pimple.TOUCH_RADIUS
			var worst := INF
			for zone: Rect2 in level.spawn_zones.values():
				var top: Vector2 = (
					layer.get_global_transform() * character.normalized_to_local(zone.position)
				)
				worst = minf(worst, top.y - lowest)
			_check(
				worst >= 0.0,
				"%s at %s: zones below the HUD (%.0f px to spare)" % [level.id, view_size, worst]
			)
			var image := character.image_rect()
			var top_left: Vector2 = layer.get_global_transform() * image.position
			var bottom: Vector2 = layer.get_global_transform() * image.end
			_check(
				bottom.y <= view_size.y, "%s at %s: figure on the screen" % [level.id, view_size]
			)
			_check(
				top_left.y >= Game.TOP_AREA,
				"%s at %s: figure below the HUD" % [level.id, view_size]
			)
			if view_size.x == 720.0:
				_check(image.size.x >= 719.0, "%s: the figure uses the whole width" % level.id)
			game.free()


## The gripped pimple grows to about double size, only that one, and shrinks back.
func _test_magnifier() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var other := game.spawn_pimple(Pimple.Kind.PULL)
	other.set_stage(Pimple.State.RIPE)
	other.global_position = pimple.global_position + Vector2(0, 250)
	_grip(game, pimple)
	for i in int(0.6 / FRAME):
		game.advance(FRAME)
	_check(pimple.look().magnify > 1.9, "gripped: about double (%.2f)" % pimple.look().magnify)
	_check(absf(other.look().magnify - 1.0) < 0.001, "the other one stays")
	_check(pimple.z_index > other.z_index, "the gripped one on top")
	_lift(game, pimple)
	for i in int(0.8 / FRAME):
		game.advance(FRAME)
	_check(absf(pimple.look().magnify - 1.0) < 0.03, "lifted: back to its size")
	game.free()


func _test_lone_finger_hint() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var pos := pimple.global_position
	game.handle_touch(0, true, pos)
	game.advance(0.45)
	_check_eq(_effect_texts(game), [], "one finger: no hint at 0.45 s")
	_check_eq(pimple.targets_left, 0.0, "one finger: no target circles at 0.45 s")
	game.advance(0.1)
	_check_eq(_effect_texts(game), ["Zwei Daumen!"], "one finger: hint after 0.5 s")
	_check(pimple.targets_left > 0.0, "one finger on a squeeze pimple: target circles")
	game.advance(1.0)
	_check_eq(_effect_texts(game).size(), 1, "the hint comes once")
	_check_eq(game.aua, 0.0, "one finger: no Aua")
	_check_eq(pimple.state, Pimple.State.RIPE, "one finger presses nothing")
	game.handle_touch(0, false, pos)
	# A pull pimple needs no room: the hint, no circles.
	pimple = _only(game, Pimple.Kind.PULL)
	game.handle_touch(0, true, pimple.global_position)
	game.advance(0.6)
	_check_eq(_effect_texts(game), ["Zwei Daumen!"], "pull, one finger: hint")
	_check_eq(pimple.targets_left, 0.0, "pull, one finger: no target circles")
	game.handle_touch(0, false, pimple.global_position)
	game.free()


func _test_third_finger_ignored() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple)
	game.handle_touch(2, true, pimple.global_position + Vector2(0, 100))
	game.handle_drag(2, pimple.global_position + Vector2(0, 300))
	game.advance(0.5)
	_check_eq(game.thumb_travel(), Vector2.ZERO, "a third finger counts for nothing")
	_check_eq(pimple.irritation, 0.0, "no irritation from it")
	game.handle_touch(2, false, pimple.global_position)
	_check(game.gripped() == pimple, "lifting a third finger keeps the grip")
	_lift(game, pimple)
	game.free()


func _test_blackhead_under_thumb() -> void:
	var game := await _new_game(QUIET)
	var pimple := _only(game, Pimple.Kind.SQUEEZE)
	pimple.global_position = Vector2(360, 700)
	var blackhead := game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	blackhead.global_position = Vector2(210, 700)
	_clear_texts(game)
	var events := _record(blackhead)
	# Left thumb lands on the blackhead, rests a while, then the right one comes.
	game.handle_touch(0, true, Vector2(210, 700))
	_check_eq(blackhead.state, Pimple.State.PRESSING, "the finger on the blackhead holds it")
	game.handle_drag(0, Vector2(214, 702))
	game.advance(1.0)
	game.handle_touch(1, true, Vector2(510, 700))
	_check(game.gripped() == pimple, "the second thumb forms a grip on the pimple")
	_check_eq(blackhead.state, Pimple.State.RIPE, "the blackhead lets go")
	_check_eq(events, [], "no swipe and no fail on the blackhead")
	_check_eq(game.aua, 0.0, "no Aua")
	_check_eq(_effect_texts(game), [], "no text")
	# Working the pimple moves that thumb, it does not swipe.
	game.handle_drag(0, Vector2(214 + 18, 702))
	game.handle_drag(1, Vector2(510 - 18, 700))
	game.advance(0.5)
	_check(pimple.progress > 0.2, "the work counts (%.2f)" % pimple.progress)
	_check_eq(blackhead.state, Pimple.State.RIPE, "the blackhead stays")
	_lift(game, pimple)

	# No grip: the second finger is ignored and the swipe goes on.
	game.handle_touch(0, true, Vector2(210, 700))
	game.handle_touch(1, true, Vector2(260, 1000))
	_check_eq(blackhead.state, Pimple.State.PRESSING, "no grip: still swiping")
	game.handle_drag(1, Vector2(400, 1000))
	game.handle_drag(0, Vector2(310, 700))
	_check_eq(events, ["popped clean"], "the swipe works")
	_check_eq(game.score, 75, "75 points")
	game.handle_touch(0, false, Vector2(310, 700))
	game.handle_touch(1, false, Vector2(400, 1000))
	game.free()


func _test_swipe_unchanged() -> void:
	var made := await _game_with(Pimple.Kind.BLACKHEAD)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var pos := pimple.global_position
	game.streak = 3
	game.handle_touch(0, true, pos)
	game.handle_drag(0, pos + Vector2(50, 0))
	game.handle_drag(0, pos + Vector2(100, 0))
	_check_eq(pimple.state, Pimple.State.POPPED, "swipe removes the blackhead")
	_check_eq(game.score, 75, "blackhead: 75 points flat")
	_check_eq(game.streak, 3, "blackhead: combo unchanged")
	game.handle_touch(0, false, pos + Vector2(100, 0))

	pimple = _only(game, Pimple.Kind.BLACKHEAD)
	pos = pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_touch(0, false, pos)
	_check_eq(game.streak, 0, "tap: combo reset")
	_check(is_equal_approx(game.aua, _balancing.aua_no_swipe), "tap: Aua +5")
	_check_eq(_effect_texts(game), ["Wischen!"], "tap: Wischen!")
	# A slow swipe fails.
	game.aua = 0.0
	game.handle_touch(0, true, pos)
	game.handle_drag(0, pos + Vector2(30, 0))
	game.advance(0.7)
	_check(is_equal_approx(game.aua, _balancing.aua_no_swipe), "slow swipe: Aua +5")
	game.handle_drag(0, pos + Vector2(130, 0))
	_check_eq(pimple.state, Pimple.State.RIPE, "slow swipe: later movement ignored")
	game.handle_touch(0, false, pos)
	game.free()


func _test_mouse() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	for kind: Pimple.Kind in [
		Pimple.Kind.SQUEEZE, Pimple.Kind.PULL, Pimple.Kind.DEEP, Pimple.Kind.BOSS
	]:
		pimple = _only(game, kind)
		game.handle_mouse_button(true, pimple.global_position)
		var name: String = Pimple.Kind.keys()[kind]
		_check_eq(_effect_texts(game), ["Zwei Daumen am Handy!"], "mouse on %s: hint" % name)
		_check_eq(pimple.state, Pimple.State.RIPE, "mouse on %s: nothing pressed" % name)
		game.handle_mouse_motion(pimple.global_position + Vector2(100, 0))
		game.handle_mouse_button(false, pimple.global_position)
		_check_eq([game.aua, game.score], [0.0, 0], "mouse on %s: no penalty" % name)
	pimple = _only(game, Pimple.Kind.BLACKHEAD)
	var pos := pimple.global_position
	game.handle_mouse_button(true, pos)
	game.handle_mouse_motion(pos + Vector2(95, 0))
	_check_eq(pimple.state, Pimple.State.POPPED, "the mouse swipes a blackhead")
	game.handle_mouse_button(false, pos)
	_check_eq(game.score, 75, "mouse swipe: 75")
	game.free()


## Pausing lets go of a held pimple (while paused the game does not see the thumbs
## lift) and keeps its progress; a round that ended cannot be paused.
func _test_pause_during_grip() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var menu: PauseMenu = game.get_node("%PauseMenu")
	_grip(game, pimple)
	_thumbs_to(game, pimple, 30, 0)
	_check(game.is_holding(), "held before the pause")
	game.pause()
	_check(menu.visible and get_tree().paused, "pause() opens the dialog and pauses")
	_check(not game.is_holding(), "the pause lets go")
	_check_eq(pimple.state, Pimple.State.RIPE, "the pimple is still there")
	menu.close()
	_check(not menu.visible and not get_tree().paused, "close() goes on")
	_grip(game, pimple)
	_check(game.is_holding(), "the thumbs can grip again after the pause")
	game.end_level(Game.EndReason.TIME_UP)
	game.pause()
	_check(not menu.visible and not get_tree().paused, "an ended round does not pause")
	game.free()
	reset_save()


func _test_level_end_during_grip() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple)
	_thumbs_to(game, pimple, 30, 0)
	game.end_level(Game.EndReason.TIME_UP)
	_check_eq(pimple.state, Pimple.State.RIPE, "level end lets go")
	_check(not game.is_holding(), "nothing held after the end")
	game.free()
	reset_save()
