class_name Tutorial
extends Control
## The tutorial (PLAN.md phase 5): runs the real Game in practice mode on the face
## (no clock, no score, no Aua meter, nothing to lose), so it cannot drift from the
## game. Each step shows one or two short sentences in the panel at the top and,
## where there is something to do, two ghost thumbs that show the motion; it goes
## on as soon as the player has done it. Steps without anything to do, and every
## step for a mouse player (who cannot work pimples), show "Weiter". "Überspringen"
## is always there. Finishing or skipping marks it seen in the save file and opens
## the level select.
##
## Like the Game it has no clock of its own: _process() calls advance().

enum Step { RIPENESS, GRIP, SQUEEZE, PULL, MISTAKES, BLACKHEAD, SORE, DONE }
## What the ghost thumbs show.
enum Ghost { NONE, GRIP, STEP, RETURN, SWIPE }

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
## Ghost thumbs: height, loop time, how far they show a step (px), and how far
## above the pimple they demonstrate while the real thumbs hold it.
const GHOST_SIZE := 110.0
const GHOST_LOOP := 1.8
const GHOST_TRAVEL := 60.0
const GHOST_LIFT := 180.0
const CAPTION_SIZE := 30

const TEXTS: Dictionary[Step, String] = {
	Step.RIPENESS: "Pickel werden reif.\nNur reife Pickel gehen auf.",
	Step.GRIP: "Leg beide Daumen links und rechts neben den Pickel.",
	Step.SQUEEZE: "Die Leiste sagt, welcher Daumen dran ist.\nSchieb ihn ins Grün.",
	Step.PULL: "Flache lila Pickel ziehst du auseinander.",
	Step.MISTAKES: "Nicht ins Rote!\nDer andere Daumen hält still.",
	Step.BLACKHEAD: "Mit einem Finger wegwischen.",
	Step.SORE: "Nicht anfassen, das tut weh!",
	Step.DONE: "Später kommen dicke Brocken:\nerst quetschen, dann ziehen. Los geht's!",
}
const RIPENESS_FIRST := "Reif oder nicht?\nSo sehen Pickel aus."
const REGRIP_TEXT := "Leg beide Daumen wieder neben den Pickel."
const RETURN_TEXT := "Zurück!\nLass beide Daumen locker."
const SQUEEZE_BOTH_TEXT := "Beide!\nDrück bis zum Plopp."
const PULL_STEP_TEXT := "Zieh den Daumen nach außen, ins Grün."
const PULL_BOTH_TEXT := "Beide!\nZieh bis zum Plopp."
const MISTAKE_TEXT := "Fehler kosten hier nichts.\nDrei Fehler, und er ist zerquetscht."

var step: Step = Step.RIPENESS
## The real game, in practice mode.
var game: Game
## The pimple the current step is about (null for none).
var pimple: Pimple = null

## Seconds in the current step.
var _step_time: float = 0.0
## Step 1: the three stages and which of them ripens in front of the eyes.
var _row: Array[Pimple] = []
var _ripened: bool = false
var _overripe_clock: float = 0.0
var _ghost: Ghost = Ghost.NONE
var _text: String = ""

@onready var _text_label: Label = %TextLabel
@onready var _overlay: Control = %Overlay
@onready var _skip_button: Button = %SkipButton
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
	_skip_button.pressed.connect(GameState.finish_tutorial)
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
		Step.SQUEEZE, Step.PULL:
			if pimple.state == Pimple.State.POPPED:
				_enter((step + 1) as Step)
			elif pimple.state == Pimple.State.CRUSHED:
				# Three mistakes: a fresh one, the step again.
				pimple.free()
				_enter(step)
		Step.MISTAKES:
			if pimple.is_resolved():
				_enter(Step.BLACKHEAD)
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


## Goes to the next step, or ends after the last ("Weiter", "Los geht's!").
func next() -> void:
	if step == Step.DONE:
		GameState.finish_tutorial()
	else:
		_enter((step + 1) as Step)


func _on_next_pressed() -> void:
	next()


## "Weiter" shows where there is nothing to do, and always for the mouse (it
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
	_next_button.text = "Los geht's!" if step == Step.DONE else "Weiter"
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
			pimple = _place(Pimple.Kind.SQUEEZE, SPOT, [Pimple.Thumb.LEFT], 2)
			pimple.targets_left = 1.0
		Step.SQUEEZE:
			# The grip from the step before goes on; a crushed one is replaced.
			if not is_instance_valid(pimple) or pimple.is_resolved():
				_clear()
				pimple = _place(Pimple.Kind.SQUEEZE, SPOT, [Pimple.Thumb.LEFT], 2)
		Step.PULL:
			_clear()
			pimple = _place(Pimple.Kind.PULL, SPOT, [Pimple.Thumb.RIGHT], 2)
		Step.MISTAKES:
			_clear()
			var thumbs: Array = [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]
			pimple = _place(Pimple.Kind.SQUEEZE, SPOT, thumbs, 3)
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
## heals here), with `thumbs` for its steps.
func _place(kind: Pimple.Kind, spot: Vector2, thumbs: Array = [], steps: int = 2) -> Pimple:
	var level := game.level.duplicate() as LevelData
	level.steps_per_pimple = steps
	var before := game.level
	game.level = level
	var one := game.spawn_pimple(kind)
	game.level = before
	var character: Character = game.get_node("%Character")
	one.position = character.normalized_to_local(spot)
	one.set_stage(Pimple.State.RIPE)
	one.frozen = true
	one.set_thumbs(thumbs)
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


func _update_text() -> void:
	var shown := TEXTS[step]
	match step:
		Step.RIPENESS:
			if not _ripened:
				shown = RIPENESS_FIRST
		Step.SQUEEZE, Step.PULL:
			shown = _work_text()
		Step.MISTAKES:
			if pimple.mistakes > 0:
				shown = MISTAKE_TEXT
	if shown != _text:
		_text = shown
		_text_label.text = shown


## Steps 3 and 4: what to do now with the pimple.
func _work_text() -> String:
	var pull := step == Step.PULL
	if game.gripped() != pimple:
		if pimple.steps_done == 0 and pimple.mistakes == 0:
			return TEXTS[step]
		return REGRIP_TEXT
	if pimple.phase == Pimple.Phase.RETURN:
		return RETURN_TEXT
	if pimple.current_thumb() == Pimple.Thumb.BOTH:
		return PULL_BOTH_TEXT if pull else SQUEEZE_BOTH_TEXT
	return PULL_STEP_TEXT if pull else TEXTS[Step.SQUEEZE]


func _update_ghost() -> void:
	_ghost = Ghost.NONE
	if not is_instance_valid(pimple) or pimple.is_resolved():
		return
	match step:
		Step.GRIP:
			_ghost = Ghost.GRIP
		Step.SQUEEZE, Step.PULL, Step.MISTAKES:
			if game.gripped() != pimple:
				_ghost = Ghost.GRIP
			elif pimple.phase == Pimple.Phase.RETURN:
				_ghost = Ghost.RETURN
			else:
				_ghost = Ghost.STEP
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
		# The real thumbs cover the pimple: show it above, where it can be seen.
		for i in 2:
			points[i] += Vector2(0, -GHOST_LIFT)
	var squeeze := pimple.current_motion() == Balancing.Motion.SQUEEZE
	for i in 2:
		var side := Pimple.Thumb.LEFT if i == 0 else Pimple.Thumb.RIGHT
		var inward := 1.0 if i == 0 else -1.0
		var way := inward if squeeze else -inward
		var at := points[i]
		match _ghost:
			Ghost.GRIP:
				var come := 1.0 - smoothstep(0.05, 0.5, t)
				at += Vector2(-inward * 50.0, 170.0) * come
			Ghost.STEP:
				if pimple.is_active(side):
					var push := smoothstep(0.1, 0.45, t) * (1.0 - smoothstep(0.7, 0.9, t))
					at.x += way * GHOST_TRAVEL * push
			Ghost.RETURN:
				at.x += way * GHOST_TRAVEL * (1.0 - smoothstep(0.15, 0.6, t))
		_ghost_thumb(at, "L" if i == 0 else "R", fade)


## A ghost thumb whose tip (the nail) is at `tip`.
func _ghost_thumb(tip: Vector2, letter: String, alpha: float) -> void:
	var center := tip + Vector2(0, GHOST_SIZE * 0.3)
	Style.draw_thumb(_overlay, center, GHOST_SIZE, letter, 0.55 * alpha)
	_overlay.draw_circle(tip, 10.0, Color(1, 1, 1, 0.7 * alpha))
