extends "res://tests/test_base.gd"
## Rules of a single pimple: judging, ripening, the types, the pressure ring.


func run_tests() -> void:
	_test_judge_edges()
	_test_release_edges()
	_test_auto_trigger()
	_test_unripe_never_pops()
	_test_ripening_pauses_while_pressing()
	_test_combo_multiplier()
	_test_ring_rotation()
	_test_blackhead_rules()
	_test_deep_rules()
	_test_boss_rules()
	_test_ripen_factor()


func _test_judge_edges() -> void:
	var outcome := Balancing.Outcome
	_check_eq(_balancing.judge(0.59), outcome.TOO_WEAK, "judge 0.59")
	_check_eq(_balancing.judge(0.60), outcome.PERFECT, "judge 0.60")
	_check_eq(_balancing.judge(0.85), outcome.PERFECT, "judge 0.85")
	_check_eq(_balancing.judge(0.86), outcome.TOO_HARD, "judge 0.86")
	_check_eq(_balancing.judge(1.0), outcome.TOO_HARD, "judge 1.0")


func _test_release_edges() -> void:
	var ripe := Pimple.State.RIPE
	_check_eq(_release(ripe, 0.59), "failed TOO_WEAK", "ripe released at 0.59")
	_check_eq(_release(ripe, 0.60), "popped PERFECT", "ripe released at 0.60")
	_check_eq(_release(ripe, 0.85), "popped PERFECT", "ripe released at 0.85")
	_check_eq(_release(ripe, 0.86), "popped TOO_HARD", "ripe released at 0.86")
	var overripe := Pimple.State.OVERRIPE
	_check_eq(_release(overripe, 0.59), "failed TOO_WEAK", "overripe released at 0.59")
	_check_eq(_release(overripe, 0.70), "popped PERFECT", "overripe released at 0.70")
	_check_eq(_release(overripe, 0.86), "popped TOO_HARD", "overripe released at 0.86")

	var pimple := _new_pimple(ripe)
	pimple.begin_press()
	pimple.pressure = 0.3
	pimple.release()
	_check_eq(pimple.state, ripe, "too weak: pimple stays ripe")
	pimple.free()


func _test_auto_trigger() -> void:
	for stage: Pimple.State in [Pimple.State.RIPE, Pimple.State.OVERRIPE]:
		var pimple := _new_pimple(stage)
		var events := _record(pimple)
		pimple.begin_press()
		var held := 0.0
		var triggered_at := -1.0
		while held < 3.0 and triggered_at < 0.0:
			pimple.advance(FRAME)
			held += FRAME
			if not events.is_empty():
				triggered_at = held
		var name: String = Pimple.State.keys()[stage]
		_check_eq(events, ["popped TOO_HARD"], "%s auto-trigger result" % name)
		_check(
			absf(triggered_at - _balancing.pressure_fill_time) <= FRAME * 1.5,
			"%s auto-trigger at pressure 1.0 (after %.3f s)" % [name, triggered_at]
		)
		pimple.free()


func _test_unripe_never_pops() -> void:
	var unripe := Pimple.State.UNRIPE
	for pressure in [0.0, 0.3, 0.59, 0.60, 0.7, 0.85, 0.86, 0.99]:
		_check_eq(_release(unripe, pressure), "failed UNRIPE", "unripe released at %s" % pressure)
	var pimple := _new_pimple(unripe)
	var events := _record(pimple)
	pimple.begin_press()
	for i in 200:
		pimple.advance(FRAME)
	_check_eq(events, ["failed UNRIPE"], "unripe auto-trigger at 1.0 does not pop")
	_check_eq(pimple.state, unripe, "unripe pimple stays unripe after release")
	pimple.free()


func _test_ripening_pauses_while_pressing() -> void:
	var pimple := _new_pimple(Pimple.State.OVERRIPE)
	var events := _record(pimple)
	pimple.begin_press()
	pimple.advance(1.4)
	pimple.pressure = 0.3
	pimple.release()
	pimple.advance(_balancing.overripe_time - 0.1)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "overripe timer paused while pressing")
	pimple.advance(0.2)
	_check_eq(pimple.state, Pimple.State.BURST, "overripe bursts after its time")
	_check_eq(events, ["failed TOO_WEAK", "burst"], "overripe signals")
	pimple.free()

	pimple = _new_pimple(Pimple.State.UNRIPE)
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


func _test_combo_multiplier() -> void:
	var expected := [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.0, 4.0]
	for streak in expected.size():
		var got := _balancing.combo_multiplier(streak)
		_check(
			is_equal_approx(got, expected[streak]), "multiplier for streak %d: %s" % [streak, got]
		)


func _test_ring_rotation() -> void:
	_check(Pimple.RING_RADIUS >= 110.0, "ring radius about 115 px (%s)" % Pimple.RING_RADIUS)
	var pimple := _new_pimple(Pimple.State.RIPE)
	var low := _balancing.perfect_min
	var high := _balancing.perfect_max
	var top := -PI / 2.0
	_check(is_equal_approx(pimple.ring_angle((low + high) / 2.0), top), "zone middle on top")
	_check(pimple.ring_angle(low) < top and pimple.ring_angle(high) > top, "zone around top")
	pimple.free()

	# The rotation follows the values in use, not fixed numbers.
	var other: Balancing = _balancing.duplicate()
	other.perfect_min = 0.3
	other.perfect_max = 0.5
	pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(other, _rng)
	_check(is_equal_approx(pimple.ring_angle(0.4), top), "other balancing: middle 0.4 on top")
	pimple.free()

	var boss := _new_pimple(Pimple.State.RIPE, Pimple.Kind.BOSS)
	for phase in _balancing.boss_phases():
		boss.hits_done = phase
		var middle := (
			(_balancing.boss_perfect_min[phase] + _balancing.boss_perfect_max[phase]) / 2.0
		)
		_check(
			is_equal_approx(boss.ring_angle(middle), top), "boss phase %d: middle on top" % phase
		)
	boss.free()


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
	pimple.advance(0.3)
	pimple.drag_to(start + Vector2(89, 0))
	_check_eq(pimple.state, Pimple.State.PRESSING, "blackhead: 89 px is not a swipe yet")
	pimple.advance(0.29)
	pimple.drag_to(start + Vector2(0, -90))
	_check_eq(events, ["popped PERFECT"], "blackhead: 90 px within 0.59 s swipes it out")
	pimple.free()

	pimple = _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	events = _record(pimple)
	pimple.begin_press(start)
	pimple.drag_to(start + Vector2(64, 64))
	_check_eq(events, ["popped PERFECT"], "blackhead: diagonal swipe of 90.5 px")
	pimple.free()

	pimple = _new_pimple(Pimple.State.RIPE, Pimple.Kind.BLACKHEAD)
	events = _record(pimple)
	pimple.begin_press(start)
	pimple.release()
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: release without swipe")
	_check_eq(pimple.state, Pimple.State.RIPE, "blackhead stays after a failed swipe")
	events.clear()
	pimple.begin_press(start)
	pimple.advance(0.59)
	_check_eq(events, [], "blackhead: held 0.59 s is still fine")
	pimple.advance(0.02)
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: held past 0.6 s fails")
	_check_eq(pimple.state, Pimple.State.RIPE, "blackhead stays after holding too long")
	pimple.drag_to(start + Vector2(200, 0))
	_check_eq(events, ["failed NO_SWIPE"], "blackhead: late swipe after the fail does nothing")
	_check_eq(pimple.pressure, 0.0, "blackhead builds no pressure")
	pimple.free()

	var normal := _new_pimple(Pimple.State.RIPE)
	events = _record(normal)
	normal.begin_press(start)
	normal.drag_to(start + Vector2(200, 0))
	_check_eq(normal.state, Pimple.State.PRESSING, "a swipe does nothing to a normal pimple")
	normal.free()


func _test_deep_rules() -> void:
	var deep := Pimple.Kind.DEEP
	var pimple := _new_pimple(Pimple.State.UNRIPE, deep)
	var stages: Array[Pimple.State] = [pimple.state]
	for i in int(30.0 / FRAME):
		pimple.advance(FRAME)
		if pimple.state != stages.back():
			stages.append(pimple.state)
	var expected: Array[Pimple.State] = [
		Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE, Pimple.State.BURST
	]
	_check_eq(stages, expected, "deep one ripens and bursts like a normal one")
	pimple.free()

	_check_eq(_presses(deep, Pimple.State.UNRIPE, [0.7]), ["failed UNRIPE"], "deep unripe")
	_check_eq(
		_presses(deep, Pimple.State.RIPE, [0.7, 0.7]),
		["hit 1", "popped PERFECT"],
		"deep: two perfect presses pop it"
	)
	_check_eq(
		_presses(deep, Pimple.State.RIPE, [0.7, 0.3, 0.7, 0.7]),
		["hit 1", "failed TOO_WEAK", "hit 1", "popped PERFECT"],
		"deep: too weak resets it to two"
	)
	_check_eq(_presses(deep, Pimple.State.RIPE, [0.9]), ["popped TOO_HARD"], "deep: too hard pops")
	_check_eq(
		_presses(deep, Pimple.State.RIPE, [0.7, 0.9]),
		["hit 1", "popped TOO_HARD"],
		"deep: too hard after a hit pops"
	)

	pimple = _new_pimple(Pimple.State.OVERRIPE, deep)
	var events := _record(pimple)
	_press_at(pimple, 0.7)
	_check_eq(events, ["hit 1"], "deep overripe: first perfect press")
	_check_eq(pimple.hits_done, 1, "deep: one hit counted")
	_check_eq(pimple.state, Pimple.State.RIPE, "deep: back to ripe after the first hit")
	pimple.advance(_balancing.ripe_time_min - 0.1)
	_check_eq(pimple.state, Pimple.State.RIPE, "deep: ripe timer started again")
	pimple.advance(_balancing.ripe_time_max - _balancing.ripe_time_min + 0.2)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "deep: overripe after the new ripe time")
	pimple.advance(_balancing.overripe_time + 0.1)
	_check_eq(events, ["hit 1", "burst"], "deep: bursts after a hit if left alone")
	pimple.free()

	pimple = _new_pimple(Pimple.State.RIPE, deep)
	events = _record(pimple)
	pimple.begin_press()
	for i in 200:
		pimple.advance(FRAME)
	_check_eq(events, ["popped TOO_HARD"], "deep: auto-trigger at 1.0 pops too hard")
	pimple.free()


func _test_boss_rules() -> void:
	var boss := Pimple.Kind.BOSS
	var pimple := _new_pimple(Pimple.State.RIPE, boss)
	var events := _record(pimple)
	_check_eq(pimple.hits_needed(), 3, "boss has three phases")
	for i in int(120.0 / 0.5):
		pimple.advance(0.5)
	_check_eq(pimple.state, Pimple.State.RIPE, "boss does not ripen or burst in 120 s")
	_check_eq(events, [], "boss sends nothing by itself")
	_check(pimple.touch_radius() > Pimple.TOUCH_RADIUS, "boss has a bigger touch area")
	pimple.free()

	var zones := [[0.60, 0.85], [0.65, 0.83], [0.70, 0.80]]
	_check_eq(_balancing.boss_phases(), zones.size(), "boss zones for three phases")
	for phase in zones.size():
		var low: float = zones[phase][0]
		var high: float = zones[phase][1]
		_check_eq(_balancing.boss_perfect_min[phase], low, "boss phase %d from" % (phase + 1))
		_check_eq(_balancing.boss_perfect_max[phase], high, "boss phase %d to" % (phase + 1))
		var cases := {
			low - 0.01: "failed TOO_WEAK",
			low: "hit",
			high: "hit",
			high + 0.01: "failed TOO_HARD",
		}
		for pressure: float in cases:
			pimple = _new_pimple(Pimple.State.RIPE, boss)
			pimple.hits_done = phase
			events = _record(pimple)
			_press_at(pimple, pressure)
			var got := events[0] if not events.is_empty() else ""
			var expected: String = cases[pressure]
			if expected == "hit":
				expected = "hit %d" % (phase + 1) if phase < 2 else "popped PERFECT"
			_check_eq(got, expected, "boss phase %d released at %.2f" % [phase + 1, pressure])
			if expected.begins_with("failed"):
				_check_eq(pimple.hits_done, phase, "boss: phase stays after a miss")
				_check_eq(pimple.state, Pimple.State.RIPE, "boss: no pop after a miss")
			pimple.free()

	_check_eq(
		_presses(boss, Pimple.State.RIPE, [0.7, 0.75, 0.75]),
		["hit 1", "hit 2", "popped PERFECT"],
		"boss: three perfect presses pop it"
	)
	_check_eq(
		_presses(boss, Pimple.State.RIPE, [0.7, 0.9, 0.3, 0.75, 0.75]),
		["hit 1", "failed TOO_HARD", "failed TOO_WEAK", "hit 2", "popped PERFECT"],
		"boss: misses keep the phase"
	)
	pimple = _new_pimple(Pimple.State.RIPE, boss)
	events = _record(pimple)
	pimple.begin_press()
	for i in 200:
		pimple.advance(FRAME)
	_check_eq(events, ["failed TOO_HARD"], "boss: auto-trigger at 1.0 does not pop")
	pimple.free()


func _test_ripen_factor() -> void:
	var normal := _stage_times(1.0)
	var fast := _stage_times(0.75)
	_check_eq(fast.size(), 3, "factor 0.75: all three stages seen")
	for i in mini(normal.size(), fast.size()):
		_check(
			absf(fast[i] - normal[i] * 0.75) <= FRAME * 1.5,
			"stage %d takes 0.75 times as long (%.3f vs %.3f)" % [i, fast[i], normal[i]]
		)


## Seconds a normal pimple spends unripe, ripe and overripe with `factor`.
func _stage_times(factor: float) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
	pimple.setup(_balancing, rng, Pimple.Kind.NORMAL, factor)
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
