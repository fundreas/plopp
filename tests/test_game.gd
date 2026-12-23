extends "res://tests/test_base.gd"
## Rules of a round: points, combo, Aua from irritation, hints, the figure playing
## along, sore spots, spawning, level end, levels and regions.

## Squeeze, pull, blackhead, deep and boss count per level.
const LEVEL_COUNTS := {
	"face": [5, 5, 2, 0, 1],
	"back": [4, 4, 2, 1, 1],
	"chest": [4, 4, 3, 2, 1],
}
## Most pimples on the screen per level (phase 5).
const LEVEL_CAPS := {"face": 2, "back": 3, "chest": 3}
## Seconds after the last pimple appeared or left before a new one comes (the plan
## says at least 2 s; face and back wait longer so a calm round lasts 60 to 90 s).
const LEVEL_REFILL := {"face": 3.5, "back": 3.0, "chest": 2.0}


func run_tests() -> void:
	await _test_points_in_game()
	await _test_points_per_type()
	await _test_irritation_in_game()
	await _test_crush_in_game()
	await _test_aua_values_and_moods()
	await _test_one_pimple_in_work()
	await _test_sore_spot_touch()
	await _test_sore_spot_spawning()
	await _test_hints()
	await _test_spawning()
	await _test_spacing()
	await _test_end_all_resolved()
	await _test_end_time_up()
	await _test_end_fled()
	await _test_end_titles()
	_test_stars()
	_test_level_composition()
	await _test_spawn_order_in_game()
	await _test_back_twitch()
	await _test_chest_in_game()
	_test_sound_manager_silent()


func _test_points_in_game() -> void:
	var game := await _new_game(QUIET)
	var gains: Array[int] = []
	for i in 9:
		gains.append(_score_gain(game))
	_check_eq(gains, [100, 150, 200, 250, 300, 350, 400, 400, 400], "clean pops, capped at x4")
	_check_eq(game.streak, 9, "streak after 9 clean pops")

	_check_eq(
		_score_gain(game, Pimple.Kind.SQUEEZE, false), 50, "irritated pop: half, no multiplier"
	)
	_check_eq(game.streak, 0, "the irritation reset the combo")
	_check_eq(_score_gain(game), 100, "first clean pop after an irritated one")
	_check_eq(_score_gain(game), 150, "second clean pop after an irritated one")
	# The combo breaks the moment the irritation passes a third, not at the pop.
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	_grip(game, pimple)
	while pimple.peak_irritation < _balancing.clean_irritation - 0.01:
		_press_to(game, pimple, 1.0, 1.0)
		game.advance(FRAME)
	_check_eq(game.streak, 2, "just under a third: combo still there")
	while pimple.peak_irritation < _balancing.clean_irritation:
		_press_to(game, pimple, 1.0, 1.0)
		game.advance(FRAME)
	_check_eq(game.streak, 0, "past a third: combo gone at once")
	_lift(game, pimple)
	_check_eq(_score_gain(game), 100, "clean pop in between")
	var before := game.score
	_work(game, pimple)
	_check_eq(game.score - before, 50, "irritated pop finished later: 50")
	_check_eq(game.streak, 1, "an irritated pop keeps the combo as it is")
	_check(_effect_texts(game).has("Plopp +50"), "irritated pop text")

	pimple = game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	before = game.score
	pimple.advance(_balancing.overripe_time + 0.1)
	_check_eq(game.score - before, _balancing.points_burst, "burst costs 50 points")
	_check_eq(game.streak, 0, "burst resets the combo")
	_check(_effect_texts(game).has("Geplatzt! -50"), "burst text")
	game.free()


func _test_points_per_type() -> void:
	var game := await _new_game(QUIET)
	var cases := [
		[Pimple.Kind.SQUEEZE, true, 100],
		[Pimple.Kind.PULL, true, 100],
		[Pimple.Kind.DEEP, true, 200],
		[Pimple.Kind.BOSS, true, 500],
		[Pimple.Kind.SQUEEZE, false, 50],
		[Pimple.Kind.PULL, false, 50],
		[Pimple.Kind.DEEP, false, 100],
		[Pimple.Kind.BOSS, false, 250],
	]
	for case in cases:
		game.streak = 0
		var name: String = Pimple.Kind.keys()[case[0]]
		var gain := _score_gain(game, case[0], case[1])
		_check_eq(gain, case[2], "%s %s: points" % [name, "clean" if case[1] else "irritated"])
	game.streak = 2
	_check_eq(_score_gain(game, Pimple.Kind.BOSS), 1000, "boss clean at x2: 1000")
	_check(_effect_texts(game).has("Boss erledigt! +1000"), "boss text")
	game.streak = 2
	_check_eq(_score_gain(game, Pimple.Kind.DEEP), 400, "deep clean at x2: 400")
	_check(_effect_texts(game).has("Plopp! +400"), "clean pop text")
	_check(_effect_texts(game).has("Plopp +250"), "irritated pop text")
	game.free()


## The Aua meter rises with the irritation (a full one is aua_full_irritation),
## "Schief!" and "Nicht so fest!" show the first times per round, the figure
## squints while the irritation rises and breathes out after a clean pop.
func _test_irritation_in_game() -> void:
	var game := await _new_game(QUIET)
	var character: Character = game.get_node("%Character")
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	game.streak = 3
	_grip(game, pimple)
	_press_to(game, pimple, 0.5, 0.0)
	var time := 0.0
	while time < 0.5:
		game.advance(FRAME)
		time += FRAME
	var expected := pimple.irritation * _balancing.aua_full_irritation
	expected -= _balancing.aua_decay_per_second * time
	_check(
		absf(game.aua - expected) < 0.2,
		"Aua follows the irritation (%.2f vs %.2f)" % [game.aua, expected]
	)
	_check(pimple.irritation > 0.0, "lopsided: irritated a little")
	_check_eq(game.streak, 3, "under a third: the combo stays")
	_check_eq(game.score, 0, "no points")
	_check(_effect_texts(game).has("Schief!"), "lopsided: Schief!")
	_check_eq(character.shown_mood(), Character.Mood.TWITCH, "rising: he squints")
	# Balanced again: the irritation stops rising, the squint ends.
	_press_to(game, pimple, 0.3, 0.3)
	for i in int((_balancing.squint_hold + 0.1) / FRAME):
		game.advance(FRAME)
	_check_eq(character.shown_mood(), Character.Mood.NEUTRAL, "not rising: squint over")
	_clear(game)
	# Too hard.
	_press_to(game, pimple, 1.0, 1.0)
	for i in int(0.4 / FRAME):
		game.advance(FRAME)
	_check(_effect_texts(game).has("Nicht so fest!"), "too hard: Nicht so fest!")
	_check_eq(character.shown_mood(), Character.Mood.TWITCH, "too hard: squints")
	_press_to(game, pimple, 0.0, 0.0)
	_lift(game, pimple)
	_clear(game)
	# The hints only show the first hint_count times per round.
	var lopsided := 0
	for round_index in 4:
		var one := game.spawn_pimple()
		one.set_stage(Pimple.State.RIPE)
		_grip(game, one)
		_press_to(game, one, 0.45, 0.0)
		for i in int(0.5 / FRAME):
			game.advance(FRAME)
		lopsided += _effect_texts(game).count("Schief!")
		_lift(game, one)
		_clear(game)
		one.free()
	_check_eq(
		lopsided,
		_balancing.hint_count - 1,
		"Schief! at most %d times a round" % _balancing.hint_count
	)
	# Short flickers do not show it.
	var flicker := game.spawn_pimple()
	flicker.set_stage(Pimple.State.RIPE)
	game.free()
	game = await _new_game(QUIET)
	flicker = game.spawn_pimple()
	flicker.set_stage(Pimple.State.RIPE)
	_grip(game, flicker)
	for i in 10:
		_press_to(game, flicker, 0.45, 0.0)
		game.advance(0.2)
		_press_to(game, flicker, 0.0, 0.0)
		game.advance(0.2)
	_check(
		not _effect_texts(game).has("Schief!"),
		"under %.1f s at a time: no hint" % _balancing.hint_delay
	)
	_lift(game, flicker)
	# Relief after a clean pop: "Aaah", neutral face even with Aua, a short swell.
	character = game.get_node("%Character")
	game.aua = 50.0
	game.advance(0.0)
	_check_eq(character.shown_mood(), Character.Mood.TWITCH, "Aua 50: twitch")
	var calm := game.spawn_pimple()
	calm.set_stage(Pimple.State.RIPE)
	_work(game, calm)
	_check(not _effect_texts(game).has("Aaah…"), "clean pop: Aaah not at once")
	for i in int((Game.RELIEF_DELAY + 0.05) / FRAME):
		game.advance(FRAME)
	_check(_effect_texts(game).has("Aaah…"), "clean pop: Aaah a moment later")
	_check_eq(character.shown_mood(), Character.Mood.NEUTRAL, "clean pop: relieved")
	_check(character.relief_left > 0.0, "relief runs")
	for i in int(_balancing.relief_time / FRAME) + 2:
		game.advance(FRAME)
	_check_eq(character.shown_mood(), Character.Mood.TWITCH, "relief over: the mood again")
	# No relief after an irritated pop.
	_clear(game)
	var sore := game.spawn_pimple()
	sore.set_stage(Pimple.State.RIPE)
	_work_irritated(game, sore)
	for i in int((Game.RELIEF_DELAY + 0.05) / FRAME):
		game.advance(FRAME)
	_check(not _effect_texts(game).has("Aaah…"), "irritated pop: no Aaah")
	game.free()


## Full irritation crushes it: points off, more Aua, a sore spot; the boss only hurts.
func _test_crush_in_game() -> void:
	var game := await _new_game(QUIET)
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	game.score = 30
	_grip(game, pimple)
	pimple.irritation = 0.95
	pimple.peak_irritation = 0.95
	game.aua = 0.0
	game.streak = 2
	while pimple.state == Pimple.State.PRESSING:
		_press_to(game, pimple, 1.0, 1.0)
		game.advance(FRAME)
	_check_eq(pimple.state, Pimple.State.CRUSHED, "full irritation: crushed")
	var expected := _balancing.aua_crush + 0.05 * _balancing.aua_full_irritation
	_check(
		absf(game.aua - expected) < 0.3, "crushed: Aua +15 and the irritation's (%.2f)" % game.aua
	)
	_check_eq(game.score, 0, "crushed: -50, not below 0")
	_check_eq(game.streak, 0, "crushed: combo reset")
	_check(_effect_texts(game).has("Zerquetscht! -50"), "crushed: text")
	_check(game.gripped() == null, "crushed: grip ends")
	_check(game.sore_spot_at(pimple.global_position) == pimple, "crushed: sore spot")
	_lift(game, pimple)
	game.score = 200
	var deep := game.spawn_pimple(Pimple.Kind.DEEP)
	deep.set_stage(Pimple.State.RIPE)
	_grip(game, deep)
	while deep.state == Pimple.State.PRESSING:
		_press_to(game, deep, 1.0, 0.0)
		game.advance(FRAME)
	_check_eq(deep.state, Pimple.State.CRUSHED, "deep one can be crushed")
	_check_eq(game.score, 150, "deep crushed: -50")
	_lift(game, deep)
	# Their sore spots would be in the way of the next grip.
	deep.free()
	pimple.free()
	# The boss only hurts, the Aua keeps rising at full irritation.
	var boss := game.spawn_pimple(Pimple.Kind.BOSS)
	boss.lead = 0.0
	game.aua = 0.0
	_grip(game, boss)
	for i in int(1.0 / FRAME):
		_press_to(game, boss, 1.0, 0.0)
		game.advance(FRAME)
	_check_eq(boss.state, Pimple.State.PRESSING, "boss: never crushed")
	_check_eq(boss.irritation, 1.0, "boss: fully irritated")
	var aua := game.aua
	for i in int(0.5 / FRAME):
		_press_to(game, boss, 1.0, 0.0)
		game.advance(FRAME)
	_check(game.aua > aua + 5.0, "boss: Aua keeps rising (%.1f -> %.1f)" % [aua, game.aua])
	_lift(game, boss)
	game.free()


func _test_aua_values_and_moods() -> void:
	var game := await _new_game(QUIET)
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	pimple.advance(_balancing.overripe_time + 0.1)
	_check(is_equal_approx(game.aua, _balancing.aua_burst), "Aua for burst")
	_score_gain(game)
	_check(game.aua <= _balancing.aua_burst, "no Aua for a clean pop")

	game.aua = 10.0
	game.advance(2.0)
	_check(is_equal_approx(game.aua, 6.0), "Aua decays 2 per second (%s)" % game.aua)

	var character: Character = game.get_node("%Character")
	var moods := {
		0.0: Character.Mood.NEUTRAL,
		34.9: Character.Mood.NEUTRAL,
		35.0: Character.Mood.TWITCH,
		69.9: Character.Mood.TWITCH,
		70.0: Character.Mood.CRY,
		100.0: Character.Mood.CRY,
		20.0: Character.Mood.NEUTRAL,
	}
	for value: float in moods:
		character.set_aua(value)
		_check_eq(character.mood, moods[value], "mood at Aua %s" % value)
	game.free()


func _test_one_pimple_in_work() -> void:
	var game := await _new_game(QUIET)
	var first := game.spawn_pimple()
	var second := game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	first.set_stage(Pimple.State.RIPE)
	_grip(game, first)
	_check(game.gripped() == first, "thumbs hold the first pimple")
	game.handle_touch(2, true, second.global_position)
	game.handle_drag(2, second.global_position + Vector2(120, 0))
	_check_eq(second.state, Pimple.State.RIPE, "a third finger swipes nothing")
	game.handle_mouse_button(true, second.global_position)
	game.handle_mouse_motion(second.global_position + Vector2(120, 0))
	_check_eq(second.state, Pimple.State.RIPE, "the mouse swipes nothing while thumbs hold one")
	game.handle_mouse_button(false, second.global_position)
	_lift(game, first)
	game.handle_mouse_button(true, second.global_position)
	_grip(game, first)
	_check(game.gripped() == null, "thumbs ignored while the mouse holds one")
	game.handle_mouse_button(false, second.global_position)
	_lift(game, first)
	var far := first.global_position + Vector2(Pimple.TOUCH_RADIUS + 40.0, 0)
	_check(game.pimple_at(far) == null or game.pimple_at(far) == second, "no hit far away")
	game.free()


## A sore spot left by a burst: a finger going down on it hurts, once per touch, and
## that finger counts for nothing.
func _test_sore_spot_touch() -> void:
	var game := await _new_game(QUIET)
	var character: Character = game.get_node("%Character")
	var spot := game.spawn_pimple()
	spot.set_stage(Pimple.State.OVERRIPE)
	spot.advance(_balancing.overripe_time + 0.1)
	_check_eq(spot.state, Pimple.State.BURST, "burst for the sore spot")
	var pos := spot.global_position
	_clear(game)
	game.score = 350
	game.streak = 4
	var aua := game.aua
	game.handle_touch(0, true, pos + Vector2(_balancing.sore_spot_radius, 0))
	_check_eq(game.score, 250, "sore spot: -100")
	_check(is_equal_approx(game.aua - aua, _balancing.aua_sore), "sore spot: Aua +20")
	_check_eq(game.streak, 0, "sore spot: combo reset")
	_check_eq(_effect_texts(game), ["AUAAA!"], "sore spot: AUAAA!")
	_check_eq(character.shown_mood(), Character.Mood.CRY, "sore spot: he cries")
	_check_eq(character.mood, Character.Mood.NEUTRAL, "...whatever the Aua meter says")
	# The same touch moving around does nothing more.
	game.handle_drag(0, pos + Vector2(5, 5))
	game.handle_drag(0, pos)
	_check_eq(game.score, 250, "once per touch")
	game.advance(1.4)
	_check_eq(character.shown_mood(), Character.Mood.CRY, "still crying at 1.4 s")
	game.advance(0.15)
	_check_eq(character.shown_mood(), Character.Mood.NEUTRAL, "back to the mood after 1.5 s")
	# That finger does not count for a grip: a pimple beside it needs two other fingers.
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.RIPE)
	pimple.global_position = pos + Vector2(150, 0)
	game.handle_touch(1, true, pos + Vector2(300, 0))
	_check(game.gripped() == null, "the finger on the sore spot is no thumb")
	game.handle_touch(0, false, pos)
	game.handle_touch(1, false, pos)
	# Down again: hurts again. Just outside: nothing.
	game.handle_touch(0, true, pos)
	_check_eq(game.score, 150, "a new touch hurts again")
	game.handle_touch(0, false, pos)
	game.handle_touch(0, true, pos + Vector2(_balancing.sore_spot_radius + 1.0, 0))
	_check_eq(game.score, 150, "just outside: nothing")
	game.handle_touch(0, false, pos)
	# After 15 s it has healed.
	spot.advance(_balancing.sore_spot_time)
	game.handle_touch(0, true, pos)
	_check_eq(game.score, 150, "healed after 15 s: no penalty")
	game.handle_touch(0, false, pos)
	game.score = 50
	var other := game.spawn_pimple()
	other.set_stage(Pimple.State.OVERRIPE)
	other.advance(_balancing.overripe_time + 0.1)
	game.score = 50
	game.handle_touch(0, true, other.global_position)
	_check_eq(game.score, 0, "sore spot: not below 0")
	game.handle_touch(0, false, pos)
	game.free()


func _clear(game: Game) -> void:
	for child in game.get_node("%Effects").get_children():
		child.free()


func _test_sore_spot_spawning() -> void:
	var game := await _new_game({}, GameState.levels[0])
	var worst := INF
	for trial in 60:
		for pimple in game.pimples():
			pimple.free()
		var spot := game.spawn_pimple()
		spot.set_stage(Pimple.State.OVERRIPE)
		spot.advance(_balancing.overripe_time + 0.1)
		var second := game.spawn_pimple()
		second.set_stage(Pimple.State.OVERRIPE)
		second.advance(_balancing.overripe_time + 0.1)
		for i in 2:
			var pimple := game.spawn_pimple()
			for sore: Pimple in [spot, second]:
				var needed := game.required_distance(pimple.touch_radius(), sore.touch_radius())
				worst = minf(worst, pimple.position.distance_to(sore.position) - needed)
	_check(worst >= 0.0, "two sore spots: new pimples keep their distance (%.1f)" % worst)
	game.free()


## First-appearance hints (phase 5): only the deep one and the boss (the tutorial
## explains the others), one at a time, none for the mouse.
func _test_hints() -> void:
	var kinds := [
		Pimple.Kind.SQUEEZE,
		Pimple.Kind.BLACKHEAD,
		Pimple.Kind.PULL,
		Pimple.Kind.BLACKHEAD,
		Pimple.Kind.DEEP,
		Pimple.Kind.SQUEEZE,
		Pimple.Kind.BOSS,
		Pimple.Kind.DEEP,
	]
	var before := GameState.uses_mouse
	GameState.uses_mouse = false
	var game := await _new_game(QUIET)
	var shown: Array[String] = []
	var most := 0
	for kind: Pimple.Kind in kinds:
		game.spawn_pimple(kind)
		var texts := _effect_texts(game)
		most = maxi(most, texts.size())
		for text in texts:
			if not shown.has(text):
				shown.append(text)
	var expected := ["Erst quetschen, dann ziehen!", "Boss! Erst quetschen, dann ziehen!"]
	_check_eq(shown, expected, "touch: hints only for deep one and boss, once each")
	_check_eq(most, 1, "at most one hint at a time")
	# The long hints are wrapped to fit the screen.
	_check_eq(game.text_width(), 704.0, "texts fit 720 px less 8 px on each side")
	game.free()
	for kind: Pimple.Kind in [Pimple.Kind.DEEP, Pimple.Kind.BOSS]:
		game = await _new_game(QUIET)
		game.spawn_pimple(kind)
		for label: Label in game.get_node("%Effects").get_children():
			_check(
				label.size.x <= game.text_width(),
				"hint '%s' fits the width (%.0f px)" % [label.text, label.size.x]
			)
			_check(label.text.count("\n") < 2, "hint '%s' on at most two lines" % label.text)
		game.free()

	GameState.uses_mouse = true
	game = await _new_game(QUIET)
	for kind: Pimple.Kind in kinds:
		game.spawn_pimple(kind)
	_check_eq(_effect_texts(game), [], "mouse: no first-appearance hints")
	game.free()
	GameState.uses_mouse = before


## Refill (phase 5): one pimple at the start, a new one only when there is room
## and no sooner than the delay after the last one appeared or left; the cap per
## level counts blackheads and the boss.
func _test_spawning() -> void:
	for level in GameState.levels:
		var cap: int = LEVEL_CAPS[level.id]
		_check_eq(level.max_pimples_on_screen, cap, "%s: at most %d on screen" % [level.id, cap])
		_check_eq(level.pimples_at_start, 1, "%s: one pimple at the start" % level.id)
		var refill: float = LEVEL_REFILL[level.id]
		_check_eq(
			level.refill_delay, refill, "%s: refill %.1f s after the last one" % [level.id, refill]
		)
		_check(level.refill_delay >= 2.0, "%s: refill at least 2 s" % level.id)
		_check(not "spawn_interval" in level, "%s: no spawn interval any more" % level.id)
		# Nobody plays: the screen fills up to the cap, one every 2 s, and stays
		# there while nothing leaves.
		var game := await _new_game({}, level)
		game.advance(FRAME)
		_check_eq(game.spawned, 1, "%s: one at the start" % level.id)
		var time := FRAME
		var most := 0
		var spawn_times: Array[float] = [0.0]
		while time < 12.0:
			game.advance(FRAME)
			time += FRAME
			if game.spawned > spawn_times.size():
				spawn_times.append(time)
			most = maxi(most, game.active_pimples().size())
		_check_eq(most, cap, "%s: never more than %d on screen" % [level.id, cap])
		_check_eq(spawn_times.size(), cap, "%s: %d spawned while none left" % [level.id, cap])
		for i in range(1, spawn_times.size()):
			var gap := spawn_times[i] - spawn_times[i - 1]
			_check(
				absf(gap - level.refill_delay) <= FRAME * 1.5,
				"%s: spawn %d %.2f s after the one before" % [level.id, i, gap]
			)
		game.free()
	# Refill after one leaves: not before 2 s, then at once.
	var game := await _new_game({"squeeze_count": 10}, GameState.levels[0])
	game.advance(FRAME)
	game.advance(game.level.refill_delay + 0.1)
	_check_eq(game.active_pimples().size(), 2, "face full after the refill delay")
	var gone: Pimple = game.active_pimples()[0]
	game.advance(1.0)
	if gone.kind == Pimple.Kind.BLACKHEAD:
		_swipe(game, gone)
	else:
		gone.set_stage(Pimple.State.RIPE)
		_work(game, gone)
	_check_eq(game.active_pimples().size(), 1, "one left the screen")
	var before := game.spawned
	for i in roundi(1.9 / FRAME):
		game.advance(FRAME)
	_check_eq(game.spawned, before, "no refill before 2 s")
	for i in roundi((game.level.refill_delay - 1.9 - FRAME) / FRAME):
		game.advance(FRAME)
	_check_eq(game.spawned, before, "no refill just before the delay")
	for i in 2:
		game.advance(FRAME)
	_check_eq(game.spawned, before + 1, "refill when the delay is over")
	game.free()
	# An untouched round: what can burst bursts and is replaced; the blackheads and
	# the boss stay, so time runs out.
	game = await _new_game({}, GameState.levels[0])
	var time := 0.0
	var most := 0
	while not game.ended and time < 200.0:
		game.advance(0.05)
		time += 0.05
		most = maxi(most, game.active_pimples().size())
	_check(most <= 2, "untouched: never more than 2 (%d)" % most)
	_check(game.ended, "untouched level ends")
	_check_eq(game.end_reason, Game.EndReason.TIME_UP, "untouched level: time runs out")
	game.free()


func _test_spacing() -> void:
	for level in GameState.levels:
		var game := await _new_game({}, level)
		var character: Character = game.get_node("%Character")
		var width := character.image_rect().size.x
		_check(
			level.min_pimple_distance * width >= 2.0 * Pimple.TOUCH_RADIUS,
			(
				"%s: min distance %.0f px keeps touch areas apart"
				% [level.id, level.min_pimple_distance * width]
			)
		)
		var worst := INF
		for trial in 150:
			for pimple in game.pimples():
				pimple.free()
			var kinds := [Pimple.Kind.SQUEEZE, Pimple.Kind.DEEP, Pimple.Kind.BLACKHEAD]
			kinds.append(Pimple.Kind.BOSS if trial % 2 == 0 else Pimple.Kind.PULL)
			for kind: Pimple.Kind in kinds:
				game.spawn_pimple(kind)
			var placed := game.pimples()
			for i in placed.size():
				for j in range(i + 1, placed.size()):
					var a := placed[i]
					var b := placed[j]
					var gap := a.position.distance_to(b.position)
					worst = minf(worst, gap - (a.touch_radius() + b.touch_radius()))
		_check(
			worst >= 0.0, "%s: 4 on screen, touch areas never overlap (%.1f)" % [level.id, worst]
		)
		game.free()


func _test_end_all_resolved() -> void:
	var overrides := ONLY_SQUEEZE.duplicate()
	overrides.merge({"squeeze_count": 3, "pimples_at_start": 3}, true)
	var game := await _new_game(overrides)
	game.advance(FRAME)
	var pimples := game.active_pimples()
	_check_eq(pimples.size(), 3, "three pimples at start")
	for pimple in pimples:
		_check(not game.ended, "not ended before all are resolved")
		pimple.set_stage(Pimple.State.RIPE)
		_work(game, pimple)
	_check(game.ended, "level ends when all are resolved")
	_check_eq(game.end_reason, Game.EndReason.DONE, "end reason DONE")
	_check_eq(GameState.last_score, 450, "result score handed to GameState")
	_check_eq(SaveManager.best_score("face"), 450, "result score saved")
	game.free()
	reset_save()


func _test_end_time_up() -> void:
	var game := await _new_game({"time_limit": 2.0})
	for i in 19:
		game.advance(0.1)
	_check(not game.ended, "not ended before the time limit")
	for i in 3:
		game.advance(0.1)
	_check(game.ended, "level ends when time runs out")
	_check_eq(game.end_reason, Game.EndReason.TIME_UP, "end reason TIME_UP")
	game.free()


func _test_end_fled() -> void:
	var game := await _new_game(QUIET)
	var pimple := game.spawn_pimple(Pimple.Kind.BOSS)
	pimple.set_stage(Pimple.State.RIPE)
	pimple.lead = 0.0
	# The boss is never crushed: worked lopsided it hurts until he flees.
	_grip(game, pimple)
	var time := 0.0
	while not game.ended and time < 60.0:
		_press_to(game, pimple, 1.0, 0.0)
		game.advance(FRAME)
		time += FRAME
	_check(game.ended, "level ends when Aua reaches 100 (%.1f s)" % time)
	_check_eq(game.end_reason, Game.EndReason.FLED, "end reason FLED")
	game.free()

	# Fled gives no stars, whatever the score, and opens nothing.
	reset_save()
	game = await _new_game({})
	game.advance(FRAME)
	game.score = game.level.star_thresholds[2] + 100
	game.add_aua(_balancing.aua_max)
	_check_eq(game.end_reason, Game.EndReason.FLED, "fled with a three-star score")
	_check_eq(GameState.last_stars, 0, "fled: 0 stars")
	_check_eq(GameState.last_score, game.score, "fled: the score is kept")
	_check_eq(SaveManager.best_stars("face"), 0, "fled: no stars saved")
	_check(not GameState.is_unlocked(1), "fled: Rücken stays locked")
	_check_eq(game.get_node("%Hud").get_node("%Banner").text, "Er ist geflüchtet!", "fled banner")
	game.free()
	reset_save()


func _test_end_titles() -> void:
	_check_eq(Game.end_title(Game.EndReason.DONE, 0), "Das war nix!", "done with 0 stars")
	_check_eq(Game.end_title(Game.EndReason.DONE, 1), "Geschafft!", "done with 1 star")
	_check_eq(Game.end_title(Game.EndReason.DONE, 3), "Geschafft!", "done with 3 stars")
	_check_eq(Game.end_title(Game.EndReason.TIME_UP, 0), "Zeit um!", "time up")
	_check_eq(Game.end_title(Game.EndReason.FLED, 2), "Er ist geflüchtet!", "fled")
	var overrides := ONLY_SQUEEZE.duplicate()
	overrides.merge({"squeeze_count": 1, "pimples_at_start": 1}, true)
	var game := await _new_game(overrides)
	game.advance(FRAME)
	var pimple: Pimple = game.active_pimples()[0]
	pimple.set_stage(Pimple.State.RIPE)
	_work_irritated(game, pimple)
	_check(game.ended and game.end_reason == Game.EndReason.DONE, "finished with 50 points")
	_check_eq(game.get_node("%Hud").get_node("%Banner").text, "Das war nix!", "banner with 0 stars")
	game.free()
	reset_save()


func _test_stars() -> void:
	for level in GameState.levels:
		var thresholds := level.star_thresholds
		_check_eq(thresholds.size(), 3, "%s: three star thresholds" % level.id)
		_check_eq(level.stars_for(0), 0, "%s: no stars for 0" % level.id)
		for i in thresholds.size():
			var t := thresholds[i]
			_check_eq(level.stars_for(t - 1), i, "%s: stars for %d" % [level.id, t - 1])
			_check_eq(level.stars_for(t), i + 1, "%s: stars for %d" % [level.id, t])
			_check_eq(t % 50, 0, "%s: threshold %d rounded to 50" % [level.id, t])
		# 25, 50 and 75 % of the best possible round, rounded to 50.
		var best := max_score(level)
		for i in thresholds.size():
			var want := roundi(best * 0.25 * (i + 1) / 50.0) * 50
			_check_eq(
				thresholds[i],
				want,
				"%s: star %d at %d %% of %d" % [level.id, i + 1, 25 * (i + 1), best]
			)


## Points of a perfect round: every pimple popped clean, the combo never broken,
## the cheapest pimples first while the multiplier ramps up, blackheads flat, the
## boss last.
func max_score(level: LevelData) -> int:
	var bases: Array[int] = []
	for i in level.squeeze_count + level.pull_count:
		bases.append(_balancing.points_clean)
	for i in level.deep_count:
		bases.append(_balancing.points_deep)
	for i in level.boss_count:
		bases.append(_balancing.points_boss)
	var total := level.blackhead_count * _balancing.points_blackhead
	for streak in bases.size():
		total += roundi(bases[streak] * _balancing.combo_multiplier(streak))
	return total


func _test_level_composition() -> void:
	var expected := {
		"face": ["Gesicht", LEVEL_COUNTS["face"]],
		"back": ["Rücken", LEVEL_COUNTS["back"]],
		"chest": ["Brust", LEVEL_COUNTS["chest"]],
	}
	var ids: Array[String] = []
	for level in GameState.levels:
		ids.append(level.id)
	_check_eq(ids, ["face", "back", "chest"], "levels in order")
	for level in GameState.levels:
		var want: Array = expected.get(level.id, ["?", []])
		var got := [
			level.title,
			[
				level.squeeze_count,
				level.pull_count,
				level.blackhead_count,
				level.deep_count,
				level.boss_count
			]
		]
		_check_eq(got, want, "%s: title and counts" % level.id)
		_check(
			absi(level.squeeze_count - level.pull_count) <= 1,
			"%s: squeeze and pull about equal" % level.id
		)
		_check_eq(level.time_limit, 120.0, "%s: time limit 120 s" % level.id)
		for image in [level.image_neutral, level.image_twitch, level.image_cry]:
			_check(image != null, "%s: image set" % level.id)
			if image:
				var ratio: float = image.get_width() / float(image.get_height())
				_check(is_equal_approx(ratio, 0.75), "%s: image 3:4 (%s)" % [level.id, ratio])
		_check(not level.spawn_zones.is_empty(), "%s: has spawn zones" % level.id)
		var firsts := {}
		for seed_value in 20:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var order := level.spawn_order(rng)
			_check_eq(order.size(), level.pimple_total(), "%s: order has every pimple" % level.id)
			_check_eq(order.back(), Pimple.Kind.BOSS, "%s: boss last" % level.id)
			_check_eq(order.count(Pimple.Kind.BOSS), 1, "%s: one boss" % level.id)
			_check_eq(
				order.count(Pimple.Kind.BLACKHEAD),
				level.blackhead_count,
				"%s: blackheads" % level.id
			)
			_check_eq(order.count(Pimple.Kind.DEEP), level.deep_count, "%s: deep ones" % level.id)
			_check_eq(order.count(Pimple.Kind.PULL), level.pull_count, "%s: pull ones" % level.id)
			firsts[order.slice(0, 6)] = true
		_check(firsts.size() > 5, "%s: types are mixed in random order" % level.id)
	var back: LevelData = GameState.levels[1]
	var chest: LevelData = GameState.levels[2]
	_check(
		back.twitch_interval_min == 8.0 and back.twitch_interval_max == 12.0, "back twitch 8-12 s"
	)
	_check_eq(chest.ripen_time_factor, 0.75, "chest ripens with factor 0.75")
	_check_eq(GameState.levels[0].twitch_interval_max, 0.0, "face does not twitch")


func _test_spawn_order_in_game() -> void:
	for level in GameState.levels:
		var game := await _new_game({}, level)
		var kinds: Array[Pimple.Kind] = []
		game.pimple_spawned.connect(func(p: Pimple) -> void: kinds.append(p.kind))
		var time := 0.0
		while not game.ended and time < level.time_limit:
			game.advance(0.1)
			time += 0.1
			# Resolve everything that can be resolved, so the queue keeps moving.
			for pimple in game.active_pimples():
				match pimple.kind:
					Pimple.Kind.BLACKHEAD:
						_swipe(game, pimple)
					_:
						pimple.set_stage(Pimple.State.RIPE)
						_work(game, pimple)
		_check_eq(kinds.size(), level.pimple_total(), "%s: everything spawned" % level.id)
		_check_eq(kinds.back(), Pimple.Kind.BOSS, "%s: boss spawned last" % level.id)
		_check(game.ended and game.end_reason == Game.EndReason.DONE, "%s: all resolved" % level.id)
		game.free()
	reset_save()


## The figure jerks away under the thumbs: that is no thumb travel.
func _test_back_twitch() -> void:
	var back: LevelData = GameState.levels[1]
	var only_boss := {"squeeze_count": 0, "pull_count": 0, "blackhead_count": 0, "deep_count": 0}
	var game := await _new_game(only_boss, back)
	var character: Character = game.get_node("%Character")
	game.advance(FRAME)
	var boss: Pimple = null
	for pimple in game.active_pimples():
		if pimple.kind == Pimple.Kind.BOSS:
			boss = pimple
	boss.lead = 0.0
	var first := character.next_twitch_in()
	_check(first >= 8.0 - FRAME and first <= 12.0, "first twitch after 8 to 12 s (%.2f)" % first)
	boss.global_position = boss.global_position.round()
	var rest := boss.global_position
	# Run until the twitch starts and grip the boss shortly before it.
	while character.next_twitch_in() > 0.3:
		game.advance(FRAME)
	_check_eq(character.twitch_offset, Vector2.ZERO, "no offset before the twitch")
	_grip(game, boss)
	_thumbs_to(game, boss, 6, 6)
	_check(game.gripped() == boss, "boss gripped before the twitch")
	var max_offset := 0.0
	var twitch_time := 0.0
	var moved_with := true
	var travel_kept := true
	for i in int(1.0 / FRAME):
		game.advance(FRAME)
		if character.is_twitching():
			twitch_time += FRAME
		max_offset = maxf(max_offset, absf(character.twitch_offset.x))
		var shift := boss.global_position - rest
		moved_with = moved_with and shift.is_equal_approx(character.twitch_offset)
		travel_kept = travel_kept and game.thumb_travel() == Vector2(6, 6)
	_check(absf(max_offset - back.twitch_distance) < 1.0, "twitch moves 40 px (%.1f)" % max_offset)
	_check(absf(twitch_time - back.twitch_duration) <= FRAME * 1.5, "twitch lasts 0.6 s")
	_check(moved_with, "pimples move with the twitch")
	_check(travel_kept, "the twitch is no thumb travel")
	_check_eq(boss.irritation, 0.0, "no irritation from the twitch")
	_check(
		boss.progress <= 0.1 + 0.001, "no more progress than the thumbs give (%.3f)" % boss.progress
	)
	_check_eq(character.twitch_offset, Vector2.ZERO, "back in place after the twitch")
	_check(game.gripped() == boss, "grip holds through the twitch")
	# A shake (Aua) does not count either.
	character.shake(40.0)
	for i in 10:
		game.advance(FRAME)
		travel_kept = travel_kept and game.thumb_travel() == Vector2(6, 6)
	_check(travel_kept, "a shake is no thumb travel")
	_thumbs_to(game, boss, 24, 24)
	for i in int(1.0 / FRAME):
		game.advance(FRAME)
	_check(boss.progress > 0.3, "the work after the twitch counts normally (%.2f)" % boss.progress)
	_lift(game, boss)
	var next := character.next_twitch_in()
	# Up to 1.7 s have passed since the twitch ended.
	_check(next >= 6.3 and next <= 11.0, "next twitch after 8 to 12 s (%.2f)" % next)
	game.free()

	game = await _new_game({})
	character = game.get_node("%Character")
	var twitched := false
	for i in int(30.0 / 0.1):
		game.advance(0.1)
		twitched = twitched or character.is_twitching()
	_check(not twitched, "face never twitches")
	game.free()


func _test_chest_in_game() -> void:
	var chest: LevelData = GameState.levels[2]
	var game := await _new_game(QUIET, chest)
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	pimple.advance(_balancing.overripe_time * 0.75 - 0.05)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "chest: still overripe before 0.75 x 3 s")
	pimple.advance(0.1)
	_check_eq(pimple.state, Pimple.State.BURST, "chest: bursts after 0.75 x 3 s")
	game.free()


func _test_sound_manager_silent() -> void:
	for sound_name in ["relief", "unknown"]:
		_check(not SoundManager.has_sound(sound_name), "no file for %s" % sound_name)
		SoundManager.play(sound_name)
	SoundManager.play_music("unknown")
	_check(not SoundManager.is_music_playing(), "no music without a file")
	for sound_name in ["pop", "ouch_small", "ouch_big", "fail", "win", "scream", "music"]:
		_check(SoundManager.has_sound(sound_name), "there is a file for %s" % sound_name)
		SoundManager.play(sound_name)
	SoundManager.play_music("music")
	_check(SoundManager.is_music_playing(), "the music plays")
	_check(SoundManager.get_stream("music").get("loop"), "the music loops")
	# Switched off before it is asked for (the saved switch): it must not start at
	# all, a browser would let a paused start sound from the first tap on.
	var player: AudioStreamPlayer = SoundManager.get_node("Music")
	SoundManager.stop_all()
	SoundManager.music_on = false
	SoundManager.play_music("music")
	_check(not player.playing, "music off: asking for it starts nothing")
	_check(not SoundManager.is_music_playing(), "music off: silent")
	SoundManager.effects_on = false
	SoundManager.effects_on = true
	_check(not player.playing, "the effects switch starts no music")
	SoundManager.music_on = true
	_check(player.playing and SoundManager.is_music_playing(), "switched on: it starts")
	SoundManager.quiet = true
	_check(not SoundManager.is_music_playing(), "quiet: the music pauses")
	SoundManager.play("pop")
	_check_eq(SoundManager.active_sounds(), 0, "quiet: no effects")
	SoundManager.quiet = false
	_check(SoundManager.is_music_playing(), "no longer quiet: the music goes on")
