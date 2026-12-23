class_name Tutorial
extends Control
## The tutorial (PLAN.md phases 5 and 6): runs the real Game in practice mode on the
## face (no clock, no score, no Aua meter, nothing to lose), so it cannot drift from
## the game. Each step shows one or two short sentences in the panel at the top and,
## where there is something to do, two ghost thumbs that show the motion; it goes
## on as soon as the player has done it. Steps without anything to do, and every
## step for a mouse player (who cannot work pimples), show the arrow button to go
## on. The house button (back to the menu) and the game's pause button are always
## there. Finishing or leaving marks it seen in the save file; finishing opens the
## level select.
##
## Like the Game it has no clock of its own: _process() calls advance().

enum Step { RIPENESS, GRIP, SQUEEZE, UNEVEN, MISTAKES, PULL, BLACKHEAD, SORE, DONE }
## What the ghost thumbs show: the grip, both thumbs slowly together, the thin
## side first and then both, one thumb alone, both fast and far, a swipe.
enum Ghost { NONE, GRIP, PUSH, CATCH_UP, ONE_SIDE, HARD, SWIPE }

const GAME_SCENE := preload("res://scenes/game.tscn")
## Where the tutorial's pimples sit (normalized image coordinates): one in the
## middle of the face, three side by side for the ripeness stages.
const SPOT := Vector2(0.5, 0.66)
const ROW: Array[Vector2] = [Vector2(0.24, 0.66), Vector2(0.5, 0.66), Vector2(0.76, 0.66)]
const ROW_LABELS: Array[String] = ["Noch nicht reif", "Reif!", "Platzt gleich!"]
## Seconds the three stages show before the unripe one starts to ripen.
const RIPEN_AFTER := 2.0
## Thumbs for a pull pimple land this far from it (px).
const PULL_GRIP := 100.0
## The unevenly grown pimple of step 4: its left side is this much ahead.
const UNEVEN_LEAD := 0.4
## Step 5: seconds the player has to see each reaction (lopsided, too hard), and
## seconds the closing text shows before the step goes on.
const SEE_TIME := 0.4
const MISTAKES_AFTER := 2.5
## Step 5: the pimple gives no further than this until both were seen.
const MISTAKES_HOLD := 0.2
## Ghost thumbs: height, loop time, how far they show the motion (px), and how far
## above the pimple they demonstrate while the real thumbs hold it.
const GHOST_SIZE := 110.0
const GHOST_LOOP := 2.4
const GHOST_TRAVEL := 55.0
const GHOST_LIFT := 210.0
const CAPTION_SIZE := 30

const TEXTS: Dictionary[Step, String] = {
	Step.RIPENESS: "Pickel werden reif.\nNur reife Pickel gehen auf.",
	Step.GRIP: "Leg beide Daumen links und rechts neben den Pickel. Schau auf den Pickel.",
	Step.SQUEEZE: "Drück mit beiden Daumen langsam und gleich fest. Warte, bis der Kopf kommt.",
	Step.UNEVEN: "Der ist schief. Zieh erst mit dem anderen Daumen nach, bis er rund ist.",
	Step.MISTAKES: "Drück einmal absichtlich schief:\nnur mit einem Daumen.",
	Step.PULL: "Flache lila Pickel ziehst du auseinander. Langsam und gleich weit.",
	Step.BLACKHEAD: "Mit einem Finger wegwischen.",
	Step.SORE: "Nicht anfassen, das tut weh!",
	Step.DONE: "Später kommen dicke Brocken:\nerst quetschen, dann ziehen. Los geht's!",
}
const RIPENESS_FIRST := "Reif oder nicht?\nSo sehen Pickel aus."
const REGRIP_TEXT := "Leg beide Daumen wieder neben den Pickel."
const ROUND_TEXT := "Jetzt ist er rund.\nJetzt beide gleich, bis er ploppt."
const TOO_HARD_TEXT := "Und jetzt einmal zu fest:\nbeide Daumen schnell ganz rein."
const RED_TEXT := "Rot heißt: Es tut weh.\nZu viel davon, und er ist zerquetscht."

var step: Step = Step.RIPENESS
## The real game, in practice mode.
var game: Game
## The pimple the current step is about (null for none).
var pimple: Pimple = null
## Step 5: seconds the player has seen the lopsided and the too hard reaction.
var seen_lopsided: float = 0.0
var seen_too_hard: float = 0.0

## Seconds in the current step.
var _step_time: float = 0.0
## Step 1: the three stages and which of them ripens in front of the eyes.
var _row: Array[Pimple] = []
var _ripened: bool = false
var _overripe_clock: float = 0.0
## Step 4: the player made it round once.
var _rounded: bool = false
## Step 5: seconds since both reactions were seen.
var _both_seen_time: float = 0.0
var _ghost: Ghost = Ghost.NONE
var _text: String = ""

@onready var _text_label: Label = %TextLabel
@onready var _overlay: Control = %Overlay
@onready var _home_button: Button = %HomeButton
@onready var _next_button: Button = %NextButton


func _ready() -> void:
	game = GAME_SCENE.instantiate()
	game.practice = true
	game.level = GameState.levels[0]
	game.show_result_on_end = false
	add_child(game)
	move_child(game, 0)
	game.set_process(false)
	_overlay.draw.connect(_draw_overlay)
	_home_button.pressed.connect(_to_menu)
	# "Menü" in the pause dialog leaves the same way.
	(game.get_node("%PauseMenu/%MenuButton") as Button).pressed.connect(
		SaveManager.set_tutorial_seen
	)
	_next_button.pressed.connect(_on_next_pressed)
	_enter(Step.RIPENESS)


func _process(delta: float) -> void:
	advance(delta)


## Moves the game and the tutorial forward by `delta` seconds.
func advance(delta: float) -> void:
	game.advance(delta)
	_step_time += delta
	match step:
		Step.RIPENESS:
			_update_ripeness(delta)
		Step.GRIP:
			if game.gripped() == pimple:
				_enter(Step.SQUEEZE)
			else:
				pimple.targets_left = 1.0
		Step.SQUEEZE, Step.UNEVEN, Step.PULL:
			if step == Step.UNEVEN and game.gripped() == pimple and pimple.progress > 0.05:
				_rounded = _rounded or not pimple.lopsided
			if pimple.state == Pimple.State.POPPED:
				_enter((step + 1) as Step)
			elif pimple.state == Pimple.State.CRUSHED:
				# Too much: a fresh one, the step again.
				pimple.free()
				_enter(step)
		Step.MISTAKES:
			_update_mistakes(delta)
		Step.BLACKHEAD:
			if pimple.state == Pimple.State.POPPED:
				_enter(Step.SORE)
	_update_text()
	_update_ghost()
	_next_button.visible = _shows_next()
	_overlay.queue_redraw()


## The text the panel shows right now.
func text() -> String:
	return _text


## Goes to the next step, or ends after the last (the arrow button).
func next() -> void:
	if step == Step.DONE:
		GameState.finish_tutorial()
	else:
		_enter((step + 1) as Step)


## The house: back to the menu. The tutorial counts as seen, so "Spielen" goes on
## to the levels ("So geht's" shows it again).
func _to_menu() -> void:
	SaveManager.set_tutorial_seen()
	GameState.go_to_menu()


func _on_next_pressed() -> void:
	next()


## The arrow shows where there is nothing to do, and always for the mouse (it
## cannot work the pimples). On a phone step 1 waits until the pimple has ripened.
func _shows_next() -> bool:
	match step:
		Step.RIPENESS:
			return _ripened or GameState.uses_mouse
		Step.SORE, Step.DONE:
			return true
	return GameState.uses_mouse


func _enter(new_step: Step) -> void:
	step = new_step
	_step_time = 0.0
	_row = []
	match step:
		Step.RIPENESS:
			_clear()
			for i in ROW.size():
				var one := _place(Pimple.Kind.SQUEEZE, ROW[i])
				one.set_stage([Pimple.State.UNRIPE, Pimple.State.RIPE, Pimple.State.OVERRIPE][i])
				_row.append(one)
			_ripened = false
			_overripe_clock = 0.0
		Step.GRIP:
			_clear()
			pimple = _place(Pimple.Kind.SQUEEZE, SPOT)
			pimple.targets_left = 1.0
		Step.SQUEEZE:
			# The grip from the step before goes on; a crushed one is replaced.
			if not is_instance_valid(pimple) or pimple.is_resolved():
				_clear()
				pimple = _place(Pimple.Kind.SQUEEZE, SPOT)
		Step.UNEVEN:
			_clear()
			pimple = _place(Pimple.Kind.SQUEEZE, SPOT, UNEVEN_LEAD)
			_rounded = false
		Step.MISTAKES:
			_clear()
			pimple = _place(Pimple.Kind.SQUEEZE, SPOT)
			seen_lopsided = 0.0
			seen_too_hard = 0.0
			_both_seen_time = 0.0
		Step.PULL:
			_clear()
			pimple = _place(Pimple.Kind.PULL, SPOT)
		Step.BLACKHEAD:
			_clear()
			pimple = _place(Pimple.Kind.BLACKHEAD, SPOT)
		Step.SORE:
			_clear()
			pimple = _place(Pimple.Kind.SQUEEZE, SPOT)
			pimple.set_stage(Pimple.State.BURST)
		Step.DONE:
			_clear()
			pimple = _place(Pimple.Kind.DEEP, SPOT)
			pimple.lead = 0.0
	_update_text()
	_update_ghost()
	_next_button.visible = _shows_next()
	_overlay.queue_redraw()


## Removes every pimple (and mark) from the face.
func _clear() -> void:
	for one in game.pimples():
		one.free()
	pimple = null


## A ripe pimple of `kind` at `spot` (normalized), frozen (it never bursts or
## heals here), grown evenly unless `lead` says otherwise.
func _place(kind: Pimple.Kind, spot: Vector2, lead: float = 0.0) -> Pimple:
	var one := game.spawn_pimple(kind)
	var character: Character = game.get_node("%Character")
	one.position = character.normalized_to_local(spot)
	one.set_stage(Pimple.State.RIPE)
	one.frozen = true
	one.lead = lead
	return one


## Step 1: the stages side by side; after a moment the unripe one ripens (with its
## little pop) and the overripe one's ring keeps running out and starting again.
func _update_ripeness(delta: float) -> void:
	var unripe := _row[0]
	if is_instance_valid(unripe) and not _ripened:
		if _step_time >= RIPEN_AFTER:
			unripe.frozen = false
		if unripe.state == Pimple.State.RIPE:
			unripe.frozen = true
			_ripened = true
	var overripe := _row[2]
	if is_instance_valid(overripe) and overripe.state == Pimple.State.OVERRIPE:
		overripe.frozen = false
		_overripe_clock += delta
		if _overripe_clock >= game.balancing.overripe_time * 0.9:
			overripe.set_stage(Pimple.State.OVERRIPE)
			_overripe_clock = 0.0


## Step 5: the player works it lopsided on purpose, then too hard, and sees the red
## each time (counted while the irritation rises). Until both were seen the pimple
## barely gives; one that gets crushed on the way (or pops afterwards) is replaced;
## what was seen stays.
func _update_mistakes(delta: float) -> void:
	if pimple.is_resolved():
		pimple.free()
		pimple = _place(Pimple.Kind.SQUEEZE, SPOT)
		return
	if not _mistakes_seen():
		# It does not give before both were seen, so pushing far stays too hard.
		pimple.progress = minf(pimple.progress, MISTAKES_HOLD)
	if game.gripped() == pimple and pimple.irritation_rising:
		if pimple.lopsided:
			seen_lopsided += delta
		elif pimple.too_hard and seen_lopsided >= SEE_TIME:
			seen_too_hard += delta
	if _mistakes_seen():
		_both_seen_time += delta
		if _both_seen_time >= MISTAKES_AFTER:
			_enter(Step.PULL)


func _mistakes_seen() -> bool:
	return seen_lopsided >= SEE_TIME and seen_too_hard >= SEE_TIME


func _update_text() -> void:
	var shown := TEXTS[step]
	match step:
		Step.RIPENESS:
			if not _ripened:
				shown = RIPENESS_FIRST
		Step.SQUEEZE, Step.PULL:
			if _lifted():
				shown = REGRIP_TEXT
		Step.UNEVEN:
			if _rounded:
				shown = ROUND_TEXT
			if _lifted():
				shown = REGRIP_TEXT
		Step.MISTAKES:
			if _mistakes_seen():
				shown = RED_TEXT
			elif seen_lopsided >= SEE_TIME:
				shown = TOO_HARD_TEXT
	if shown != _text:
		_text = shown
		_text_label.text = shown


## True when the thumbs let go of a pimple they already worked on.
func _lifted() -> bool:
	return game.gripped() != pimple and pimple.progress > 0.0


func _update_ghost() -> void:
	_ghost = Ghost.NONE
	if not is_instance_valid(pimple) or pimple.is_resolved():
		return
	match step:
		Step.GRIP:
			_ghost = Ghost.GRIP
		Step.SQUEEZE, Step.PULL:
			_ghost = Ghost.PUSH if game.gripped() == pimple else Ghost.GRIP
		Step.UNEVEN:
			if game.gripped() != pimple:
				_ghost = Ghost.GRIP
			else:
				_ghost = Ghost.PUSH if _rounded else Ghost.CATCH_UP
		Step.MISTAKES:
			if game.gripped() != pimple:
				_ghost = Ghost.GRIP
			elif seen_lopsided < SEE_TIME:
				_ghost = Ghost.ONE_SIDE
			elif seen_too_hard < SEE_TIME:
				_ghost = Ghost.HARD
		Step.BLACKHEAD:
			_ghost = Ghost.SWIPE


## What the ghost thumbs show now (tests and screenshots).
func ghost() -> Ghost:
	return _ghost


## Where the thumbs belong for the tutorial pimple: left and right of it.
func grip_points() -> Array[Vector2]:
	var half := PULL_GRIP
	if pimple.current_motion() == Balancing.Motion.SQUEEZE:
		half = pimple.target_offset
	var center := pimple.global_position
	return [center - Vector2(half, 0), center + Vector2(half, 0)]


func _draw_overlay() -> void:
	if step == Step.RIPENESS:
		for i in _row.size():
			var one := _row[i]
			if is_instance_valid(one) and not one.is_resolved():
				var label := ROW_LABELS[i]
				if i == 0 and one.state != Pimple.State.UNRIPE:
					label = ROW_LABELS[1]
				var at := one.global_position + Vector2(0, 78)
				Style.draw_text(_overlay, at, label, CAPTION_SIZE, Style.OUTLINE, Color.WHITE, 10)
	if _ghost != Ghost.NONE:
		_draw_ghosts()


## Two half-transparent thumbs that show the motion, in a loop.
func _draw_ghosts() -> void:
	var t := fmod(_step_time, GHOST_LOOP) / GHOST_LOOP
	var fade := clampf(minf(t * 6.0, (1.0 - t) * 6.0), 0.0, 1.0)
	if _ghost == Ghost.SWIPE:
		var from := pimple.global_position
		var at := from + Vector2(130.0 * smoothstep(0.1, 0.6, t), 0)
		_ghost_thumb(at, "", fade)
		return
	var points := grip_points()
	if _ghost != Ghost.GRIP:
		# The real thumbs hold the pimple: show it above, where it can be seen.
		for i in 2:
			points[i] += Vector2(0, -GHOST_LIFT)
	var squeeze := pimple.current_motion() == Balancing.Motion.SQUEEZE
	var travel := _ghost_travel(t)
	for i in 2:
		var inward := 1.0 if i == 0 else -1.0
		var way := inward if squeeze else -inward
		var at := points[i]
		if _ghost == Ghost.GRIP:
			var come := 1.0 - smoothstep(0.05, 0.5, t)
			at += Vector2(-inward * 50.0, 170.0) * come
		else:
			at.x += way * GHOST_TRAVEL * travel[i]
		_ghost_thumb(at, "L" if i == 0 else "R", fade)


## How far each ghost thumb has moved (0 to 1, left and right) at loop time `t`.
func _ghost_travel(t: float) -> Vector2:
	var back := 1.0 - smoothstep(0.8, 0.95, t)
	match _ghost:
		Ghost.PUSH:
			var slow := smoothstep(0.05, 0.75, t) * back
			return Vector2(slow, slow)
		Ghost.CATCH_UP:
			# The thin side (right: the left one is thick) first, then both.
			var thin := smoothstep(0.05, 0.35, t) * UNEVEN_LEAD
			var both := smoothstep(0.4, 0.75, t) * (1.0 - UNEVEN_LEAD)
			return Vector2(both, thin + both) * back
		Ghost.ONE_SIDE:
			return Vector2(smoothstep(0.05, 0.4, t) * 0.7 * back, 0.0)
		Ghost.HARD:
			var fast := smoothstep(0.05, 0.15, t) * back
			return Vector2(fast, fast)
	return Vector2.ZERO


## A ghost thumb whose tip (the nail) is at `tip`.
func _ghost_thumb(tip: Vector2, letter: String, alpha: float) -> void:
	var center := tip + Vector2(0, GHOST_SIZE * 0.3)
	Style.draw_thumb(_overlay, center, GHOST_SIZE, letter, 0.55 * alpha)
	_overlay.draw_circle(tip, 10.0, Color(1, 1, 1, 0.7 * alpha))
