extends "res://tests/test_base.gd"
## The spoken intro (INTRO_PLAN.md 3.5): cards in order with their memos, the buttons
## after each memo, replay and next, the play button, no sound, the plane and the mouth
## of card 2, frame rate independence and leaving the scene.

const INTRO_SCENE := "res://scenes/intro.tscn"


func run_tests() -> void:
	SoundManager.effects_on = true
	await _test_cards_in_order()
	await _test_replay()
	await _test_music()
	_test_pimple()
	await _test_wait_for_tap()
	await _test_without_sound()
	await _test_card_two()
	await _test_frame_rate()
	await _test_away()
	await _test_leaving()


## Opens the intro as the current scene; its clock is driven by the test.
func _open_intro() -> Intro:
	get_tree().change_scene_to_file(INTRO_SCENE)
	_check(await _wait_for_scene("Intro"), "intro opened")
	var intro: Intro = get_tree().current_scene
	intro.set_process(false)
	return intro


## Seconds until the current card's memo counts as over.
func _memo_time(intro: Intro) -> float:
	return intro.memo_stream.get_length() + Intro.MEMO_TAIL


## Lets the memo run out and the buttons pop in completely.
func _finish_memo(intro: Intro) -> void:
	intro.advance(_memo_time(intro) + Intro.POP_TIME + 0.05)
	await get_tree().process_frame


func _test_cards_in_order() -> void:
	var intro := await _open_intro()
	var player: AudioStreamPlayer = _scene_node("%MemoPlayer")
	var ends: Array[int] = []
	intro.finished.connect(func() -> void: ends.append(intro.card_number))
	_check_eq(intro.card_number, 1, "card 1 shows first")
	_check(not intro.waiting_for_tap, "no play button outside a browser")
	for number in range(1, Intro.CARDS.size() + 1):
		var what := "card %d: " % number
		_check_eq(intro.card_number, number, what + "in order")
		_check(intro.card.get_script() == Intro.CARDS[number - 1], what + "its own drawing")
		var stream := SoundManager.get_stream("intro_%d" % number)
		_check(stream != null, what + "intro_%d exists" % number)
		_check(intro.memo_stream == stream, what + "plays intro_%d" % number)
		_check(intro.memo_playing and player.playing, what + "the memo starts by itself")
		_check(not intro.buttons_shown, what + "no buttons while it plays")
		_check(not _scene_node("%Buttons").visible, what + "buttons hidden")
		# A tap where next will be does nothing yet.
		await _tap_button("%NextButton")
		_check_eq(intro.card_number, number, what + "next not clickable while it plays")
		intro.advance(_memo_time(intro) - 0.05)
		_check(not intro.buttons_shown, what + "still no buttons just before the end")
		intro.advance(0.1)
		_check(intro.buttons_shown and not intro.memo_playing, what + "buttons after length + tail")
		intro.advance(Intro.POP_TIME)
		await get_tree().process_frame
		await _tap_button("%NextButton")
	_check(intro.is_leaving(), "next on card 5 starts the way out")
	_check_eq(ends.size(), 0, "not finished at once")
	_check(not intro.buttons_shown, "no buttons on the way out")
	_check_eq(SoundManager.music_level, 1.0, "the music is at its volume when the way out starts")
	var pops := SoundManager.active_sounds()
	intro.advance(Intro.LEAVE_FADE / 2.0)
	if Intro.MUSIC_ON:
		_check(absf(SoundManager.music_level - 0.5) < 0.01, "half way the music is half as loud")
	intro.advance(Intro.LEAVE_FADE / 2.0 + 0.01)
	if Intro.MUSIC_ON:
		_check_eq(SoundManager.music_level, 0.0, "then it is silent")
	_check_eq(SoundManager.active_sounds(), pops + 1, "the pimple pops with a sound")
	_check_eq(ends.size(), 0, "not finished while it bursts")
	intro.advance(Intro.LEAVE_BURST)
	_check_eq(ends, [5] as Array[int], "after the burst finished is emitted once")
	intro.next()
	intro.advance(5.0)
	_check_eq(ends.size(), 1, "finished only once")
	_check(not player.playing, "nothing plays after the end")


func _test_replay() -> void:
	var intro := await _open_intro()
	var player: AudioStreamPlayer = _scene_node("%MemoPlayer")
	await _finish_memo(intro)
	_check(intro.buttons_shown, "buttons after the first memo")
	for size: Vector2 in [_scene_node("%ReplayButton").size, _scene_node("%NextButton").size]:
		_check(size.x >= 96.0 and size.y >= 96.0, "button at least 96 px (%s)" % size)
	_check(
		(
			_scene_node("%ReplayButton").get_global_rect().get_center().x
			< _scene_node("%NextButton").get_global_rect().get_center().x
		),
		"replay left of next"
	)
	await _tap_button("%ReplayButton")
	_check_eq(intro.card_number, 1, "replay stays on the card")
	_check(intro.memo_playing and player.playing, "replay plays the memo again")
	_check(intro.memo_stream == SoundManager.get_stream("intro_1"), "the same memo")
	_check(not intro.buttons_shown, "replay hides the buttons")
	intro.advance(_memo_time(intro) - 0.05)
	_check(not intro.buttons_shown, "the memo runs from the start again")
	intro.advance(0.1)
	_check(intro.buttons_shown, "the buttons come back after it")


## With Intro.MUSIC_ON the intro's own music loops quietly under all cards, whatever
## the memos do, and obeys the music switch. Without it no music is started.
func _test_music() -> void:
	SoundManager.stop_all()
	var intro := await _open_intro()
	var music: AudioStreamPlayer = SoundManager.get_node("Music")
	_check(SoundManager.has_sound(Intro.MUSIC), "there is music for the intro")
	if not Intro.MUSIC_ON:
		_check(not music.playing, "music off in the code: none is started")
		await _finish_memo(intro)
		await _tap_button("%NextButton")
		_check(not music.playing, "nor on card 2")
		return
	_check_eq(SoundManager.music_name, Intro.MUSIC, "the intro asks for its music")
	_check(SoundManager.is_music_playing(), "it plays from card 1 on")
	_check_eq(music.volume_db, Intro.MUSIC_VOLUME_DB, "at the intro's volume")
	_check(Intro.MUSIC_VOLUME_DB < SoundManager.MUSIC_VOLUME_DB, "quieter than the game's music")
	_check(music.stream.get("loop") == true, "it loops")
	var stream := music.stream
	await _finish_memo(intro)
	await _tap_button("%ReplayButton")
	await _finish_memo(intro)
	await _tap_button("%NextButton")
	_check_eq(intro.card_number, 2, "on card 2")
	_check(music.playing and music.stream == stream, "the same music goes on across the cards")
	SoundManager.music_on = false
	_check(not SoundManager.is_music_playing(), "music switched off: silent")
	_check(intro.memo_playing, "the memo still speaks")
	SoundManager.music_on = true
	_check(SoundManager.is_music_playing(), "and on again")
	SoundManager.stop_all()
	SoundManager.music_on = false
	intro.start(false)
	_check(not music.playing, "started with the music off: it is not started at all")
	SoundManager.music_on = true
	_check(SoundManager.is_music_playing(), "switched on: now it plays")


## Card 3: the pimple stays where it is and only breathes (it and its cream change
## size), and his still mouth is out of the picture. Cards 4 and 5 show it on his
## forehead.
func _test_pimple() -> void:
	var card := _loose_card(3)
	var at: Vector2 = card.call("pimple_center")
	var radii: Array[float] = []
	var creams: Array[float] = []
	var moved := false
	for i in 60:
		card.advance(IntroPimple.BREATH_PERIOD / 60.0)
		radii.append(card.call("pimple_radius"))
		creams.append(card.call("cream_radius"))
		moved = moved or not (card.call("pimple_center") as Vector2).is_equal_approx(at)
	_check(not moved, "card 3: the pimple does not move about")
	_check(
		Rect2(Vector2.ZERO, IntroCard.AREA).has_point(at), "card 3: the pimple is in the picture"
	)
	var swell: float = radii.max() / radii.min()
	_check(swell > 1.08 and swell < 1.25, "card 3: the pimple gets a little bigger and smaller")
	_check(creams.max() / creams.min() > 1.2, "card 3: its cream changes size too")
	_check(creams.max() < radii.min() * 0.6, "card 3: the cream stays inside the pimple")
	_check(not card.call("shows", IntroPaint.MOUTH_CENTER), "card 3: the mouth is not shown")
	for eye in IntroPaint.EYES:
		_check(card.call("shows", eye), "card 3: the eyes are shown")
	card.free()
	for number: int in [4, 5]:
		var with_pimple := _loose_card(number)
		var figure: IntroFigure = with_pimple.get("_figure")
		_check(figure.pimple, "card %d: the pimple on his forehead" % number)
		with_pimple.free()
	for number: int in [1, 2]:
		var without := _loose_card(number)
		_check(
			not (without.get("_figure") as IntroFigure).pimple, "card %d: no pimple yet" % number
		)
		without.free()


func _test_wait_for_tap() -> void:
	var intro := await _open_intro()
	var player: AudioStreamPlayer = _scene_node("%MemoPlayer")
	intro.start(true)
	_check(intro.waiting_for_tap, "start(true) waits for the tap")
	_check(_scene_node("%PlayButton").visible, "the play button shows")
	_check(not intro.memo_playing and not player.playing, "no memo before the tap")
	intro.advance(20.0)
	_check(not intro.memo_playing and not intro.buttons_shown, "still nothing without the tap")
	_check(intro.card.time > 19.0, "the picture moves while it waits")
	await _tap_button("%PlayButton")
	_check(not intro.waiting_for_tap and not _scene_node("%PlayButton").visible, "tap: play hides")
	_check(intro.memo_playing and player.playing, "the tap starts the memo")
	_check_eq(intro.card_number, 1, "still card 1")
	await _finish_memo(intro)
	_check(intro.buttons_shown, "then as usual")


func _test_without_sound() -> void:
	var intro := await _open_intro()
	var player: AudioStreamPlayer = _scene_node("%MemoPlayer")
	SoundManager.effects_on = false
	intro.start(false)
	_check(not intro.memo_playing and not player.playing, "effects off: no memo plays")
	intro.advance(Intro.MIN_SHOW - 0.05)
	_check(not intro.buttons_shown, "effects off: the card stays a moment")
	intro.advance(0.1)
	_check(intro.buttons_shown, "effects off: buttons after the minimum time")
	intro.advance(Intro.POP_TIME)
	await get_tree().process_frame
	await _tap_button("%NextButton")
	_check_eq(intro.card_number, 2, "effects off: next works")
	_check(not player.playing, "effects off: still silent")
	SoundManager.effects_on = true


func _test_card_two() -> void:
	var intro := await _open_intro()
	await _finish_memo(intro)
	await _tap_button("%NextButton")
	_check_eq(intro.card_number, 2, "card 2")
	var card := intro.card
	var mouths: Array[float] = []
	for i in 40:
		intro.advance(0.05)
		mouths.append(card.call("mouth_open"))
	_check(mouths.max() - mouths.min() > 0.3, "card 2: the mouth moves while the memo plays")
	intro.advance(_memo_time(intro))
	var still: Array[float] = []
	for i in 40:
		intro.advance(0.05)
		still.append(card.call("mouth_open"))
	_check_eq(still.max(), 0.0, "card 2: the mouth rests once the memo is over")

	# The plane: across, away for its pause, again.
	var plane := _loose_card(2)
	var fly: float = plane.get("FLY_TIME")
	var pause: float = plane.get("PAUSE_TIME")
	_check(plane.call("plane_flying"), "plane: flying at the start")
	var start_x: float = plane.call("plane_position").x
	plane.advance(fly * 0.5)
	_check(plane.call("plane_flying"), "plane: still crossing halfway")
	var half_x: float = plane.call("plane_position").x
	_check(half_x > start_x, "plane: it moves across")
	plane.advance(fly * 0.5 + 0.1)
	_check(not plane.call("plane_flying"), "plane: gone after crossing")
	plane.advance(pause - 0.2)
	_check(not plane.call("plane_flying"), "plane: stays away for its pause")
	plane.advance(0.2)
	_check(plane.call("plane_flying"), "plane: comes again")
	_check(plane.call("plane_position").x < half_x, "plane: from the start side again")
	var rect := plane.visible_rect()
	_check(plane.call("plane_position").x < rect.position.x, "plane: comes in from out of sight")
	plane.free()


func _test_frame_rate() -> void:
	var intros: Array[Intro] = []
	for i in 2:
		var intro: Intro = load(INTRO_SCENE).instantiate()
		add_child(intro)
		intro.set_process(false)
		intro.start(false)
		intros.append(intro)
	# One big step and many small ones, across the end of the memo and the buttons' pop.
	var total := _memo_time(intros[0]) + 0.13
	intros[0].advance(total)
	var steps := int(total / FRAME)
	for i in steps:
		intros[1].advance(FRAME)
	intros[1].advance(total - steps * FRAME)
	var a := intros[0]
	var b := intros[1]
	_check(a.buttons_shown and b.buttons_shown, "frame rate: buttons in both")
	_check(absf(a.card.time - b.card.time) < 1e-4, "frame rate: same card time")
	_check(absf(a.card.talk_time - b.card.talk_time) < 1e-4, "frame rate: same talking time")
	var scale_a: Vector2 = a.get_node("%Buttons").scale
	var scale_b: Vector2 = b.get_node("%Buttons").scale
	_check(scale_a.is_equal_approx(scale_b), "frame rate: buttons popped as far")
	for intro in intros:
		intro.free()
	# The card animations are functions of their time.
	for number in range(1, Intro.CARDS.size() + 1):
		var cards: Array[IntroCard] = []
		for i in 2:
			var card := _loose_card(number)
			card.talking = true
			cards.append(card)
		cards[0].advance(3.7)
		for i in 222:
			cards[1].advance(3.7 / 222.0)
		var what := "frame rate: card %d " % number
		_check(absf(cards[0].time - cards[1].time) < 1e-4, what + "time")
		for probe: String in [
			"mouth_open",
			"plane_position",
			"pimple_radius",
			"cream_radius",
			"pimple_center",
			"jolt",
			"fire_sway"
		]:
			if cards[0].has_method(probe):
				var one: Variant = cards[0].call(probe)
				var other: Variant = cards[1].call(probe)
				var close: bool = (
					(one as Vector2).is_equal_approx(other)
					if one is Vector2
					else absf(float(one) - float(other)) < 1e-3
				)
				_check(close, what + probe)
		for card in cards:
			card.free()


## Card `number` on its own, the size of the base area.
func _loose_card(number: int) -> IntroCard:
	var card: IntroCard = Intro.CARDS[number - 1].new()
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	add_child(card)
	card.size = IntroCard.AREA
	return card


## Outside a browser frames go on while the app is left: the memo pauses and its
## timer and the card stand still until the app is back.
func _test_away() -> void:
	var intro := await _open_intro()
	var player: AudioStreamPlayer = _scene_node("%MemoPlayer")
	intro.advance(1.0)
	var time := intro.card.time
	var talk := intro.card.talk_time
	SoundManager.set_away(true)
	intro.advance(_memo_time(intro) + 5.0)
	_check(intro.memo_playing and not intro.buttons_shown, "away: the memo is not over")
	_check(player.stream_paused, "away: the memo pauses")
	_check_eq([intro.card.time, intro.card.talk_time], [time, talk], "away: the card stands still")
	SoundManager.set_away(false)
	intro.advance(FRAME)
	_check(player.playing and not player.stream_paused, "back: the memo goes on")
	_check(absf(intro.card.time - time - FRAME) < 1e-4, "back: the card moves on")
	intro.advance(_memo_time(intro) - 1.0 - 2.0 * FRAME)
	_check(not intro.buttons_shown, "back: the memo has its full length")
	intro.advance(2.0 * FRAME)
	_check(intro.buttons_shown, "back: then the buttons")


func _test_leaving() -> void:
	var intro := await _open_intro()
	var player: AudioStreamPlayer = _scene_node("%MemoPlayer")
	_check(player.playing, "a memo plays before leaving")
	var after: Array[bool] = []
	intro.tree_exited.connect(func() -> void: after.append(player.playing))
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "left the intro")
	_check_eq(after, [false] as Array[bool], "leaving the scene stops the memo")
