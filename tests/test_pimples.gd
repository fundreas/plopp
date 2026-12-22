extends "res://tests/test_base.gd"
## Rules of a single pimple: step sequences, the thumb steps (dwell, rest, both
## thumbs), mistakes, crushing, ripening, the types, sore spots and marks. The
## pimple is driven directly (begin_press, set_travel, advance).

const LEFT := Pimple.Thumb.LEFT
const RIGHT := Pimple.Thumb.RIGHT
const BOTH := Pimple.Thumb.BOTH
const SQUEEZE := Balancing.Motion.SQUEEZE
const PULL := Balancing.Motion.PULL


func run_tests() -> void:
	_test_step_sequences()
	_test_dwell()
	_test_green_edges()
	_test_return_to_rest()
	_test_both_thumbs()
	_test_wrong_thumb()
	_test_repeat_after_mistake()
	_test_crush()
	_test_boss_never_crushed()
	_test_lifting_keeps_progress()
	_test_unripe()
	_test_clean_and_messy()
	_test_ripening()
	_test_ripening_times()
	_test_frozen()
	_test_targets_and_dwell()
	_test_combo_multiplier()
	_test_blackhead_rules()
	_test_ripen_factor()
	_test_sore_spots()
	_test_spots_fade()
	await _test_look_values()


## A ripe pimple of `kind`, pressed, with the given thumbs for its steps.
func _pressed_pimple(
	kind: Pimple.Kind = Pimple.Kind.SQUEEZE, thumbs: Array[Pimple.Thumb] = [], steps: int = 2
) -> Pimple:
	var pimple := _new_pimple(Pimple.State.RIPE, kind, steps)
	pimple.set_thumbs(thumbs)
	pimple.begin_press()
	return pimple


func _test_step_sequences() -> void:
	var rng := RandomNumberGenerator.new()
	var cases := [
		[Pimple.Kind.SQUEEZE, 2, [SQUEEZE, SQUEEZE]],
		[Pimple.Kind.SQUEEZE, 3, [SQUEEZE, SQUEEZE, SQUEEZE]],
		[Pimple.Kind.PULL, 2, [PULL, PULL]],
		[Pimple.Kind.PULL, 3, [PULL, PULL, PULL]],
		[Pimple.Kind.DEEP, 3, [SQUEEZE, SQUEEZE, PULL, PULL]],
		[Pimple.Kind.BOSS, 2, [SQUEEZE, SQUEEZE, SQUEEZE, PULL, PULL, PULL]],
	]
	for case in cases:
		var name: String = Pimple.Kind.keys()[case[0]]
		var seen := {}
		for seed_value in 40:
			rng.seed = seed_value
			var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
			pimple.setup(_balancing, rng, case[0], 1.0, case[1])
			if seed_value == 0:
				var motions: Array = []
				motions.assign(pimple.step_motions)
				_check_eq(motions, case[2], "%s with %d: motions" % [name, case[1]])
			_check_eq(pimple.steps_total(), case[2].size(), "%s: length" % name)
			_check_eq(pimple.step_thumbs.back(), BOTH, "%s: last step both thumbs" % name)
			for i in pimple.steps_total() - 1:
				_check(pimple.step_thumbs[i] != BOTH, "%s: step %d one thumb" % [name, i + 1])
				seen[pimple.step_thumbs[i]] = true
			pimple.free()
		_check(seen.has(LEFT) and seen.has(RIGHT), "%s: left and right both rolled" % name)
	# The level gives squeeze and pull pimples their length.
	var expected := {"face": 2, "back": 3, "chest": 3}
	for level in GameState.levels:
		_check_eq(level.steps_per_pimple, expected.get(level.id, 0), "%s: steps" % level.id)
	var blackhead := _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	_check_eq(blackhead.steps_total(), 0, "a blackhead has no steps")
	blackhead.free()


func _test_dwell() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	var events := _record(pimple)
	_check_eq(_balancing.step_dwell_time, 0.12, "dwell time 0.12 s")
	pimple.set_travel(60.0, 0.0)
	pimple.advance(0.11)
	_check_eq(events, [], "in green for 0.11 s: not yet")
	pimple.set_travel(30.0, 0.0)
	pimple.advance(0.05)
	pimple.set_travel(60.0, 0.0)
	pimple.advance(0.11)
	_check_eq(events, [], "leaving green resets the dwell")
	pimple.advance(0.02)
	_check_eq(events, ["step 1"], "0.13 s in green: step done")
	_check_eq(pimple.steps_done, 1, "one step done")
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "after a step: back to rest first")
	pimple.free()

	# Time alone does nothing: a marker below green never finishes a step.
	pimple = _pressed_pimple(Pimple.Kind.SQUEEZE, [RIGHT])
	events = _record(pimple)
	pimple.set_travel(0.0, 34.0)
	pimple.advance(5.0)
	_check_eq(events, [], "below green for 5 s: nothing")
	pimple.free()


func _test_green_edges() -> void:
	_check_eq([_balancing.green_min, _balancing.green_max], [35.0, 90.0], "green 35 to 90 px")
	_check_eq(
		[_balancing.boss_green_min, _balancing.boss_green_max], [45.0, 85.0], "boss green 45 to 85"
	)
	var cases := [
		[Pimple.Kind.SQUEEZE, 34.9, ""],
		[Pimple.Kind.SQUEEZE, 35.0, "step 1"],
		[Pimple.Kind.SQUEEZE, 89.9, "step 1"],
		[Pimple.Kind.SQUEEZE, 90.0, "failed TOO_HARD"],
		[Pimple.Kind.PULL, 34.9, ""],
		[Pimple.Kind.PULL, 35.0, "step 1"],
		[Pimple.Kind.PULL, 89.9, "step 1"],
		[Pimple.Kind.PULL, 90.0, "failed TOO_HARD"],
		[Pimple.Kind.DEEP, 35.0, "step 1"],
		[Pimple.Kind.DEEP, 90.0, "failed TOO_HARD"],
		[Pimple.Kind.BOSS, 44.9, ""],
		[Pimple.Kind.BOSS, 45.0, "step 1"],
		[Pimple.Kind.BOSS, 84.9, "step 1"],
		[Pimple.Kind.BOSS, 85.0, "failed TOO_HARD"],
	]
	for case in cases:
		var pimple := _pressed_pimple(case[0], [LEFT])
		var events := _record(pimple)
		pimple.set_travel(case[1], 0.0)
		pimple.advance(HOLD)
		var name: String = Pimple.Kind.keys()[case[0]]
		_check_eq(", ".join(events), case[2], "%s at %.1f px" % [name, case[1]])
		pimple.free()
	# Red counts at once, without dwelling: passing through green into red is too hard.
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	var events := _record(pimple)
	pimple.set_travel(60.0, 0.0)
	pimple.set_travel(95.0, 0.0)
	_check_eq(events, ["failed TOO_HARD"], "red at once, no dwell needed")
	_check_eq(pimple.mistakes, 1, "one mistake")
	pimple.free()


func _test_return_to_rest() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT, RIGHT], 3)
	var events := _record(pimple)
	pimple.set_travel(60.0, 0.0)
	pimple.advance(HOLD)
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "step done: return")
	# While returning nothing counts: no red, no wrong thumb, no new step.
	pimple.set_travel(100.0, 60.0)
	pimple.advance(1.0)
	_check_eq(events, ["step 1"], "return: no mistakes, no step")
	_check_eq(_balancing.rest_travel, 20.0, "rest under 20 px")
	pimple.set_travel(20.0, 0.0)
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "20 px is not back yet")
	pimple.set_travel(0.0, -20.0)
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "-20 px is not back yet")
	pimple.set_travel(19.9, -19.9)
	_check_eq(pimple.phase, Pimple.Phase.STEP, "both under 20 px: next step")
	_check_eq(pimple.current_thumb(), RIGHT, "the next step is due")
	pimple.set_travel(0.0, 60.0)
	pimple.advance(HOLD)
	_check_eq(events, ["step 1", "step 2"], "second step done")
	# One thumb back is not enough.
	pimple.set_travel(0.0, 40.0)
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "one thumb still out: return")
	pimple.set_travel(0.0, 0.0)
	_check_eq(pimple.phase, Pimple.Phase.STEP, "both back")
	pimple.free()


func _test_both_thumbs() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.PULL, [LEFT])
	var events := _record(pimple)
	_pimple_step(pimple)
	_check_eq(pimple.current_thumb(), BOTH, "last step: both")
	pimple.set_travel(60.0, 20.0)
	pimple.advance(0.5)
	_check_eq(events, ["step 1"], "only the left one in green: nothing")
	pimple.set_travel(20.0, 60.0)
	pimple.advance(0.5)
	_check_eq(events, ["step 1"], "only the right one in green: nothing")
	pimple.set_travel(60.0, 60.0)
	pimple.advance(0.1)
	pimple.set_travel(60.0, 30.0)
	pimple.advance(0.1)
	pimple.set_travel(60.0, 60.0)
	pimple.advance(0.1)
	_check_eq(events, ["step 1"], "both in green, but not together for 0.12 s")
	pimple.advance(0.03)
	_check_eq(events, ["step 1", "popped clean"], "both in green together: pop")
	pimple.free()

	# Both thumbs move: no "wrong thumb" on a both step, but either one can go red.
	pimple = _pressed_pimple(Pimple.Kind.SQUEEZE, [])
	pimple.steps_done = 1
	events = _record(pimple)
	pimple.set_travel(70.0, 90.0)
	_check_eq(events, ["failed TOO_HARD"], "both step: right thumb in red")
	pimple.free()


func _test_wrong_thumb() -> void:
	_check_eq(_balancing.still_travel, 45.0, "hold still: under 45 px")
	var cases := [
		[44.9, ""], [-44.9, ""], [45.0, "failed WRONG_THUMB"], [-45.0, "failed WRONG_THUMB"]
	]
	for case in cases:
		var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
		var events := _record(pimple)
		pimple.set_travel(0.0, case[0])
		_check_eq(", ".join(events), case[1], "left step, right thumb at %.1f" % case[0])
		pimple.free()
		pimple = _pressed_pimple(Pimple.Kind.PULL, [RIGHT])
		events = _record(pimple)
		pimple.set_travel(case[0], 0.0)
		_check_eq(", ".join(events), case[1], "right step, left thumb at %.1f" % case[0])
		pimple.free()
	var pimple := _pressed_pimple(Pimple.Kind.PULL, [RIGHT])
	var events := _record(pimple)
	pimple.set_travel(50.0, 50.0)
	_check_eq(events, ["failed WRONG_THUMB"], "right step, left thumb moved")
	_check_eq(pimple.phase, Pimple.Phase.RETURN, "after a mistake: back to rest")
	pimple.free()


func _test_repeat_after_mistake() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT, RIGHT], 3)
	var events := _record(pimple)
	_pimple_step(pimple)
	pimple.set_travel(50.0, 0.0)
	_check_eq(pimple.steps_done, 1, "a mistake keeps the steps done")
	_check_eq(pimple.current_thumb(), RIGHT, "the same step is due again")
	pimple.set_travel(0.0, 60.0)
	pimple.advance(HOLD)
	_check_eq(pimple.steps_done, 1, "no step before going back to rest")
	pimple.set_travel(0.0, 0.0)
	_pimple_step(pimple)
	_pimple_step(pimple)
	_check_eq(events, ["step 1", "failed WRONG_THUMB", "step 2", "popped messy"], "repeat")
	pimple.free()


func _test_crush() -> void:
	_check_eq(_balancing.mistakes_to_crush, 3, "the third mistake crushes")
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	var events := _record(pimple)
	_pimple_step(pimple)
	for i in 2:
		pimple.set_travel(90.0, 90.0)
		pimple.set_travel(0.0, 0.0)
	_check_eq(pimple.state, Pimple.State.PRESSING, "two mistakes: still there")
	pimple.set_travel(0.0, 46.0)
	_check_eq(pimple.state, Pimple.State.PRESSING, "a wrong thumb on a both step is no mistake")
	pimple.set_travel(91.0, 0.0)
	_check_eq(events, ["step 1", "failed TOO_HARD", "failed TOO_HARD", "crushed"], "third: crushed")
	_check_eq(pimple.state, Pimple.State.CRUSHED, "state CRUSHED")
	_check(pimple.is_resolved(), "crushed counts as resolved")
	_check(pimple.is_sore(), "crushed leaves a sore spot")
	_check(not pimple.is_pressable(), "crushed is not pressable")
	pimple.free()

	# Wrong thumbs count the same.
	pimple = _pressed_pimple(Pimple.Kind.DEEP, [LEFT, LEFT, LEFT])
	events = _record(pimple)
	for i in 3:
		pimple.set_travel(0.0, 46.0)
		pimple.set_travel(0.0, 0.0)
	_check_eq(events, ["failed WRONG_THUMB", "failed WRONG_THUMB", "crushed"], "deep crushed")
	pimple.free()


func _test_boss_never_crushed() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.BOSS, [LEFT, RIGHT, LEFT, RIGHT, LEFT])
	var events := _record(pimple)
	for i in 6:
		pimple.set_travel(86.0, 0.0)
		pimple.set_travel(0.0, 0.0)
	_check_eq(events.count("failed TOO_HARD"), 6, "boss: six mistakes, six times Aua")
	_check(not events.has("crushed"), "the boss is never crushed")
	_check_eq(pimple.state, Pimple.State.PRESSING, "boss still in work")
	for i in pimple.steps_total():
		_pimple_step(pimple)
	_check_eq(events.back(), "popped messy", "boss popped after mistakes: messy")
	pimple.free()


func _test_lifting_keeps_progress() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT, RIGHT], 3)
	var events := _record(pimple)
	_pimple_step(pimple)
	pimple.set_travel(0.0, 50.0)
	pimple.advance(0.05)
	pimple.set_travel(50.0, 50.0)
	pimple.release()
	_check_eq(pimple.state, Pimple.State.RIPE, "lifted: back to ripe")
	_check_eq([pimple.steps_done, pimple.mistakes], [1, 1], "lifted: steps and mistakes kept")
	pimple.advance(1.0)
	_check_eq(pimple.state, Pimple.State.RIPE, "it ripens on after lifting")
	pimple.begin_press()
	_check_eq(pimple.phase, Pimple.Phase.STEP, "gripped again: the step is due at once")
	_check_eq([pimple.travel_left, pimple.travel_right], [0.0, 0.0], "gripped again: at rest")
	_check_eq(pimple.current_thumb(), RIGHT, "gripped again: the same step")
	_pimple_step(pimple)
	_pimple_step(pimple)
	_check_eq(events, ["step 1", "failed WRONG_THUMB", "step 2", "popped messy"], "finished later")
	pimple.free()

	# Ripening pauses while the thumbs hold it.
	pimple = _new_pimple(Pimple.State.OVERRIPE)
	events = _record(pimple)
	pimple.begin_press()
	pimple.advance(_balancing.overripe_time + 1.0)
	_check_eq(pimple.state, Pimple.State.PRESSING, "no burst while held")
	pimple.cancel_press()
	pimple.advance(_balancing.overripe_time - 0.1)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "overripe timer paused while held")
	pimple.advance(0.2)
	_check_eq(events, ["burst"], "bursts after its time")
	pimple.free()


## Unripe pimples cannot be gripped at all (phase 5); from ripe on they work.
func _test_unripe() -> void:
	var pimple := _new_pimple(Pimple.State.UNRIPE)
	pimple.set_thumbs([LEFT])
	var events := _record(pimple)
	_check(not pimple.ripe, "unripe is not ripe")
	_check(not pimple.begin_press(), "unripe: cannot be pressed")
	_check_eq(pimple.state, Pimple.State.UNRIPE, "unripe: stays unripe")
	_pimple_step(pimple)
	_check_eq(events, [], "unripe: travel does nothing")
	_check_eq([pimple.steps_done, pimple.mistakes], [0, 0], "unripe: no step, no mistake")
	pimple.set_stage(Pimple.State.RIPE)
	_check(pimple.ripe, "ripe is ripe")
	_check(pimple.begin_press(), "ripe: can be pressed")
	_check(pimple.ripe, "held: still ripe")
	_pimple_step(pimple)
	_pimple_step(pimple)
	_check_eq(events, ["step 1", "popped clean"], "ripe: works normally")
	pimple.free()
	pimple = _new_pimple(Pimple.State.OVERRIPE)
	_check(pimple.ripe and pimple.begin_press(), "overripe can be pressed")
	pimple.free()
	_check(not "UNRIPE" in Pimple.FailReason.keys(), "no unripe mistake any more")
	_check(not "aua_unripe" in _balancing, "no unripe Aua value any more")


func _test_clean_and_messy() -> void:
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.PULL, Pimple.Kind.DEEP]:
		var pimple := _pressed_pimple(kind)
		var events := _record(pimple)
		for i in pimple.steps_total():
			_pimple_step(pimple)
		var name: String = Pimple.Kind.keys()[kind]
		_check_eq(events.back(), "popped clean", "%s: clean pop" % name)
		_check_eq(events.size(), pimple.steps_total(), "%s: one signal per step" % name)
		_check(pimple.pop_clean, "%s: pop_clean" % name)
		pimple.free()
	var pimple := _pressed_pimple(Pimple.Kind.PULL, [RIGHT])
	var events := _record(pimple)
	pimple.set_travel(0.0, 90.0)
	pimple.set_travel(0.0, 0.0)
	_pimple_step(pimple)
	_pimple_step(pimple)
	_check_eq(events, ["failed TOO_HARD", "step 1", "popped messy"], "pull: messy pop")
	_check(not pimple.pop_clean, "pop_clean false after a mistake")
	pimple.free()


func _test_ripening() -> void:
	var pimple := _new_pimple(Pimple.State.UNRIPE)
	var stages: Array[Pimple.State] = [pimple.state]
	for i in int(30.0 / FRAME):
		pimple.advance(FRAME)
		if pimple.state != stages.back():
			stages.append(pimple.state)
	var expected: Array[Pimple.State] = [
		Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE, Pimple.State.BURST
	]
	_check_eq(stages, expected, "pimple ripens through all stages by itself")
	pimple.free()
	for kind: Pimple.Kind in [Pimple.Kind.PULL, Pimple.Kind.DEEP]:
		pimple = _new_pimple(Pimple.State.UNRIPE, kind)
		pimple.advance(30.0)
		pimple.advance(30.0)
		pimple.advance(30.0)
		_check(
			pimple.state == Pimple.State.BURST, "%s ripens and bursts" % Pimple.Kind.keys()[kind]
		)
		pimple.free()
	pimple = _new_pimple(Pimple.State.RIPE, Pimple.Kind.BOSS)
	var events := _record(pimple)
	for i in int(120.0 / 0.5):
		pimple.advance(0.5)
	_check_eq(pimple.state, Pimple.State.RIPE, "boss does not ripen or burst in 120 s")
	_check_eq(events, [], "boss sends nothing by itself")
	_check(pimple.touch_radius() > Pimple.TOUCH_RADIUS, "boss has a bigger touch area")
	pimple.free()


## Phase 5: unripe 2 to 3 s, ripe 12 to 16 s, overripe 5 s, rolled per pimple.
func _test_ripening_times() -> void:
	var values := [
		_balancing.unripe_time_min,
		_balancing.unripe_time_max,
		_balancing.ripe_time_min,
		_balancing.ripe_time_max,
		_balancing.overripe_time,
	]
	_check_eq(values, [2.0, 3.0, 12.0, 16.0, 5.0], "ripening times 2-3, 12-16, 5 s")
	var lows := [INF, INF]
	var highs := [0.0, 0.0]
	for seed_value in 30:
		var times := _stage_times(1.0, seed_value)
		_check_eq(times.size(), 3, "seed %d: three stages" % seed_value)
		if times.size() < 3:
			continue
		for i in 2:
			lows[i] = minf(lows[i], times[i])
			highs[i] = maxf(highs[i], times[i])
		_check(absf(times[2] - 5.0) <= FRAME * 1.5, "overripe 5 s (%.3f)" % times[2])
	_check(lows[0] >= 2.0 - FRAME and highs[0] <= 3.0 + FRAME, "unripe within 2-3 s")
	_check(lows[1] >= 12.0 - FRAME and highs[1] <= 16.0 + FRAME, "ripe within 12-16 s")
	_check(highs[0] - lows[0] > 0.5 and highs[1] - lows[1] > 2.0, "times are rolled per pimple")
	# The short pop-up when it turns ripe makes it bigger for a moment.
	var pimple := _new_pimple(Pimple.State.UNRIPE)
	_check(not pimple.ripe, "unripe")
	while pimple.state == Pimple.State.UNRIPE:
		pimple.advance(FRAME)
	_check(pimple.ripe, "turned ripe by itself")
	pimple.free()


## The tutorial freezes pimples: no ripening, no bursting, no healing; held ones
## still work.
func _test_frozen() -> void:
	var pimple := _new_pimple(Pimple.State.OVERRIPE)
	pimple.frozen = true
	pimple.advance(60.0)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "frozen: never bursts")
	pimple.set_stage(Pimple.State.UNRIPE)
	pimple.advance(60.0)
	_check_eq(pimple.state, Pimple.State.UNRIPE, "frozen: never ripens")
	pimple.frozen = false
	pimple.advance(_balancing.unripe_time_max + 0.01)
	_check_eq(pimple.state, Pimple.State.RIPE, "unfrozen: set back to unripe, ripens in 2-3 s")
	pimple.frozen = true
	pimple.set_thumbs([LEFT])
	pimple.begin_press()
	_pimple_step(pimple)
	_pimple_step(pimple)
	_check_eq(pimple.state, Pimple.State.POPPED, "frozen: steps still work")
	pimple.free()
	var sore := _new_pimple(Pimple.State.RIPE)
	sore.set_stage(Pimple.State.BURST)
	sore.frozen = true
	sore.advance(60.0)
	_check(sore.is_sore() and not sore.is_queued_for_deletion(), "frozen sore spot never heals")
	sore.free()


## Target circles run out by themselves; the dwell in green is readable for the bar.
func _test_targets_and_dwell() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	_check_eq(
		pimple.target_offset,
		(_balancing.squeeze_min_finger_distance + Pimple.TARGET_EXTRA) / 2.0,
		"target circles just outside the squeeze distance"
	)
	_check(pimple.target_offset * 2.0 >= _balancing.squeeze_min_finger_distance, "far enough")
	pimple.targets_left = 2.0
	pimple.advance(1.9)
	_check(pimple.targets_left > 0.0, "targets still show at 1.9 s")
	pimple.advance(0.2)
	_check_eq(pimple.targets_left, 0.0, "targets gone after 2 s")
	_check_eq(pimple.dwell_fraction, 0.0, "no dwell yet")
	pimple.set_travel(60.0, 0.0)
	pimple.advance(0.06)
	_check(
		absf(pimple.dwell_fraction - 0.5) < 0.01, "half the dwell (%.2f)" % pimple.dwell_fraction
	)
	pimple.free()


func _test_combo_multiplier() -> void:
	var expected := [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.0, 4.0]
	for streak in expected.size():
		var got := _balancing.combo_multiplier(streak)
		_check(
			is_equal_approx(got, expected[streak]), "multiplier for streak %d: %s" % [streak, got]
		)


func _test_blackhead_rules() -> void:
	var start := Vector2(300, 400)
	var pimple := _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	var events := _record(pimple)
	_check_eq(pimple.state, Pimple.State.RIPE, "blackhead starts pressable")
	for i in int(120.0 / 0.5):
		pimple.advance(0.5)
	_check_eq(pimple.state, Pimple.State.RIPE, "blackhead does not ripen or burst in 120 s")
	_check_eq(events, [], "blackhead sends nothing by itself")

	pimple.begin_press(start)
	pimple.drag_to(start + Vector2(20, 0))
	pimple.advance(0.3)
	pimple.drag_to(start + Vector2(89, 0))
	_check_eq(pimple.state, Pimple.State.PRESSING, "blackhead: 89 px is not a swipe yet")
	pimple.advance(0.29)
	pimple.drag_to(start + Vector2(0, -90))
	_check_eq(events, ["popped clean"], "blackhead: 90 px within 0.59 s swipes it out")
	pimple.free()

	pimple = _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	events = _record(pimple)
	pimple.begin_press(start)
	pimple.drag_to(start + Vector2(64, 64))
	_check_eq(events, ["popped clean"], "blackhead: diagonal swipe of 90.5 px")
	pimple.free()

	pimple = _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	events = _record(pimple)
	pimple.begin_press(start)
	pimple.release()
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: release without swipe")
	_check_eq(pimple.state, Pimple.State.RIPE, "blackhead stays after a failed swipe")
	events.clear()
	# A finger resting on it (a thumb next to a pimple) does not run the clock.
	pimple.begin_press(start)
	pimple.drag_to(start + Vector2(14, 0))
	pimple.advance(2.0)
	_check_eq(events, [], "blackhead: resting finger, no fail after 2 s")
	pimple.drag_to(start + Vector2(15, 0))
	pimple.advance(0.59)
	_check_eq(events, [], "blackhead: moving for 0.59 s is still fine")
	pimple.advance(0.02)
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: too slow after 0.6 s of moving")
	pimple.drag_to(start + Vector2(200, 0))
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: late swipe after the fail does nothing")
	pimple.cancel_press()
	pimple.begin_press(start)
	pimple.cancel_press()
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: cancel is silent")
	pimple.free()

	var other := _new_pimple(Pimple.State.RIPE)
	other.begin_press(start)
	other.drag_to(start + Vector2(200, 0))
	_check_eq(other.state, Pimple.State.PRESSING, "a swipe does nothing to a squeeze pimple")
	other.free()
	var blackhead := _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	blackhead.begin_press(start)
	blackhead.set_travel(60.0, 60.0)
	blackhead.advance(1.0)
	_check_eq(blackhead.state, Pimple.State.PRESSING, "a blackhead takes no thumb travel")
	blackhead.free()


func _test_ripen_factor() -> void:
	var normal := _stage_times(1.0)
	var fast := _stage_times(0.75)
	_check_eq(fast.size(), 3, "factor 0.75: all three stages seen")
	for i in mini(normal.size(), fast.size()):
		_check(
			absf(fast[i] - normal[i] * 0.75) <= FRAME * 1.5,
			"stage %d takes 0.75 times as long (%.3f vs %.3f)" % [i, fast[i], normal[i]]
		)


## Seconds a squeeze pimple spends unripe, ripe and overripe with `factor`.
func _stage_times(factor: float, seed_value: int = 99) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(_balancing, rng, Pimple.Kind.SQUEEZE, factor)
	var times: Array[float] = []
	var time := 0.0
	var last := pimple.state
	while pimple.state != Pimple.State.BURST and time < 60.0:
		pimple.advance(FRAME)
		time += FRAME
		if pimple.state != last:
			times.append(time)
			time = 0.0
			last = pimple.state
	pimple.free()
	return times


func _test_sore_spots() -> void:
	_check_eq(_balancing.sore_spot_time, 15.0, "sore spots heal after 15 s")
	var burst := _new_pimple(Pimple.State.OVERRIPE)
	var events := _record(burst)
	burst.advance(_balancing.overripe_time + 0.01)
	_check_eq(events, ["burst"], "burst for the sore spot test")
	var crushed := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	for i in 3:
		crushed.set_travel(90.0, 0.0)
		crushed.set_travel(0.0, 0.0)
	_check_eq(crushed.state, Pimple.State.CRUSHED, "crushed for the sore spot test")
	for pimple: Pimple in [burst, crushed]:
		var name: String = Pimple.State.keys()[pimple.state]
		_check(pimple.is_sore(), "%s: sore at once" % name)
		pimple.advance(14.9)
		_check(pimple.is_sore(), "%s: still sore at 14.9 s" % name)
		_check(not pimple.is_queued_for_deletion(), "%s: still there at 14.9 s" % name)
		pimple.advance(0.11)
		_check(not pimple.is_sore(), "%s: healed after 15 s" % name)
		_check(pimple.is_queued_for_deletion(), "%s: gone after 15 s" % name)
		pimple.free()
	# A messy pop leaves only a harmless spot.
	var messy := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	messy.set_travel(90.0, 0.0)
	messy.set_travel(0.0, 0.0)
	_pimple_step(messy)
	_pimple_step(messy)
	_check_eq(messy.state, Pimple.State.POPPED, "messy pop")
	_check(not messy.is_sore(), "a messy pop leaves no sore spot")
	messy.free()


func _test_spots_fade() -> void:
	var lifetime := _balancing.spot_time + _balancing.spot_fade_time
	_check(_balancing.spot_time > 0.0 and lifetime <= 10.0, "spots fade after a few seconds")
	var messy := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	messy.set_travel(90.0, 0.0)
	messy.set_travel(0.0, 0.0)
	_pimple_step(messy)
	_pimple_step(messy)
	messy.advance(_balancing.spot_time - 0.1)
	_check(not messy.is_queued_for_deletion(), "messy spot still there before fading")
	messy.advance(_balancing.spot_fade_time)
	_check(not messy.is_queued_for_deletion(), "messy spot fading")
	messy.advance(0.2)
	_check(messy.is_queued_for_deletion(), "messy spot gone after %.1f s" % lifetime)
	messy.free()
	var clean := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT])
	_pimple_step(clean)
	_pimple_step(clean)
	clean.advance(Pimple.CLEAN_MARK_TIME + 0.05)
	_check(clean.is_queued_for_deletion(), "a clean pop's mark goes quickly")
	clean.free()


## What the look is drawn from: progress, inflammation and the shiver before the
## last step.
func _test_look_values() -> void:
	var pimple := _pressed_pimple(Pimple.Kind.SQUEEZE, [LEFT, RIGHT], 3)
	_check_eq([pimple.progress(), pimple.inflammation()], [0.0, 0.0], "fresh: no swell")
	_check(not pimple.is_trembling(), "fresh: no shiver")
	_pimple_step(pimple)
	_check(is_equal_approx(pimple.progress(), 1.0 / 3.0), "one of three: a third")
	_check(not pimple.is_trembling(), "two left: no shiver yet")
	_pimple_step(pimple)
	_check(pimple.is_trembling(), "last step due: shivers")
	pimple.set_travel(90.0, 90.0)
	_check(is_equal_approx(pimple.inflammation(), 1.0 / 3.0), "one mistake: a third red")
	pimple.set_travel(0.0, 0.0)
	pimple.set_travel(90.0, 90.0)
	_check(is_equal_approx(pimple.inflammation(), 2.0 / 3.0), "two mistakes: two thirds red")
	pimple.free()
	# Every look draws without errors: each type and stage, held and not, with
	# mistakes, and the marks.
	var drawn: Array[Pimple] = []
	for kind: Pimple.Kind in Pimple.Kind.values():
		for stage: Pimple.State in [Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE]:
			for held in [false, true]:
				var one := _new_pimple(stage, kind)
				if kind != Pimple.Kind.BLACKHEAD:
					one.mistakes = 2
					one.steps_done = 1
				if held:
					one.begin_press()
					one.set_travel(30.0, 10.0, 0.3)
				drawn.append(one)
	var crushed := _pressed_pimple(Pimple.Kind.PULL, [LEFT])
	for i in 3:
		crushed.set_travel(90.0, 0.0)
		crushed.set_travel(0.0, 0.0)
	drawn.append(crushed)
	var popped := _pressed_pimple(Pimple.Kind.BOSS)
	for i in popped.steps_total():
		_pimple_step(popped)
	drawn.append(popped)
	await get_tree().process_frame
	await get_tree().process_frame
	for one in drawn:
		one.free()
