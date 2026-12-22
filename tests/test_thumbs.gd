extends "res://tests/test_base.gd"
## Phase 4 and 5 input: two thumbs grip a ripe pimple and work it step by step, the
## thumb bar (fixed place, idle and grip states), target circles, the blackhead
## under a thumb, the swipe and the mouse. Fingers go through
## Game.handle_touch/handle_drag, the mouse through Game.handle_mouse_button/motion.

const LEFT := Pimple.Thumb.LEFT
const RIGHT := Pimple.Thumb.RIGHT
const BOTH := Pimple.Thumb.BOTH


func run_tests() -> void:
	await _test_pairing_limits()
	await _test_pairing_picks_nearest()
	await _test_squeeze_needs_room()
	await _test_left_is_left()
	await _test_travel_along_line()
	await _test_full_pimple()
	await _test_rest_before_next_step()
	await _test_lifting_in_game()
	await _test_unripe_in_game()
	await _test_bar_place()
	await _test_zones_below_bar()
	await _test_bar_states()
	await _test_bar_words()
	await _test_bar_flash()
	await _test_grip_ring()
	await _test_lone_finger_hint()
	await _test_third_finger_ignored()
	await _test_blackhead_under_thumb()
	await _test_swipe_unchanged()
	await _test_mouse()
	await _test_level_end_during_grip()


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

	# The deep one needs room for its squeeze steps, not for its pull steps.
	pimple = _only(game, Pimple.Kind.DEEP)
	_grip(game, pimple, 200.0)
	_check(game.gripped() == null, "deep, squeeze step at 200 px: no grip")
	_check_eq(_effect_texts(game), ["Weiter außen ansetzen!"], "deep: hint")
	_lift(game, pimple)
	pimple.steps_done = 2
	_grip(game, pimple, 200.0)
	_check(game.gripped() == pimple, "deep, pull step at 200 px: grip")
	_lift(game, pimple)
	game.free()


func _test_left_is_left() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.set_thumbs([LEFT])
	var center := pimple.global_position
	# Finger 0 goes down on the right, finger 1 on the left.
	game.handle_touch(0, true, center + Vector2(150, 0))
	game.handle_touch(1, true, center - Vector2(150, 0))
	_check(game.gripped() == pimple, "grip with the fingers the other way round")
	game.handle_drag(1, center - Vector2(150 - 60, 0))
	_check_eq(game.thumb_travel(), Vector2(60, 0), "the finger on the left is the left thumb")
	game.advance(HOLD)
	_check_eq(pimple.steps_done, 1, "left step done with the finger on the left")
	game.handle_drag(1, center - Vector2(150, 0))
	game.handle_drag(0, center + Vector2(150 - 40, 0))
	_check_eq(game.thumb_travel(), Vector2(0, 40), "the finger on the right is the right thumb")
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


## A squeeze pimple worked through the game step by step (Rücken: three steps).
func _test_full_pimple() -> void:
	var back: LevelData = GameState.levels[1]
	var game := await _new_game(QUIET, back)
	game.level.twitch_interval_max = 0.0
	var pimple := _only(game, Pimple.Kind.SQUEEZE)
	pimple.set_thumbs([LEFT, RIGHT])
	_check_eq(pimple.steps_total(), 3, "back: three steps")
	var events := _record(pimple)
	_grip(game, pimple)
	_check_eq(pimple.state, Pimple.State.PRESSING, "gripped")
	_thumbs_to(game, pimple, 60, 0)
	game.advance(0.1)
	_check_eq(events, [], "0.1 s in green: not yet")
	game.advance(0.05)
	_check_eq(events, ["step 1"], "left step done")
	_check(_effect_texts(game).has("Knack!"), "Knack! on a step")
	_thumbs_to(game, pimple, 0, 0)
	_game_step(game, pimple)
	_check_eq(events, ["step 1", "step 2"], "right step done")
	_check_eq(pimple.current_thumb(), BOTH, "last step both")
	_thumbs_to(game, pimple, 60, 70)
	game.advance(HOLD)
	_check_eq(events.back(), "popped clean", "both: pop")
	_check_eq(game.score, 100, "clean pop: 100")
	_check_eq(game.streak, 1, "clean pop: combo +1")
	_check(game.gripped() == null, "grip ends with the pop")
	_check(_bar(game).is_idle(), "bar idle after the pop")
	_lift(game, pimple)

	# A pull pimple the same way.
	pimple = _only(game, Pimple.Kind.PULL)
	pimple.set_thumbs([RIGHT, RIGHT])
	events = _record(pimple)
	_work(game, pimple)
	_check_eq(events, ["step 1", "step 2", "popped clean"], "pull pimple worked")
	_check_eq(game.score, 100 + 150, "second clean pop: 100 x 1.5")
	game.free()


func _test_rest_before_next_step() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.set_thumbs([LEFT])
	_grip(game, pimple)
	_thumbs_to(game, pimple, 60, 0)
	game.advance(HOLD)
	_check_eq(pimple.steps_done, 1, "first step")
	# Straight on to the both step without going back: nothing happens.
	_thumbs_to(game, pimple, 60, 60)
	game.advance(1.0)
	_check_eq(pimple.steps_done, 1, "no step without going back to rest")
	_check_eq(pimple.state, Pimple.State.PRESSING, "still held")
	_thumbs_to(game, pimple, 14, 20)
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "one thumb still out")
	_thumbs_to(game, pimple, 14, 14)
	_check_eq(pimple.phase, Pimple.Phase.STEP, "both back: next step")
	_thumbs_to(game, pimple, 60, 60)
	game.advance(HOLD)
	_check_eq(pimple.state, Pimple.State.POPPED, "then it pops")
	_lift(game, pimple)
	game.free()


func _test_lifting_in_game() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.set_thumbs([RIGHT])
	_grip(game, pimple)
	_game_step(game, pimple)
	_thumbs_to(game, pimple, 90, 90)
	_check_eq([pimple.steps_done, pimple.mistakes], [1, 1], "a step and a mistake")
	var aua := game.aua
	_lift(game, pimple)
	_check_eq(pimple.state, Pimple.State.RIPE, "lifted: nothing judged")
	_check_eq(game.aua, aua, "lifted: no Aua")
	game.advance(0.5)
	# Gripped again from another place: travel starts at 0 there.
	_grip(game, pimple, 360.0, Vector2(0, 30))
	_check_eq(pimple.phase, Pimple.Phase.STEP, "gripped again: step due")
	_check_eq(pimple.steps_done, 1, "gripped again: progress kept")
	_check_eq(game.thumb_travel(), Vector2.ZERO, "gripped again: thumbs at rest")
	var before := game.score
	game.handle_drag(0, pimple.global_position + Vector2(-180 + 60, 30))
	game.handle_drag(1, pimple.global_position + Vector2(180 - 60, 30))
	game.advance(HOLD)
	_check_eq(pimple.state, Pimple.State.POPPED, "finished after lifting")
	_check_eq(game.score - before, 50, "messy pop: half of 100")
	_lift(game, pimple)
	game.free()


## Unripe pimples cannot be gripped (phase 5): "Noch nicht reif!", nothing else.
func _test_unripe_in_game() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE, Pimple.State.UNRIPE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.set_thumbs([LEFT])
	game.streak = 2
	game.score = 300
	_grip(game, pimple)
	_check(game.gripped() == null, "unripe: no grip")
	_check_eq(pimple.state, Pimple.State.UNRIPE, "unripe: not pressed")
	_check_eq(_effect_texts(game), ["Noch nicht reif!"], "unripe: hint")
	_check(_bar(game).is_idle(), "unripe: the bar stays idle")
	_thumbs_to(game, pimple, 60, 0)
	game.advance(HOLD)
	_check_eq([game.aua, game.streak, game.score], [0.0, 2, 300], "unripe: no Aua, combo, points")
	_check_eq([pimple.steps_done, pimple.mistakes], [0, 0], "unripe: no step, no mistake")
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


## The bar has a fixed place under the HUD and is always there (phase 5).
func _test_bar_place() -> void:
	var game := await _new_game(QUIET)
	var bar := _bar(game)
	var hud_panel: Control = game.get_node("%Hud").get_node("%Top")
	_check(bar.visible, "bar visible without a grip")
	_check(bar.is_idle(), "bar idle without a grip")
	var home := bar.rect()
	_check_eq(home.position.y, ThumbBar.TOP, "bar at its place under the HUD")
	_check(
		hud_panel.get_global_rect().end.y <= home.position.y,
		"bar under the HUD (%s, %s)" % [hud_panel.get_global_rect(), home]
	)
	_check(Rect2(Vector2.ZERO, game.size).encloses(home), "bar on the screen")
	_check(absf(home.get_center().x - game.size.x / 2.0) < 0.5, "bar centered")
	var still_there := true
	for level in GameState.levels:
		game.level = level
		game.get_node("%Character").setup(level, _balancing, RandomNumberGenerator.new())
		for trial in 20:
			var kind := Pimple.Kind.BOSS if trial % 5 == 0 else Pimple.Kind.SQUEEZE
			var pimple := _only(game, kind)
			# The drag below may be a mistake; never let him flee here.
			game.aua = 0.0
			_grip(game, pimple, 320.0, Vector2(0, 40))
			_check(game.gripped() == pimple, "bar test: gripped")
			still_there = still_there and bar.rect() == home and not bar.is_idle()
			# Thumbs moving up toward it do not move it.
			game.handle_drag(0, pimple.global_position + Vector2(-160, -200))
			game.advance(FRAME)
			still_there = still_there and bar.rect() == home
			_lift(game, pimple)
			still_there = still_there and bar.rect() == home and bar.is_idle()
	_check(still_there, "bar never moves, idle again after lifting")
	game.free()


## No spawn zone lies under the HUD and the bar: at 720 x 1280 and on taller
## screens, for every level (a pimple's touch area included).
func _test_zones_below_bar() -> void:
	for view_size: Vector2 in [Vector2(720, 1280), Vector2(720, 1560), Vector2(1280, 1280)]:
		for level in GameState.levels:
			var game := await _new_game(QUIET, level)
			game.size = view_size
			game.advance(0.0)
			var bar := _bar(game)
			var character: Character = game.get_node("%Character")
			var layer := character.pimple_layer()
			var lowest := bar.rect().end.y + Pimple.TOUCH_RADIUS
			var worst := INF
			for zone: Rect2 in level.spawn_zones.values():
				var top: Vector2 = (
					layer.get_global_transform() * character.normalized_to_local(zone.position)
				)
				worst = minf(worst, top.y - lowest)
			_check(
				worst >= 0.0,
				(
					"%s at %s: zones below HUD and bar (%.0f px to spare)"
					% [level.id, view_size, worst]
				)
			)
			var image := character.image_rect()
			var bottom: Vector2 = layer.get_global_transform() * image.end
			_check(
				bottom.y <= view_size.y, "%s at %s: figure on the screen" % [level.id, view_size]
			)
			game.free()


func _test_bar_states() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.set_thumbs([RIGHT])
	var bar := _bar(game)
	_check_eq(bar.word(), "Zwei Daumen an einen reifen Pickel", "idle: what to do")
	_grip(game, pimple)
	_check(not bar.is_idle() and bar.pimple == pimple, "bar shows the gripped pimple")
	var center := bar.rect().get_center().x
	# Squeeze: the markers start at the ends and move toward the middle.
	var left_rest := bar.travel_x(LEFT, 0.0)
	var right_rest := bar.travel_x(RIGHT, 0.0)
	_check(left_rest < center and right_rest > center, "markers on their own halves")
	_check(bar.travel_x(RIGHT, 60.0) < right_rest, "squeeze: right marker moves inward")
	_check(bar.travel_x(LEFT, 60.0) > left_rest, "squeeze: left marker moves inward")
	_thumbs_to(game, pimple, 0, 50)
	_check_eq(bar.travel, Vector2(0, 50), "bar gets the travel")
	_check_eq(bar.word(), "Rechts!", "right step: Rechts!")
	game.advance(HOLD)
	_check_eq(bar.word(), "Zurück!", "between steps: Zurück!")
	_thumbs_to(game, pimple, 0, 0)
	_check_eq(bar.word(), "Beide!", "back at rest: the next step's word")
	_lift(game, pimple)
	_check(bar.is_idle(), "lifted: idle again")
	_check_eq(bar.word(), "Zwei Daumen an einen reifen Pickel", "idle again: what to do")

	pimple = _only(game, Pimple.Kind.PULL)
	_grip(game, pimple, 160.0)
	var mid := bar.rect().get_center().x
	_check(bar.travel_x(LEFT, 0.0) > bar.travel_x(LEFT, 60.0), "pull: left marker moves out")
	_check(bar.travel_x(RIGHT, 0.0) < bar.travel_x(RIGHT, 60.0), "pull: right marker moves out")
	_check(absf(bar.travel_x(RIGHT, 0.0) - mid) < 110.0, "pull: markers start near the middle")
	var track := bar.track_rect()
	for travel in [-50.0, 0.0, 200.0]:
		for thumb: Pimple.Thumb in [LEFT, RIGHT]:
			var x := bar.travel_x(thumb, travel)
			_check(x >= track.position.x and x <= track.end.x, "marker stays on the track")
	# The markers glide: after a jump they get there over a few frames.
	_thumbs_to(game, pimple, 60, 0)
	game.advance(0.0)
	game.advance(FRAME)
	_lift(game, pimple)
	game.free()


## The words stand in the bar for every pimple, not only the first ones (phase 5).
func _test_bar_words() -> void:
	var game := await _new_game(QUIET)
	var bar := _bar(game)
	_check(not "cue_pimples" in _balancing, "no word-cue count any more")
	var words: Array[String] = []
	for i in 5:
		var pimple := game.spawn_pimple()
		pimple.set_stage(Pimple.State.RIPE)
		pimple.set_thumbs([LEFT if i % 2 == 0 else RIGHT])
		for other in game.pimples():
			if other != pimple:
				other.free()
		_grip(game, pimple)
		words.append(bar.word())
		_lift(game, pimple)
	_check_eq(words, ["Links!", "Rechts!", "Links!", "Rechts!", "Links!"], "words for every pimple")
	game.free()


## "Knack!" flashes the bar green, a mistake red; the texts show at the pimple,
## not in the area of the HUD and the bar.
func _test_bar_flash() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	pimple.set_thumbs([LEFT])
	pimple.global_position = Vector2(640, 620)
	var bar := _bar(game)
	_grip(game, pimple)
	_thumbs_to(game, pimple, 60, 0)
	game.advance(HOLD)
	_check(bar.get("_flash_time") < 0.2 and bar.get("_flash_good"), "Knack!: green flash")
	_check_text_below_bar(game, "Knack!")
	_thumbs_to(game, pimple, 0, 0)
	_clear_texts(game)
	_thumbs_to(game, pimple, 95, 95)
	_check(bar.get("_flash_time") < 0.2 and not bar.get("_flash_good"), "mistake: red flash")
	_check_text_below_bar(game, "Zu fest!")
	_lift(game, pimple)
	game.free()


## The floating text `text` starts and ends below the bar, near the pimple.
func _check_text_below_bar(game: Game, text: String) -> void:
	var bar := _bar(game)
	var found := false
	for label in game.get_node("%Effects").get_children():
		if label is Label and label.text == text:
			found = true
			var tween_end: float = label.position.y - Game.TEXT_RISE
			_check(label.position.y > bar.rect().end.y, "'%s' starts below the bar" % text)
			_check(
				maxf(tween_end, bar.rect().end.y + Game.TEXT_MARGIN) > bar.rect().end.y,
				"'%s' stays below the bar" % text
			)
	_check(found, "'%s' shown" % text)


## The gripped pimple gets a bright ring; nothing else has one.
func _test_grip_ring() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var other := game.spawn_pimple(Pimple.Kind.PULL)
	other.set_stage(Pimple.State.RIPE)
	_check(not pimple.shows_grip_ring and not other.shows_grip_ring, "no ring without a grip")
	_grip(game, pimple)
	_check(pimple.shows_grip_ring, "gripped: ring")
	_check(not other.shows_grip_ring, "the other one: no ring")
	_lift(game, pimple)
	_check(not pimple.shows_grip_ring, "lifted: no ring")
	var blackhead := game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	game.handle_touch(0, true, blackhead.global_position)
	_check(not blackhead.shows_grip_ring, "a swiped blackhead has no ring")
	game.handle_touch(0, false, blackhead.global_position)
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
	pimple.set_thumbs([LEFT])
	_grip(game, pimple)
	game.handle_touch(2, true, pimple.global_position + Vector2(0, 100))
	game.handle_drag(2, pimple.global_position + Vector2(0, 300))
	_check_eq(pimple.mistakes, 0, "a third finger counts for nothing")
	game.handle_touch(2, false, pimple.global_position)
	_check(game.gripped() == pimple, "lifting a third finger keeps the grip")
	_lift(game, pimple)
	game.free()


func _test_blackhead_under_thumb() -> void:
	var game := await _new_game(QUIET)
	var pimple := _only(game, Pimple.Kind.SQUEEZE)
	pimple.set_thumbs([LEFT])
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
	# Working the step moves that thumb, it does not swipe.
	_thumbs_to(game, pimple, 64, 0)
	game.advance(HOLD)
	_check_eq(pimple.steps_done, 1, "the step counts")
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


func _test_level_end_during_grip() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple)
	_thumbs_to(game, pimple, 30, 0)
	game.end_level(Game.EndReason.TIME_UP)
	_check_eq(pimple.state, Pimple.State.RIPE, "level end lets go")
	_check(_bar(game).is_idle(), "level end: bar idle")
	_check(not game.is_holding(), "nothing held after the end")
	game.free()
	reset_save()
