extends "res://tests/test_base.gd"
## Rules of a single pimple (PLAN.md phase 6): side pressure from each thumb, the
## progress (balanced, limited rate, up to the weaker side), lopsided and too hard,
## irritation and crushing, clean and irritated pops, uneven growth, the sections
## and shifts of the deep one and the boss, lifting, frame-rate independence;
## ripening, the types, sore spots and marks. The pimple is driven directly
## (begin_press, set_travel, advance).

const SQUEEZE := Balancing.Motion.SQUEEZE
const PULL := Balancing.Motion.PULL
## Small float steps for checks at an edge.
const EPS := 0.001


func run_tests() -> void:
	_test_values()
	_test_side_pressure()
	_test_progress()
	_test_balance_edge()
	_test_too_hard_edge()
	_test_irritation()
	_test_crush()
	_test_boss_never_crushed()
	_test_clean_threshold()
	_test_uneven()
	_test_uneven_per_level()
	_test_deep()
	_test_boss_sections()
	_test_lifting()
	_test_frame_rate()
	_test_unripe()
	_test_ripening()
	_test_ripening_times()
	_test_frozen()
	_test_targets()
	_test_combo_multiplier()
	_test_blackhead_rules()
	_test_ripen_factor()
	_test_sore_spots()
	_test_spots_fade()
	await _test_look()


## A ripe pimple of `kind`, pressed, grown evenly unless `lead` says otherwise.
func _pressed(kind: Pimple.Kind = Pimple.Kind.SQUEEZE, lead: float = 0.0) -> Pimple:
	var pimple := _new_pimple(Pimple.State.RIPE, kind, lead)
	pimple.begin_press()
	return pimple


## Holds the travel for `seconds` in frames.
func _hold(pimple: Pimple, left: float, right: float, seconds: float, frame: float = FRAME) -> void:
	var time := 0.0
	while time < seconds - frame * 0.5 and pimple.state == Pimple.State.PRESSING:
		pimple.set_travel(left, right)
		pimple.advance(frame)
		time += frame


func _near(a: float, b: float, tolerance: float = 0.0005) -> bool:
	return absf(a - b) <= tolerance


func _test_values() -> void:
	var values := [
		_balancing.squeeze_full_travel,
		_balancing.pull_full_travel,
		_balancing.balance_limit,
		_balancing.boss_balance_limit,
		_balancing.too_hard_margin,
		_balancing.irritation_rate,
		_balancing.irritation_decay,
		_balancing.aua_full_irritation,
	]
	print("  side pressure values: ", values)
	_check(
		_balancing.squeeze_full_travel > 0.0 and _balancing.pull_full_travel > 0.0, "full travel"
	)
	_check(
		_balancing.boss_balance_limit < _balancing.balance_limit, "the boss takes less lopsidedness"
	)
	_check(_near(_balancing.clean_irritation, 1.0 / 3.0, 0.001), "clean below a third")
	_check(
		(
			_balancing.give_time < _balancing.deep_give_time
			and _balancing.deep_give_time < _balancing.boss_give_time
		),
		"deep one and boss give more slowly"
	)
	_check_eq(_balancing.deep_sections, [SQUEEZE, PULL], "deep one: squeeze, then pull")
	_check_eq(_balancing.boss_sections, [SQUEEZE, PULL], "boss: squeeze, then pull")
	_check_eq(_balancing.deep_shifts.size(), 1, "deep one shifts once")
	_check(_balancing.boss_shifts.size() >= 2, "boss shifts several times")
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.PULL]:
		var pimple := _new_pimple(Pimple.State.RIPE, kind)
		var motion := SQUEEZE if kind == Pimple.Kind.SQUEEZE else PULL
		_check_eq(pimple.sections, [motion], "%s: one section" % Pimple.Kind.keys()[kind])
		_check_eq(pimple.shifts, [], "no shifts")
		pimple.free()


## Each side's pressure follows its own thumb, both ways, for squeeze and pull.
func _test_side_pressure() -> void:
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.PULL]:
		var name: String = Pimple.Kind.keys()[kind]
		var pimple := _pressed(kind)
		var full := pimple.full_travel()
		var expected_full := (
			_balancing.squeeze_full_travel
			if kind == Pimple.Kind.SQUEEZE
			else _balancing.pull_full_travel
		)
		_check_eq(full, expected_full, "%s: full travel" % name)
		_check_eq([pimple.pressure_left, pimple.pressure_right], [0.0, 0.0], "%s: at rest" % name)
		pimple.set_travel(full * 0.25, 0.0)
		_check(_near(pimple.pressure_left, 0.25), "%s: left follows its thumb" % name)
		_check_eq(pimple.pressure_right, 0.0, "%s: right stays" % name)
		pimple.set_travel(full * 0.25, full * 0.6)
		_check(_near(pimple.pressure_right, 0.6), "%s: right follows its thumb" % name)
		_check(_near(pimple.pressure_left, 0.25), "%s: left unchanged" % name)
		pimple.set_travel(full * 0.1, full * 0.6)
		_check(_near(pimple.pressure_left, 0.1), "%s: thumb back, pressure back" % name)
		pimple.set_travel(-full * 0.5, full * 2.0)
		_check_eq(pimple.pressure_left, 0.0, "%s: the wrong way gives none" % name)
		_check_eq(pimple.pressure_right, 1.0, "%s: never above 1" % name)
		pimple.set_travel(full, full)
		_check_eq([pimple.pressure_left, pimple.pressure_right], [1.0, 1.0], "%s: full" % name)
		pimple.free()


func _test_progress() -> void:
	var pimple := _pressed()
	var rate := 1.0 / _balancing.give_time
	# Both at 0.6 at once: progress rises at the limited rate.
	var full := pimple.full_travel()
	_hold(pimple, full * 0.6, full * 0.6, 0.5)
	_check(
		_near(pimple.progress, 0.5 * rate, 0.002), "rises at 1/give_time (%.3f)" % pimple.progress
	)
	_hold(pimple, full * 0.6, full * 0.6, 1.0)
	_check(_near(pimple.progress, 0.6), "stops at the side pressure (%.3f)" % pimple.progress)
	# Up to the weaker side.
	_hold(pimple, full * 0.9, full * 0.7, 1.0)
	_check(_near(pimple.progress, 0.7), "up to the weaker side (%.3f)" % pimple.progress)
	# Never falls: thumbs back, thumbs off.
	_hold(pimple, 0.0, 0.0, 1.0)
	_check(_near(pimple.progress, 0.7), "thumbs back: progress stays")
	# Not while lopsided.
	_hold(pimple, full * 1.0, full * 0.6, 1.0)
	_check(_near(pimple.progress, 0.7), "lopsided (1.0 vs 0.6): no progress")
	pimple.free()
	# The same with pull; full travel pops it in about the give time.
	pimple = _pressed(Pimple.Kind.PULL)
	var events := _record(pimple)
	full = pimple.full_travel()
	_hold(pimple, full, full, _balancing.give_time - 0.05)
	_check_eq(pimple.state, Pimple.State.PRESSING, "pull: not before the give time")
	_hold(pimple, full, full, 0.1)
	_check_eq(events, ["irritated", "popped irritated"], "pull: full at once pops, irritated")
	pimple.free()
	# Calmly a little ahead of the progress: pops clean, no faster than the give time.
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.PULL]:
		pimple = _pressed(kind)
		events = _record(pimple)
		var time := _work_pimple(pimple)
		_check_eq(events, ["popped clean"], "%s: calm work pops clean" % Pimple.Kind.keys()[kind])
		_check(time >= _balancing.give_time - FRAME, "not faster than the give time (%.2f)" % time)
		_check(time < _balancing.give_time + 0.5, "about the give time (%.2f)" % time)
		pimple.free()


func _test_balance_edge() -> void:
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.BOSS]:
		var name: String = Pimple.Kind.keys()[kind]
		var limit := (
			_balancing.boss_balance_limit if kind == Pimple.Kind.BOSS else _balancing.balance_limit
		)
		var pimple := _pressed(kind)
		pimple.lead = 0.0
		var full := pimple.full_travel()
		pimple.set_travel(full * (0.35 + limit), full * 0.35)
		_check(not pimple.lopsided, "%s: difference %.2f is balanced" % [name, limit])
		_hold(pimple, full * (0.35 + limit), full * 0.35, 0.2)
		_check(pimple.progress > 0.0, "%s: progress at the limit" % name)
		var before := pimple.progress
		pimple.set_travel(full * (0.35 + limit + EPS), full * 0.35)
		_check(pimple.lopsided, "%s: difference %.3f is lopsided" % [name, limit + EPS])
		_hold(pimple, full * (0.35 + limit + EPS), full * 0.35, 0.2)
		_check_eq(pimple.progress, before, "%s: no progress over the limit" % name)
		# Mirrored: the right side ahead.
		pimple.set_travel(full * 0.35, full * (0.35 + limit + EPS))
		_check(pimple.lopsided, "%s: right ahead, lopsided" % name)
		pimple.free()


func _test_too_hard_edge() -> void:
	var margin := _balancing.too_hard_margin
	var pimple := _pressed()
	var full := pimple.full_travel()
	pimple.set_travel(full * margin, full * margin)
	_check(not pimple.too_hard, "progress 0, pressure %.2f: not too hard" % margin)
	pimple.advance(FRAME)
	_check_eq(pimple.irritation, 0.0, "at the edge: no irritation")
	pimple.free()
	pimple = _pressed()
	pimple.set_travel(full * (margin + EPS), full * (margin + EPS))
	_check(pimple.too_hard, "progress 0, pressure %.3f: too hard" % (margin + EPS))
	pimple.free()
	# Relative to the progress: at progress 0.5, 0.9 is fine and 0.91 is not.
	pimple = _pressed()
	pimple.progress = 0.5
	pimple.set_travel(full * 0.9, full * 0.9)
	_check(not pimple.too_hard, "progress 0.5, pressure 0.9: fine")
	pimple.set_travel(full * 0.91, full * 0.91)
	_check(pimple.too_hard, "progress 0.5, pressure 0.91: too hard")
	# One side is enough.
	pimple.set_travel(full * 0.91, full * 0.8)
	_check(pimple.too_hard, "one side too far is too hard")
	pimple.free()


## Irritation rises with the excess (x rate per second), falls when worked well
## and when not held.
func _test_irritation() -> void:
	var rate := _balancing.irritation_rate
	var margin := _balancing.too_hard_margin
	for excess: float in [0.1, 0.2]:
		var pimple := _pressed()
		var full := pimple.full_travel()
		# Too hard by `excess`; hold the progress at 0 by keeping one side... both equal
		# would let the progress rise, so the excess shrinks; measure over a short time.
		pimple.set_travel(full * (margin + excess), full * (margin + excess))
		pimple.advance(0.01)
		_check(
			_near(pimple.irritation, excess * rate * 0.01, 0.0002),
			"too hard by %.1f: %.4f in 0.01 s" % [excess, pimple.irritation]
		)
		pimple.free()
	for excess: float in [0.1, 0.2]:
		# Lopsided by `excess`: the progress cannot rise, so the excess stays.
		var pimple := _pressed()
		var full := pimple.full_travel()
		var left := _balancing.balance_limit + excess
		pimple.progress = 0.0
		_hold(pimple, full * minf(left, margin), 0.0, 1.0)
		var expected := minf(left, margin) - _balancing.balance_limit
		# Pressure under the too hard margin, so only the lopsided excess counts.
		_check(
			_near(pimple.irritation, expected * rate, 0.002),
			"lopsided by %.2f for 1 s: %.3f" % [expected, pimple.irritation]
		)
		pimple.free()
	var pimple := _pressed()
	var full := pimple.full_travel()
	pimple.irritation = 0.5
	pimple.peak_irritation = 0.5
	_hold(pimple, full * 0.2, full * 0.2, 1.0)
	_check(
		_near(pimple.irritation, 0.5 - _balancing.irritation_decay, 0.002),
		"worked well: falls 0.1/s"
	)
	pimple.cancel_press()
	pimple.advance(2.0)
	_check(
		_near(pimple.irritation, 0.5 - 3.0 * _balancing.irritation_decay, 0.002), "not held: falls"
	)
	pimple.advance(10.0)
	_check_eq(pimple.irritation, 0.0, "never below 0")
	_check_eq(pimple.peak_irritation, 0.5, "the peak stays")
	pimple.free()
	# hurt carries the rise: the game turns it into Aua.
	pimple = _pressed()
	var hurt := [0.0]
	pimple.hurt.connect(func(amount: float) -> void: hurt[0] += amount)
	_hold(pimple, full * (margin + 0.2), full * (margin + 0.2), 0.3)
	_check(_near(hurt[0], pimple.irritation, 0.0001), "hurt adds up to the irritation")
	pimple.free()


func _test_crush() -> void:
	var pimple := _pressed()
	var events := _record(pimple)
	var full := pimple.full_travel()
	pimple.irritation = 0.99
	pimple.peak_irritation = 0.99
	_hold(pimple, full, full, 0.5)
	_check_eq(events, ["crushed"], "full irritation crushes it")
	_check_eq(pimple.state, Pimple.State.CRUSHED, "crushed")
	_check(pimple.is_sore(), "a crushed one is a sore spot")
	pimple.free()
	# From 0, too hard all the way.
	pimple = _pressed()
	events = _record(pimple)
	_hold(pimple, full, 0.0, 10.0)
	_check_eq(events, ["irritated", "crushed"], "one thumb all the way in: irritated, crushed")
	pimple.free()


func _test_boss_never_crushed() -> void:
	var pimple := _pressed(Pimple.Kind.BOSS)
	pimple.lead = 0.0
	var events := _record(pimple)
	var hurt := [0.0]
	pimple.hurt.connect(func(amount: float) -> void: hurt[0] += amount)
	var full := pimple.full_travel()
	_hold(pimple, full, 0.0, 10.0)
	_check_eq(pimple.state, Pimple.State.PRESSING, "boss: never crushed")
	_check_eq(pimple.irritation, 1.0, "boss: irritation at most 1")
	_check(hurt[0] > 2.0, "boss: keeps hurting at full irritation (%.2f)" % hurt[0])
	_check_eq(events, ["irritated"], "boss: only irritated")
	pimple.free()


## Clean while the irritation stayed below a third, irritated from a third on.
func _test_clean_threshold() -> void:
	var threshold := _balancing.clean_irritation
	for peak: float in [threshold - EPS, threshold]:
		var pimple := _pressed()
		var events := _record(pimple)
		pimple.irritation = peak
		pimple.peak_irritation = peak
		_work_pimple(pimple)
		var clean := peak < threshold
		_check_eq(pimple.pop_clean, clean, "peak %.4f: clean %s" % [peak, clean])
		_check_eq(events.back(), "popped " + ("clean" if clean else "irritated"), "pop signal")
		pimple.free()
	# The irritation falls again, but the peak counts.
	var pimple := _pressed()
	var full := pimple.full_travel()
	var events := _record(pimple)
	while pimple.peak_irritation < threshold:
		pimple.set_travel(full, full)
		pimple.advance(FRAME)
	_check_eq(events, ["irritated"], "irritated is sent when the third is passed")
	_hold(pimple, 0.0, 0.0, 5.0)
	_check(pimple.irritation < threshold, "irritation fell below a third again")
	_work_pimple(pimple)
	_check_eq(events, ["irritated", "popped irritated"], "still an irritated pop, irritated once")
	pimple.free()


## Uneven growth: the thick side has a lead; catching up with the other thumb and
## then working both evenly pops it clean, moving both thumbs equally irritates it.
func _test_uneven() -> void:
	for lead: float in [0.4, -0.4]:
		var name := "lead %.1f" % lead
		var pimple := _new_pimple(Pimple.State.RIPE, Pimple.Kind.SQUEEZE, lead)
		_check(_near(pimple.pressure_left, maxf(lead, 0.0)), "%s: thick side shows at rest" % name)
		_check(_near(pimple.pressure_right, maxf(-lead, 0.0)), "%s: thin side at rest" % name)
		pimple.begin_press()
		var events := _record(pimple)
		_check(pimple.lopsided, "%s: gripped, lopsided until it catches up" % name)
		_hold(pimple, 0.0, 0.0, 1.0)
		_check_eq(pimple.irritation, 0.0, "%s: the resting thick side does not hurt" % name)
		_check_eq(pimple.progress, 0.0, "%s: no progress before catching up" % name)
		# The thin side catches up, then both evenly.
		_work_pimple(pimple)
		_check_eq(events, ["popped clean"], "%s: catching up first pops clean" % name)
		pimple.free()
		# Both thumbs equally: the egg stays, it gets irritated.
		pimple = _pressed(Pimple.Kind.SQUEEZE, lead)
		events = _record(pimple)
		var full := pimple.full_travel()
		var time := 0.0
		while pimple.state == Pimple.State.PRESSING and time < 20.0:
			var same := minf(time / 3.0, 1.0) * full
			pimple.set_travel(same, same)
			pimple.advance(FRAME)
			time += FRAME
		_check(
			events.has("irritated"), "%s: both thumbs equally gets irritated %s" % [name, events]
		)
		_check(not events.has("popped clean"), "%s: no clean pop that way" % name)
		pimple.free()


## Share and lead range per level; the deep one and the boss always grew unevenly.
func _test_uneven_per_level() -> void:
	var ranges := {"face": [0.2, 0.35, 0.33], "back": [0.25, 0.45, 0.6], "chest": [0.25, 0.45, 0.6]}
	for level: LevelData in GameState.levels:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var uneven := 0
		var count := 600
		var lows := INF
		var highs := 0.0
		var sides := 0
		for i in count:
			var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
			var kind := Pimple.Kind.SQUEEZE if i % 2 == 0 else Pimple.Kind.PULL
			pimple.setup(_balancing, rng, kind, level)
			if pimple.lead != 0.0:
				uneven += 1
				lows = minf(lows, absf(pimple.lead))
				highs = maxf(highs, absf(pimple.lead))
				sides += 1 if pimple.lead > 0.0 else 0
			pimple.free()
		var share := float(uneven) / count
		print("  %s: uneven %.2f, lead %.2f-%.2f" % [level.id, share, lows, highs])
		_check(absf(share - level.uneven_share) < 0.06, "%s: uneven share %.2f" % [level.id, share])
		_check(
			lows >= level.uneven_lead_min and highs <= level.uneven_lead_max,
			"%s: lead in range" % level.id
		)
		_check(sides > uneven / 4 and sides < uneven * 3 / 4, "%s: both sides" % level.id)
		for kind: Pimple.Kind in [Pimple.Kind.DEEP, Pimple.Kind.BOSS]:
			var always := true
			for i in 40:
				var pimple: Pimple = load(PIMPLE_SCENE).instantiate()
				pimple.setup(_balancing, rng, kind, level)
				always = always and absf(pimple.lead) >= level.uneven_lead_min
				pimple.free()
			_check(always, "%s: %s always uneven" % [level.id, Pimple.Kind.keys()[kind]])
		var blackhead: Pimple = load(PIMPLE_SCENE).instantiate()
		blackhead.setup(_balancing, rng, Pimple.Kind.BLACKHEAD, level)
		_check_eq(blackhead.lead, 0.0, "blackheads have no sides")
		blackhead.free()
	var face: LevelData = GameState.levels[0]
	var back: LevelData = GameState.levels[1]
	_check(face.uneven_share < 0.5 and back.uneven_share > 0.5, "face: few uneven, back: most")
	_check(face.uneven_lead_max < back.uneven_lead_max, "face: lighter than back")
	_check(
		face.uneven_lead_min > _balancing.balance_limit,
		"even a light one is lopsided when worked evenly"
	)
	for level: LevelData in GameState.levels:
		_check_eq(level.uneven_share, ranges[level.id][2], "%s: uneven share value" % level.id)


## The deep one: squeeze until the head is out, then pull until it pops; on the
## way the thick side moves over once.
func _test_deep() -> void:
	var pimple := _pressed(Pimple.Kind.DEEP, 0.4)
	var events := _record(pimple)
	_check_eq(pimple.current_motion(), SQUEEZE, "deep: squeeze first")
	_check_eq(pimple.full_travel(), _balancing.squeeze_full_travel, "deep: squeeze travel")
	var time := 0.0
	while pimple.section == 0 and time < 20.0:
		var want := minf(pimple.progress + 0.2, 1.0)
		pimple.set_travel(_travel_for(pimple, want, 0.4), _travel_for(pimple, want))
		pimple.advance(FRAME)
		time += FRAME
	_check_eq(events, ["section 1"], "deep: head out, section 1")
	_check(
		time >= _balancing.deep_give_time - FRAME,
		"deep: squeeze section takes its time (%.2f)" % time
	)
	_check_eq(pimple.current_motion(), PULL, "deep: now pull")
	_check_eq(pimple.full_travel(), _balancing.pull_full_travel, "deep: pull travel")
	_check_eq(pimple.progress, 0.0, "deep: section progress starts again")
	_check_eq([pimple.travel_left, pimple.travel_right], [0.0, 0.0], "deep: travel starts anew")
	_check(_near(pimple.total_progress, 0.5), "deep: half way")
	# Pull until the shift.
	var shift_at: float = _balancing.deep_shifts[0]
	var lead_before := pimple.lead
	while not events.has("shifted") and time < 40.0:
		var want := minf(pimple.progress + 0.2, 1.0)
		pimple.set_travel(
			_travel_for(pimple, want, maxf(pimple.lead, 0.0)),
			_travel_for(pimple, want, maxf(-pimple.lead, 0.0))
		)
		pimple.advance(FRAME)
		time += FRAME
	_check_eq(events, ["section 1", "shifted"], "deep: shifts")
	_check(
		_near(pimple.total_progress, shift_at, 0.02), "deep: shift at %.2f" % pimple.total_progress
	)
	_check(pimple.shifting, "deep: the content is moving")
	# Thumbs held where they were: the lead moves over within the shift time.
	var left := pimple.travel_left
	var right := pimple.travel_right
	_hold(pimple, left, right, _balancing.shift_time * 0.5)
	_check(
		absf(pimple.lead) < 0.05,
		"deep: half way through the shift it is round (%.2f)" % pimple.lead
	)
	_hold(pimple, left, right, _balancing.shift_time * 0.5 + 0.05)
	_check(_near(pimple.lead, -lead_before), "deep: the thick side is now the other one")
	_check(not pimple.shifting, "deep: shift over")
	_check(pimple.lopsided, "deep: thumbs that stayed put are lopsided now")
	_check(pimple.irritation > 0.0, "deep: not following the shift irritates")
	_check_eq(pimple.shifts, [], "deep: no more shifts")
	# Following it: pops.
	_work_pimple(pimple)
	_check_eq(
		events.back(), "popped clean" if pimple.pop_clean else "popped irritated", "deep pops"
	)
	_check_eq(pimple.state, Pimple.State.POPPED, "deep: popped after the pull")
	pimple.free()
	# A calm hand that follows the shift at once pops it clean.
	pimple = _pressed(Pimple.Kind.DEEP, -0.3)
	events = _record(pimple)
	_work_pimple(pimple, 0.2, 30.0)
	_check_eq(events, ["section 1", "shifted", "popped clean"], "deep: followed, clean")
	pimple.free()


func _test_boss_sections() -> void:
	var pimple := _pressed(Pimple.Kind.BOSS, 0.25)
	var events := _record(pimple)
	var time := _work_pimple(pimple, 0.15, 60.0)
	var expected: Array[String] = []
	var shifts_in_squeeze := _balancing.boss_shifts.filter(func(at: float) -> bool: return at < 0.5)
	for i in shifts_in_squeeze.size():
		expected.append("shifted")
	expected.append("section 1")
	for i in _balancing.boss_shifts.size() - shifts_in_squeeze.size():
		expected.append("shifted")
	expected.append("popped clean")
	_check_eq(events, expected, "boss: shifts, squeeze then pull, pops clean when followed")
	_check(time >= 2.0 * _balancing.boss_give_time - FRAME, "boss: gives slowly (%.2f s)" % time)
	_check_eq(pimple.full_travel(), _balancing.pull_full_travel, "boss: ends pulling")
	pimple.free()


## Lifting keeps the progress, drops the side pressure (a thick side keeps its lead).
func _test_lifting() -> void:
	var pimple := _pressed(Pimple.Kind.SQUEEZE, 0.3)
	var full := pimple.full_travel()
	_hold(pimple, 0.3 * full, 0.6 * full, 1.0)
	var progress := pimple.progress
	_check(progress > 0.4, "some progress before lifting (%.2f)" % progress)
	pimple.release()
	_check_eq(pimple.state, Pimple.State.RIPE, "lifted: ripe again")
	_check_eq(pimple.progress, progress, "lifted: progress stays")
	_check_eq([pimple.pressure_left, pimple.pressure_right], [0.3, 0.0], "lifted: only the lead")
	pimple.advance(5.0)
	_check_eq(pimple.progress, progress, "lifted for 5 s: progress stays")
	_check(pimple.begin_press(), "grip again")
	_check_eq([pimple.travel_left, pimple.travel_right], [0.0, 0.0], "grip again: thumbs at rest")
	_work_pimple(pimple)
	_check_eq(pimple.state, Pimple.State.POPPED, "goes on where it stopped")
	pimple.free()


## The same hand movement at 30 and 120 steps per second ends the same way: a
## hand that only follows the clock (not the frames), lopsided and too hard at times.
func _test_frame_rate() -> void:
	for kind: Pimple.Kind in [Pimple.Kind.SQUEEZE, Pimple.Kind.DEEP]:
		var name: String = Pimple.Kind.keys()[kind]
		var results: Array = []
		for rate: float in [30.0, 60.0, 120.0]:
			results.append(_scripted_hand(kind, 1.0 / rate))
		print("  %s at 30/60/120: %s" % [name, results])
		for i in [0, 2]:
			var a: Array = results[i]
			var b: Array = results[1]
			_check(absf(a[0] - b[0]) < 0.1, "%s: same duration (%.3f vs %.3f)" % [name, a[0], b[0]])
			_check(
				absf(a[1] - b[1]) < 0.01,
				"%s: same irritation at 2 s (%.4f vs %.4f)" % [name, a[1], b[1]]
			)
			_check(absf(a[2] - b[2]) < 0.01, "%s: same peak (%.4f vs %.4f)" % [name, a[2], b[2]])
			_check(absf(a[3] - b[3]) < 0.02, "%s: same pain (%.4f vs %.4f)" % [name, a[3], b[3]])
			_check_eq(a[4], b[4], "%s: same events" % name)
		_check(results[1][2] > 0.05, "%s: the hand did irritate it (%.3f)" % [name, results[1][2]])


## Works a pimple of `kind` with a clock-driven hand at `frame` seconds per step;
## returns [duration, irritation at 2 s, peak, summed hurt, events].
func _scripted_hand(kind: Pimple.Kind, frame: float) -> Array:
	var pimple := _pressed(kind, 0.0)
	var events := _record(pimple)
	var hurt := [0.0]
	pimple.hurt.connect(func(amount: float) -> void: hurt[0] += amount)
	var time := 0.0
	var section_start := 0.0
	var section := 0
	var at_2 := 0.0
	while pimple.state == Pimple.State.PRESSING and time < 30.0:
		if pimple.section != section:
			section = pimple.section
			section_start = time
		var t := time - section_start
		var base := clampf(t / 3.0, 0.0, 1.0)
		var left := clampf(base + 0.35 * sin(t * 2.3), 0.0, 1.0) * pimple.full_travel()
		var right := minf(base * 1.5, 1.0) * pimple.full_travel()
		pimple.set_travel(left, right)
		pimple.advance(frame)
		time += frame
		if time <= 2.0 + frame * 0.5:
			at_2 = pimple.irritation
	var result := [time, at_2, pimple.peak_irritation, hurt[0], events]
	pimple.free()
	return result


## Unripe pimples cannot be pressed; travel does nothing.
func _test_unripe() -> void:
	var pimple := _new_pimple(Pimple.State.UNRIPE)
	_check(not pimple.ripe, "unripe is not ripe")
	_check(not pimple.begin_press(), "unripe cannot be pressed")
	pimple.set_travel(60.0, 60.0)
	pimple.advance(5.0)
	_check_eq([pimple.progress, pimple.irritation], [0.0, 0.0], "travel does nothing")
	pimple.free()
	for stage: Pimple.State in [Pimple.State.RIPE, Pimple.State.OVERRIPE]:
		var one := _new_pimple(stage)
		_check(one.ripe and one.begin_press(), "%s can be pressed" % Pimple.State.keys()[stage])
		one.free()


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
	pimple.begin_press()
	_work_pimple(pimple)
	_check_eq(pimple.state, Pimple.State.POPPED, "frozen: the thumb work still works")
	pimple.free()
	var sore := _new_pimple(Pimple.State.RIPE)
	sore.set_stage(Pimple.State.BURST)
	sore.frozen = true
	sore.advance(60.0)
	_check(sore.is_sore() and not sore.is_queued_for_deletion(), "frozen sore spot never heals")
	sore.free()


## Target circles run out by themselves.
func _test_targets() -> void:
	var pimple := _pressed()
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
	var level := LevelData.new()
	level.ripen_time_factor = factor
	pimple.setup(_balancing, rng, Pimple.Kind.SQUEEZE, level)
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
	var crushed := _pressed()
	_hold(crushed, crushed.full_travel(), 0.0, 10.0)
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
	# An irritated pop leaves only a harmless spot.
	var irritated := _pressed()
	irritated.peak_irritation = 0.5
	_work_pimple(irritated)
	_check_eq(irritated.state, Pimple.State.POPPED, "irritated pop")
	_check(not irritated.is_sore(), "an irritated pop leaves no sore spot")
	irritated.free()


func _test_spots_fade() -> void:
	var lifetime := _balancing.spot_time + _balancing.spot_fade_time
	_check(_balancing.spot_time > 0.0 and lifetime <= 10.0, "spots fade after a few seconds")
	var irritated := _pressed()
	irritated.peak_irritation = 0.5
	_work_pimple(irritated)
	irritated.advance(_balancing.spot_time - 0.1)
	_check(not irritated.is_queued_for_deletion(), "smear still there before fading")
	irritated.advance(_balancing.spot_fade_time)
	_check(not irritated.is_queued_for_deletion(), "smear fading")
	irritated.advance(0.2)
	_check(irritated.is_queued_for_deletion(), "smear gone after %.1f s" % lifetime)
	irritated.free()
	var clean := _pressed()
	_work_pimple(clean)
	_check(clean.pop_clean, "clean pop for the crater")
	clean.advance(PimpleLook.CLEAN_MARK_TIME - 0.05)
	_check(not clean.is_queued_for_deletion(), "the crater stays a moment")
	clean.advance(0.1)
	_check(
		clean.is_queued_for_deletion(),
		"a clean pop's crater goes after %.1f s" % PimpleLook.CLEAN_MARK_TIME
	)
	clean.free()


## What the look follows: the magnifier, the springy halves, the arrows, the
## redness; and every look draws without errors.
func _test_look() -> void:
	var pimple := _new_pimple(Pimple.State.RIPE, Pimple.Kind.SQUEEZE, 0.4)
	var look := pimple.look()
	_check_eq(
		look.arrows(pimple),
		[PimpleLook.Arrow.FAINT, PimpleLook.Arrow.BIG],
		"uneven at rest: big arrow on the thin side"
	)
	pimple.lead = 0.0
	_check_eq(
		look.arrows(pimple), [PimpleLook.Arrow.CALM, PimpleLook.Arrow.CALM], "even: calm arrows"
	)
	pimple.begin_press()
	for i in 60:
		pimple.advance(FRAME)
	_check(
		absf(look.magnify - PimpleLook.MAGNIFY[Pimple.Kind.SQUEEZE]) < 0.05,
		"gripped: magnified (%.2f)" % look.magnify
	)
	_check(look.magnify > 1.9, "about double size")
	var full := pimple.full_travel()
	pimple.set_travel(full * 0.6, 0.0)
	_check_eq(
		look.arrows(pimple),
		[PimpleLook.Arrow.BACK, PimpleLook.Arrow.BIG],
		"left ahead: back on the left, big on the right"
	)
	var overshoot := 0.0
	for i in 60:
		pimple.advance(FRAME)
		overshoot = maxf(overshoot, look.left)
	_check(overshoot > 0.6, "the half springs past its pressure (%.3f)" % overshoot)
	_check(absf(look.left - 0.6) < 0.03, "and settles (%.3f)" % look.left)
	_check(
		look.red_left > 0.5 and look.red_right < 0.05,
		"lopsided: red from the left (%.2f, %.2f)" % [look.red_left, look.red_right]
	)
	pimple.irritation = 0.0
	pimple.set_travel(0.0, full * 0.6)
	for i in 60:
		pimple.advance(FRAME)
	_check(look.red_right > 0.5 and look.red_left < 0.05, "mirrored: red from the right")
	pimple.irritation = 0.0
	pimple.set_travel(full * 0.9, full * 0.9)
	for i in 10:
		pimple.advance(FRAME)
	_check(look.red_left > 0.5 and look.red_right > 0.5, "too hard: red from both sides")
	_check_eq(
		look.arrows(pimple),
		[PimpleLook.Arrow.BACK, PimpleLook.Arrow.BACK],
		"too hard: both small, back"
	)
	pimple.release()
	for i in 90:
		pimple.advance(FRAME)
	_check(absf(look.magnify - 1.0) < 0.03, "released: back to normal size (%.2f)" % look.magnify)
	_check(
		absf(look.left) < 0.03 and look.red_left < 0.03, "released: halves spring back, colour too"
	)
	pimple.free()
	# Every look draws without errors: each type and stage, held and not, irritated,
	# lopsided, and the marks.
	var drawn: Array[Pimple] = []
	for kind: Pimple.Kind in Pimple.Kind.values():
		for stage: Pimple.State in [Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE]:
			for held in [false, true]:
				var one := _new_pimple(stage, kind, 0.3 if kind != Pimple.Kind.BLACKHEAD else 0.0)
				if kind != Pimple.Kind.BLACKHEAD:
					one.irritation = 0.7
					one.progress = 0.9
				if held:
					one.begin_press()
					one.set_travel(30.0, 10.0, 0.3)
					one.advance(FRAME)
				drawn.append(one)
	var crushed := _pressed(Pimple.Kind.PULL)
	_hold(crushed, 90.0, 0.0, 10.0)
	drawn.append(crushed)
	var popped := _pressed(Pimple.Kind.BOSS)
	_work_pimple(popped, 0.15, 60.0)
	drawn.append(popped)
	var smeared := _pressed()
	smeared.peak_irritation = 0.5
	_work_pimple(smeared)
	drawn.append(smeared)
	await get_tree().process_frame
	await get_tree().process_frame
	for one in drawn:
		one.free()
