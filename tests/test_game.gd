extends "res://tests/test_base.gd"
## Rules of a round: points, combo, Aua, spawning, level end, levels and regions.


func run_tests() -> void:
	await _test_combo_in_game()
	await _test_aua_values_and_moods()
	await _test_first_touch_wins()
	await _test_blackhead_in_game()
	await _test_deep_in_game()
	await _test_boss_in_game()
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


func _test_combo_in_game() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var gains: Array[int] = []
	for i in 9:
		gains.append(_score_gain(game, Pimple.State.RIPE, 0.7))
	_check_eq(gains, [100, 150, 200, 250, 300, 350, 400, 400, 400], "perfect pops, capped at x4")
	_check_eq(game.streak, 9, "streak after 9 perfect pops")

	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.3), 0, "too weak scores nothing")
	_check_eq(game.streak, 0, "too weak resets the combo")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 100, "first perfect after too weak")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 150, "second perfect after too weak")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.9), 50, "too hard scores 50 flat")
	_check_eq(game.streak, 0, "too hard resets the combo")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 100, "first perfect after too hard")
	_check_eq(_score_gain(game, Pimple.State.UNRIPE, 0.7), 0, "unripe scores nothing")
	_check_eq(game.streak, 0, "unripe resets the combo")
	_check_eq(_score_gain(game, Pimple.State.RIPE, 0.7), 100, "first perfect after unripe")

	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	var before := game.score
	pimple.advance(_balancing.overripe_time + 0.1)
	_check_eq(game.score - before, _balancing.points_burst, "burst costs 50 points")
	_check_eq(game.streak, 0, "burst resets the combo")
	game.free()


func _test_aua_values_and_moods() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var cases := [
		[Pimple.State.RIPE, 0.3, _balancing.aua_too_weak, "too weak"],
		[Pimple.State.RIPE, 0.9, _balancing.aua_too_hard, "too hard"],
		[Pimple.State.UNRIPE, 0.7, _balancing.aua_unripe, "unripe"],
		[Pimple.State.RIPE, 0.7, 0.0, "perfect"],
	]
	for case in cases:
		var before := game.aua
		_score_gain(game, case[0], case[1])
		_check(is_equal_approx(game.aua - before, case[2]), "Aua for %s: %s" % [case[3], case[2]])
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	var aua_before := game.aua
	pimple.advance(_balancing.overripe_time + 0.1)
	_check(is_equal_approx(game.aua - aua_before, _balancing.aua_burst), "Aua for burst")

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


func _test_first_touch_wins() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var first := game.spawn_pimple()
	var second := game.spawn_pimple()
	first.set_stage(Pimple.State.RIPE)
	second.set_stage(Pimple.State.RIPE)
	game.handle_touch(0, true, first.global_position)
	game.handle_touch(1, true, second.global_position)
	_check_eq(first.state, Pimple.State.PRESSING, "first touch presses")
	_check_eq(second.state, Pimple.State.RIPE, "second touch is ignored")
	game.handle_touch(1, false, second.global_position)
	_check_eq(first.state, Pimple.State.PRESSING, "releasing the other finger changes nothing")
	game.handle_touch(0, false, first.global_position)
	_check_eq(first.state, Pimple.State.RIPE, "release of the first finger judges")
	var far := first.global_position + Vector2(Pimple.TOUCH_RADIUS + 40.0, 0)
	_check(game.pimple_at(far) == null or game.pimple_at(far) == second, "no hit far away")
	game.free()


func _test_blackhead_in_game() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var pimple := game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	game.streak = 3
	var pos := pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_drag(0, pos + Vector2(50, 0))
	game.handle_drag(0, pos + Vector2(100, 0))
	_check_eq(pimple.state, Pimple.State.POPPED, "game: swipe removes the blackhead")
	_check_eq(game.score, 75, "blackhead: 75 points flat")
	_check_eq(game.streak, 3, "blackhead: combo not raised")
	_check_eq(game.aua, 0.0, "blackhead: no Aua")
	game.handle_touch(0, false, pos + Vector2(100, 0))

	pimple = game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	pos = pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_touch(0, false, pos)
	_check_eq(game.streak, 0, "blackhead tap: combo reset")
	_check(is_equal_approx(game.aua, _balancing.aua_no_swipe), "blackhead tap: Aua +5")
	_check_eq(_effect_texts(game).count("Wischen!"), 2, "blackhead tap: text Wischen! after hint")
	_check_eq(game.score, 75, "blackhead tap: no points")

	game.streak = 2
	game.aua = 0.0
	game.handle_touch(0, true, pos)
	game.advance(0.7)
	_check_eq(game.streak, 0, "blackhead held too long: combo reset")
	_check(is_equal_approx(game.aua, _balancing.aua_no_swipe), "held too long: Aua +5")
	game.handle_drag(0, pos + Vector2(120, 0))
	_check_eq(pimple.state, Pimple.State.RIPE, "blackhead held too long: later swipe ignored")
	game.handle_touch(0, false, pos + Vector2(120, 0))

	# Another finger's drag does not count.
	game.handle_touch(0, true, pos)
	game.handle_drag(1, pos + Vector2(120, 0))
	_check_eq(pimple.state, Pimple.State.PRESSING, "drag of another finger ignored")
	game.handle_touch(0, false, pos)
	game.free()


func _test_deep_in_game() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var pimple := game.spawn_pimple(Pimple.Kind.DEEP)
	pimple.set_stage(Pimple.State.RIPE)
	_pop_with_touch(game, pimple, 0.7)
	_check_eq(game.score, 50, "deep first press: 50 points")
	_check_eq(game.streak, 1, "deep first press: combo +1")
	_check(_effect_texts(game).has("Nochmal! +50"), "deep first press: text Nochmal!")
	_check_eq(pimple.state, Pimple.State.RIPE, "deep first press: no pop")
	_pop_with_touch(game, pimple, 0.7)
	_check_eq(game.score, 50 + 300, "deep second press: 200 times 1.5")
	_check_eq(game.streak, 2, "deep second press: combo +1")
	_check_eq(pimple.state, Pimple.State.POPPED, "deep second press pops")

	pimple = game.spawn_pimple(Pimple.Kind.DEEP)
	pimple.set_stage(Pimple.State.RIPE)
	_pop_with_touch(game, pimple, 0.7)
	_pop_with_touch(game, pimple, 0.3)
	_check_eq(game.streak, 0, "deep too weak: combo reset")
	_check(is_equal_approx(game.aua, _balancing.aua_too_weak), "deep too weak: Aua +5")
	var before := game.score
	_pop_with_touch(game, pimple, 0.9)
	_check_eq(game.score - before, _balancing.points_too_hard, "deep too hard: 50 flat")
	_check_eq(pimple.state, Pimple.State.POPPED, "deep too hard pops")

	pimple = game.spawn_pimple(Pimple.Kind.DEEP)
	pimple.set_stage(Pimple.State.OVERRIPE)
	before = game.score
	pimple.advance(_balancing.overripe_time + 0.1)
	_check_eq(game.score - before, _balancing.points_burst, "deep burst: -50")
	game.free()


func _test_boss_in_game() -> void:
	var game := await _new_game(ONLY_NORMAL)
	var boss := game.spawn_pimple(Pimple.Kind.BOSS)
	var pos := boss.global_position
	_check(game.pimple_at(pos + Vector2(boss.touch_radius() - 4.0, 0)) == boss, "boss touch area")
	_check(game.pimple_at(pos + Vector2(boss.touch_radius() + 4.0, 0)) == null, "boss touch edge")
	_pop_with_touch(game, boss, 0.9)
	_check_eq(game.score, 0, "boss too hard: no points")
	_check(is_equal_approx(game.aua, _balancing.aua_too_hard), "boss too hard: Aua +15")
	_check_eq(boss.state, Pimple.State.RIPE, "boss too hard: no pop")
	game.aua = 0.0
	var gains: Array[int] = []
	for pressure in [0.7, 0.75, 0.75]:
		var before := game.score
		_pop_with_touch(game, boss, pressure)
		gains.append(game.score - before)
	_check_eq(gains, [150, 225, 300], "boss phases: 150 times multiplier each")
	_check_eq(game.streak, 3, "boss: combo +1 per phase")
	_check_eq(boss.state, Pimple.State.POPPED, "boss pops after the third phase")
	game.free()

	# The boss counts toward "all resolved".
	var overrides := ONLY_NORMAL.duplicate()
	overrides.merge({"normal_count": 1, "boss_count": 1, "pimples_at_start": 2}, true)
	game = await _new_game(overrides)
	game.advance(FRAME)
	var pimples := game.active_pimples()
	_check_eq(pimples.size(), 2, "one normal and the boss")
	pimples[0].set_stage(Pimple.State.RIPE)
	_pop_with_touch(game, pimples[0], 0.7)
	_check(not game.ended, "not ended while the boss is left")
	for pressure in [0.7, 0.75, 0.75]:
		_pop_with_touch(game, pimples[1], pressure)
	_check(game.ended, "ended when the boss is popped")
	_check_eq(game.end_reason, Game.EndReason.DONE, "boss popped: DONE")
	game.free()
	reset_save()


func _test_hints() -> void:
	var game := await _new_game(ONLY_NORMAL)
	game.spawn_pimple(Pimple.Kind.NORMAL)
	_check_eq(_effect_texts(game), [], "no hint for a normal pimple")
	game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	game.spawn_pimple(Pimple.Kind.DEEP)
	game.spawn_pimple(Pimple.Kind.BOSS)
	game.spawn_pimple(Pimple.Kind.DEEP)
	_check_eq(
		_effect_texts(game), ["Wischen!", "Zweimal!", "Boss! Dreimal!"], "one hint per new type"
	)
	game.free()


func _test_spawning() -> void:
	var game := await _new_game({})
	var level := game.level
	game.advance(FRAME)
	_check_eq(game.spawned, level.pimples_at_start, "pimples at start")
	var time := FRAME
	var max_active := 0
	var spawned_after_first_interval := -1
	while not game.ended and time < level.time_limit + 5.0:
		game.advance(FRAME)
		time += FRAME
		max_active = maxi(max_active, game.active_pimples().size())
		if spawned_after_first_interval < 0 and time >= level.spawn_interval + 0.05:
			spawned_after_first_interval = game.spawned
	_check_eq(spawned_after_first_interval, level.pimples_at_start + 1, "one more after interval")
	_check(
		max_active <= level.max_pimples_on_screen, "never more than 4 on screen (%d)" % max_active
	)
	_check_eq(game.spawned, level.pimple_total(), "all pimples spawned")
	_check(game.ended, "untouched level ends")
	_check_eq(game.end_reason, Game.EndReason.TIME_UP, "untouched level: blackheads and boss stay")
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
			var kinds := [Pimple.Kind.NORMAL, Pimple.Kind.DEEP, Pimple.Kind.BLACKHEAD]
			kinds.append(Pimple.Kind.BOSS if trial % 2 == 0 else Pimple.Kind.NORMAL)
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
	var overrides := ONLY_NORMAL.duplicate()
	overrides.merge({"normal_count": 3, "pimples_at_start": 3}, true)
	var game := await _new_game(overrides)
	game.advance(FRAME)
	var pimples := game.active_pimples()
	_check_eq(pimples.size(), 3, "three pimples at start")
	for pimple in pimples:
		_check(not game.ended, "not ended before all are resolved")
		pimple.set_stage(Pimple.State.RIPE)
		_pop_with_touch(game, pimple, 0.7)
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
	var game := await _new_game({})
	game.advance(FRAME)
	var pimple: Pimple = game.active_pimples()[0]
	pimple.set_stage(Pimple.State.UNRIPE)
	var presses_needed := ceili(_balancing.aua_max / _balancing.aua_unripe)
	for i in presses_needed:
		_check(not game.ended, "not fled after %d unripe presses" % i)
		_pop_with_touch(game, pimple, 0.5)
	_check(game.ended, "level ends when Aua reaches 100")
	_check_eq(game.end_reason, Game.EndReason.FLED, "end reason FLED")
	game.free()


func _test_end_titles() -> void:
	_check_eq(Game.end_title(Game.EndReason.DONE, 0), "Das war nix!", "done with 0 stars")
	_check_eq(Game.end_title(Game.EndReason.DONE, 1), "Geschafft!", "done with 1 star")
	_check_eq(Game.end_title(Game.EndReason.DONE, 3), "Geschafft!", "done with 3 stars")
	_check_eq(Game.end_title(Game.EndReason.TIME_UP, 0), "Zeit um!", "time up")
	_check_eq(Game.end_title(Game.EndReason.FLED, 2), "Er ist geflüchtet!", "fled")
	var overrides := ONLY_NORMAL.duplicate()
	overrides.merge({"normal_count": 1, "pimples_at_start": 1}, true)
	var game := await _new_game(overrides)
	game.advance(FRAME)
	var pimple: Pimple = game.active_pimples()[0]
	pimple.set_stage(Pimple.State.RIPE)
	_pop_with_touch(game, pimple, 0.9)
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


func _test_level_composition() -> void:
	var expected := {
		"face": ["Gesicht", 10, 2, 0, 1],
		"back": ["Rücken", 9, 3, 2, 1],
		"chest": ["Brust", 9, 3, 3, 1],
	}
	var ids: Array[String] = []
	for level in GameState.levels:
		ids.append(level.id)
	_check_eq(ids, ["face", "back", "chest"], "levels in order")
	for level in GameState.levels:
		var want: Array = expected.get(level.id, ["?", 0, 0, 0, 0])
		var got := [
			level.title,
			level.normal_count,
			level.blackhead_count,
			level.deep_count,
			level.boss_count
		]
		_check_eq(got, want, "%s: title and counts" % level.id)
		_check_eq(level.pimples_at_start, 3, "%s: 3 at the start" % level.id)
		_check_eq(level.max_pimples_on_screen, 4, "%s: at most 4 on screen" % level.id)
		_check(level.time_limit <= 90.0, "%s: time limit at most 90 s" % level.id)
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
						_pop_with_touch(game, pimple, 0.72)
		_check_eq(kinds.size(), level.pimple_total(), "%s: everything spawned" % level.id)
		_check_eq(kinds.back(), Pimple.Kind.BOSS, "%s: boss spawned last" % level.id)
		_check(game.ended and game.end_reason == Game.EndReason.DONE, "%s: all resolved" % level.id)
		game.free()
	reset_save()


func _test_back_twitch() -> void:
	var back: LevelData = GameState.levels[1]
	var game := await _new_game({"normal_count": 0, "blackhead_count": 0, "deep_count": 0}, back)
	var character: Character = game.get_node("%Character")
	game.advance(FRAME)
	var boss: Pimple = null
	for pimple in game.active_pimples():
		if pimple.kind == Pimple.Kind.BOSS:
			boss = pimple
	var first := character.next_twitch_in()
	_check(first >= 8.0 - FRAME and first <= 12.0, "first twitch after 8 to 12 s (%.2f)" % first)
	var rest := boss.global_position
	# Run until the twitch starts and press the boss shortly before it.
	while character.next_twitch_in() > 0.3:
		game.advance(FRAME)
	_check_eq(character.twitch_offset, Vector2.ZERO, "no offset before the twitch")
	game.handle_touch(0, true, rest)
	_check_eq(boss.state, Pimple.State.PRESSING, "boss pressed before the twitch")
	var max_offset := 0.0
	var twitch_time := 0.0
	var moved_with := true
	for i in int(1.0 / FRAME):
		game.advance(FRAME)
		if character.is_twitching():
			twitch_time += FRAME
		max_offset = maxf(max_offset, absf(character.twitch_offset.x))
		var shift := boss.global_position - rest
		moved_with = moved_with and shift.is_equal_approx(character.twitch_offset)
	_check(absf(max_offset - back.twitch_distance) < 1.0, "twitch moves 40 px (%.1f)" % max_offset)
	_check(absf(twitch_time - back.twitch_duration) <= FRAME * 1.5, "twitch lasts 0.6 s")
	_check(moved_with, "pimples move with the twitch")
	_check_eq(character.twitch_offset, Vector2.ZERO, "back in place after the twitch")
	_check_eq(boss.state, Pimple.State.PRESSING, "press continues through the twitch")
	boss.pressure = 0.7
	game.handle_touch(0, false, rest + Vector2(30, 0))
	_check_eq(boss.hits_done, 1, "press through the twitch is judged normally")
	var next := character.next_twitch_in()
	_check(next >= 8.0 - FRAME and next <= 12.0, "next twitch after 8 to 12 s (%.2f)" % next)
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
	var game := await _new_game(ONLY_NORMAL, chest)
	var pimple := game.spawn_pimple()
	pimple.set_stage(Pimple.State.OVERRIPE)
	pimple.advance(_balancing.overripe_time * 0.75 - 0.05)
	_check_eq(pimple.state, Pimple.State.OVERRIPE, "chest: still overripe before 0.75 x 3 s")
	pimple.advance(0.1)
	_check_eq(pimple.state, Pimple.State.BURST, "chest: bursts after 0.75 x 3 s")
	game.free()


func _test_sound_manager_silent() -> void:
	for sound_name in ["pop", "ouch_small", "ouch_big", "fail", "win", "unknown"]:
		_check(not SoundManager.has_sound(sound_name), "no file for %s" % sound_name)
		SoundManager.play(sound_name)
