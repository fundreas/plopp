extends "res://tests/test_base.gd"
## The grip loop: while two thumbs hold a pimple it plays, its volume follows the
## progress (and fades when the thumbs ease off), and it stops whenever
## the grip ends, the effects are off or the page is left. None for blackheads.

## volume_db is a 32-bit float inside the player.
const NEAR := 0.0001


func run_tests() -> void:
	_test_values()
	await _test_follows_pressure()
	await _test_pull_and_deep()
	await _test_stops_with_grip()
	await _test_stops_on_pause_and_end()
	await _test_effects_and_away()
	await _test_no_blackhead()


## A quiet game with a single evenly grown `kind`, ripe, at a whole-pixel position.
func _game_with(kind: Pimple.Kind) -> Array:
	var game := await _new_game(QUIET)
	for other in game.pimples():
		other.free()
	var pimple := game.spawn_pimple(kind)
	pimple.set_stage(Pimple.State.RIPE)
	pimple.lead = 0.0
	pimple.global_position = pimple.global_position.round()
	return [game, pimple]


## The volume the game should have set for `pimple` right now.
func _expected_volume(pimple: Pimple) -> float:
	var pressure := (pimple.pressure_left + pimple.pressure_right) / 2.0
	return _balancing.grip_volume_db(pressure, pimple.progress)


func _test_values() -> void:
	_check(SoundManager.has_sound("grip"), "there is a file for grip")
	var stream := SoundManager.get_stream("grip")
	_check(stream is AudioStreamOggVorbis, "grip is an ogg")
	_check(stream.get_length() > 2.0, "grip is a loop of some seconds")
	_check_eq(_balancing.grip_volume_quiet_db, -40.0, "grip volume: -40 dB at first")
	_check_eq(_balancing.grip_volume_full_db, -14.0, "grip volume: -14 dB before the pop")
	_check_eq(_balancing.grip_volume_press, 0.3, "grip volume: full from pressure 0.3")
	_check(
		_balancing.grip_volume_full_db <= SoundManager.MUSIC_VOLUME_DB,
		"never louder than the music"
	)
	_check(is_equal_approx(_balancing.grip_volume_db(1.0, 0.0), -40.0), "no progress: quiet")
	_check(is_equal_approx(_balancing.grip_volume_db(1.0, 1.0), -14.0), "full progress: full")
	_check(is_equal_approx(_balancing.grip_volume_db(1.0, 0.5), -27.0), "half way: between")
	_check(is_equal_approx(_balancing.grip_volume_db(0.0, 1.0), -40.0), "no pressure: quiet")
	_check(is_equal_approx(_balancing.grip_volume_db(0.15, 1.0), -27.0), "eased off: fading")
	_check(is_equal_approx(_balancing.grip_volume_db(2.0, 2.0), -14.0), "it stops at full")


func _test_follows_pressure() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var player: AudioStreamPlayer = SoundManager.get_node("Grip")
	_check(not SoundManager.is_grip_playing(), "no grip sound before the grip")
	_grip(game, pimple)
	game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "the grip sound plays while gripped")
	_check(absf(SoundManager.grip_volume_db + 40.0) < NEAR, "at first: nearly silent")

	_press_to(game, pimple, 0.5, 0.5)
	for i in 20:
		game.advance(FRAME)
	var early_volume := SoundManager.grip_volume_db
	_check(pimple.progress > 0.1, "the progress went up")
	_check(absf(early_volume - _expected_volume(pimple)) < NEAR, "volume from the formula")
	_check(early_volume > -40.0 + 2.0, "with the progress it gets louder")
	for i in 20:
		game.advance(FRAME)
	_check(SoundManager.grip_volume_db > early_volume + 1.0, "more progress: louder again")
	_check_eq(player.pitch_scale, 1.0, "the pitch never changes")
	var pressed_volume := SoundManager.grip_volume_db

	# Easing off: the progress stays, the sound fades.
	_press_to(game, pimple, 0.1, 0.1)
	game.advance(FRAME)
	_check(SoundManager.grip_volume_db < pressed_volume - 1.0, "easing off makes it quieter")
	_check(absf(SoundManager.grip_volume_db - _expected_volume(pimple)) < NEAR, "eased: formula")
	_press_to(game, pimple, 0.0, 0.0)
	game.advance(FRAME)
	_check(absf(SoundManager.grip_volume_db + 40.0) < NEAR, "let loose: nearly silent again")
	_check(SoundManager.is_grip_playing(), "but it goes on while held")
	_lift(game, pimple)
	game.free()


func _test_pull_and_deep() -> void:
	var made := await _game_with(Pimple.Kind.PULL)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple)
	_press_to(game, pimple, 0.5, 0.5)
	for i in 20:
		game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "pull: the same sound")
	_check(absf(SoundManager.grip_volume_db - _expected_volume(pimple)) < NEAR, "pull: formula")
	_check(SoundManager.grip_volume_db > -40.0 + 2.0, "pulling on makes it louder")
	_lift(game, pimple)
	game.free()

	# The deep one squeezes, then pulls: the sound goes on, from quiet again.
	made = await _game_with(Pimple.Kind.DEEP)
	game = made[0]
	pimple = made[1]
	_grip(game, pimple)
	var time := 0.0
	while pimple.section == 0 and time < 10.0:
		var want := _calm_aim(pimple)
		_press_to(game, pimple, want, want)
		game.advance(FRAME)
		time += FRAME
	_check_eq(pimple.section, 1, "deep: the squeeze section is done")
	pimple.lead = 0.0
	_press_to(game, pimple, 0.0, 0.0)
	game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "deep: the sound goes on into the pull")
	_check(absf(SoundManager.grip_volume_db - _expected_volume(pimple)) < NEAR, "deep: formula")
	_lift(game, pimple)
	game.free()


func _test_stops_with_grip() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	_grip(game, pimple)
	_press_to(game, pimple, 0.3, 0.3)
	game.advance(FRAME)
	_lift(game, pimple)
	_check(not SoundManager.is_grip_playing(), "lifting the thumbs stops it")
	game.advance(FRAME)
	_check(not SoundManager.is_grip_playing(), "and it stays off")

	# The pop: off at once, before the thumbs lift.
	_grip(game, pimple)
	var time := 0.0
	while pimple.state == Pimple.State.PRESSING and time < 10.0:
		var want := _calm_aim(pimple)
		_press_to(game, pimple, want, want)
		game.advance(FRAME)
		time += FRAME
	_check_eq(pimple.state, Pimple.State.POPPED, "worked until the pop")
	_check(not SoundManager.is_grip_playing(), "the pop stops it")
	_lift(game, pimple)

	# Crushed.
	pimple = game.spawn_pimple(Pimple.Kind.SQUEEZE)
	pimple.set_stage(Pimple.State.RIPE)
	pimple.global_position = pimple.global_position.round()
	_grip(game, pimple)
	time = 0.0
	while pimple.state == Pimple.State.PRESSING and time < 10.0:
		_press_to(game, pimple, 1.0, 0.0)
		game.advance(FRAME)
		time += FRAME
	_check_eq(pimple.state, Pimple.State.CRUSHED, "pressed lopsided until crushed")
	_check(not SoundManager.is_grip_playing(), "crushing stops it")
	_lift(game, pimple)
	# Its sore spot must not be under the next grip.
	pimple.free()

	# The game leaves the tree while gripped.
	pimple = game.spawn_pimple(Pimple.Kind.SQUEEZE)
	pimple.set_stage(Pimple.State.RIPE)
	pimple.global_position = pimple.global_position.round()
	_grip(game, pimple)
	game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "gripped again: it plays")
	game.free()
	_check(not SoundManager.is_grip_playing(), "the game going away stops it")


func _test_stops_on_pause_and_end() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var menu: PauseMenu = game.get_node("%PauseMenu")
	_grip(game, pimple)
	_press_to(game, pimple, 0.3, 0.3)
	game.advance(FRAME)
	game.pause()
	_check(menu.visible, "paused")
	_check(not SoundManager.is_grip_playing(), "the pause stops it")
	menu.close()
	game.advance(FRAME)
	_check(not SoundManager.is_grip_playing(), "after the pause it waits for a new grip")

	_grip(game, pimple)
	_press_to(game, pimple, 0.3, 0.3)
	game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "a new grip plays it again")
	game.end_level(Game.EndReason.TIME_UP)
	_check(not SoundManager.is_grip_playing(), "the level end stops it")
	game.advance(FRAME)
	_check(not SoundManager.is_grip_playing(), "and it stays off after the end")
	game.free()
	reset_save()


func _test_effects_and_away() -> void:
	var made := await _game_with(Pimple.Kind.SQUEEZE)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var menu: PauseMenu = game.get_node("%PauseMenu")
	SoundManager.effects_on = false
	_grip(game, pimple)
	_press_to(game, pimple, 0.3, 0.3)
	game.advance(FRAME)
	_check(game.gripped() == pimple, "effects off: the grip works")
	_check(not SoundManager.is_grip_playing(), "effects off: no grip sound")
	SoundManager.effects_on = true
	game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "effects on again: it plays")
	SoundManager.effects_on = false
	_check(not SoundManager.is_grip_playing(), "switching the effects off stops it")
	SoundManager.effects_on = true
	game.advance(FRAME)
	_check(SoundManager.is_grip_playing(), "effects on: it plays again")

	SoundManager.set_away(true)
	_check(not SoundManager.is_grip_playing(), "leaving the page stops it")
	_check(menu.visible and not game.is_holding(), "leaving pauses the round and lets go")
	SoundManager.play_grip(0.0)
	_check(not SoundManager.is_grip_playing(), "while away it does not start")
	SoundManager.set_away(false)
	_check(not SoundManager.is_grip_playing(), "back: still off until a new grip")
	menu.close()
	game.free()


func _test_no_blackhead() -> void:
	var made := await _game_with(Pimple.Kind.BLACKHEAD)
	var game: Game = made[0]
	var pimple: Pimple = made[1]
	var pos := pimple.global_position
	game.handle_touch(0, true, pos)
	game.handle_drag(0, pos + Vector2(10, 0))
	game.advance(FRAME)
	_check(game.is_holding(), "a finger holds the blackhead")
	_check(not SoundManager.is_grip_playing(), "no grip sound for a blackhead (touch)")
	game.handle_touch(0, false, pos)
	pimple = game.spawn_pimple(Pimple.Kind.BLACKHEAD)
	pos = pimple.global_position
	game.handle_mouse_button(true, pos)
	game.advance(FRAME)
	_check(game.is_holding(), "the mouse holds the blackhead")
	_check(not SoundManager.is_grip_playing(), "no grip sound for a blackhead (mouse)")
	game.handle_mouse_button(false, pos)
	game.free()
