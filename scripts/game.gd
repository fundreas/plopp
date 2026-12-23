class_name Game
extends Control
## One round (PLAN.md 3.3 and 3.4): spawns pimples, reacts to their signals and keeps
## score, combo, Aua and time. The whole round runs on advance(), so tests can
## drive it frame by frame without the real clock.
##
## Input (PLAN.md phase 6): on a touchscreen two thumbs grip a ripe pimple and the
## game turns their movement into a travel per thumb that it hands to the pimple
## (handle_touch/handle_drag); the pimple turns it into side pressure, progress and
## irritation and shows it. One finger swipes a blackhead, a finger on a sore spot
## hurts. The mouse only swipes blackheads (handle_mouse_button/handle_mouse_motion).
##
## Pacing (phase 5): a round starts with one pimple; a new one comes only when
## there is room on the screen and no sooner than the level's refill delay after
## the last one appeared or went away.
##
## While two thumbs hold a pimple the grip loop plays (SoundManager.play_grip): its
## pitch rises with the side pressure and the progress, its volume with the pressure.
## It stops whenever the grip ends (release, pop, crush, pause, level end).
##
## With `practice` on (the tutorial) there is no clock, no score, no Aua and no
## end, and nothing spawns by itself.

## Sent for every new pimple, also the ones spawned outside the spawn order.
signal pimple_spawned(pimple: Pimple)

## Why a level ended.
enum EndReason { DONE, TIME_UP, FLED }
## How the pimple in work is held: a mouse or a finger on a blackhead, or two thumbs.
enum Grip { NONE, MOUSE, SWIPE, THUMBS }

const PIMPLE_SCENE := preload("res://scenes/pimple.tscn")
## Seconds the end banner shows before the result screen.
const RESULT_DELAY := 1.4
const SPAWN_TRIES := 30
const TEXT_GOOD := Color("2e9e4a")
const TEXT_BAD := Color("d93636")
const TEXT_HINT := Style.BLUE
## Seconds a floating text rises; hints stay longer.
const TEXT_TIME := 0.9
const HINT_TIME := 1.8
const TEXT_SIZE := 40
const SCREAM_SIZE := 64
const TEXT_OUTLINE := 12
## Space kept between a floating text and the screen edge.
const TEXT_MARGIN := 8.0
## How far a floating text rises (px).
const TEXT_RISE := 110.0
## The shortest rise of a text kept out of the HUD (px).
const TEXT_MIN_RISE := 30.0
## Bottom of the HUD panel (px): floating texts stay below it.
const TOP_AREA := 154.0
## Shake of the figure when a sore spot is touched (the normal one is Character.SHAKE_STRENGTH).
const SCREAM_SHAKE := 34.0
## Seconds the target circles for the thumbs show.
const TARGET_TIME := 2.0
## Shown the first time a type appears in a round (touchscreen; the tutorial
## explains the others). At most one shows at a time.
const HINTS: Dictionary[Pimple.Kind, String] = {
	Pimple.Kind.DEEP: "Erst quetschen,\ndann ziehen!",
	Pimple.Kind.BOSS: "Boss!\nErst quetschen, dann ziehen!",
}
const LONE_FINGER_HINT := "Zwei Daumen!"
const UNRIPE_HINT := "Noch nicht reif!"
const MOUSE_HINT := "Zwei Daumen am Handy!"
const FAR_APART_HINT := "Weiter außen ansetzen!"
const NO_SWIPE_TEXT := "Wischen!"
## Shown at the pimple the first times per round it is worked lopsided or too hard.
const LOPSIDED_HINT := "Schief!"
const TOO_HARD_HINT := "Nicht so fest!"
const RELIEF_TEXT := "Aaah…"
## Seconds after a clean pop until "Aaah…" (and the sound) come, and how far to
## the side of the pop it shows, away from the "Plopp!".
const RELIEF_DELAY := 0.45
const RELIEF_SHIFT := 150.0

## Level and balancing. Taken from GameState unless set before the node enters the tree.
var level: LevelData
var balancing: Balancing
var score: int = 0
## Clean pops in a row.
var streak: int = 0
var aua: float = 0.0
var time_left: float = 0.0
var spawned: int = 0
var ended: bool = false
var end_reason: EndReason = EndReason.DONE
## Switches to the result screen after the level ends. Tests turn this off.
var show_result_on_end: bool = true
## The tutorial: no clock, no score, no Aua, no end, no spawning, no HUD. Set
## before the node enters the tree.
var practice: bool = false

var _started: bool = false
## Seconds since the last pimple appeared or went away (refill).
var _refill_wait: float = 0.0
var _rng := RandomNumberGenerator.new()
## Kinds still to spawn, in order (boss last).
var _queue: Array[Pimple.Kind] = []
## Kinds that already had their hint this round, and the hint showing now.
var _hinted: Array[Pimple.Kind] = []
var _hint_label: Label = null
## The one pimple in work and how it is held.
var _pressed: Pimple = null
var _grip: Grip = Grip.NONE
## Touch fingers that count (at most two), index to canvas position.
var _fingers: Dictionary[int, Vector2] = {}
## Fingers holding the pimple in work: one for a swipe, two for thumbs (left first).
var _grip_fingers: Array[int] = []
## Per gripping thumb: where it was when the grip started, and the unit vector
## from there toward the pimple. Travel is measured along it, in screen space, so
## the figure moving under the thumbs does not count.
var _thumb_start: Dictionary[int, Vector2] = {}
var _thumb_inward: Dictionary[int, Vector2] = {}
## The motion the travel is measured for: when the pimple switches from squeeze to
## pull (deep one, boss), travel starts anew from where the thumbs are.
var _thumb_motion: Balancing.Motion = Balancing.Motion.SQUEEZE
## "Schief!" / "Nicht so fest!": how often each was shown this round, and how long
## the gripped pimple has been lopsided / too hard in a row.
var _lopsided_hints: int = 0
var _too_hard_hints: int = 0
var _lopsided_time: float = 0.0
var _too_hard_time: float = 0.0
var _work_hint: Label = null
## A clean pop's "Aaah…": seconds until it shows (negative: none due), and where.
var _relief_in: float = -1.0
var _relief_at: Vector2 = Vector2.ZERO
## A single finger resting on a pimple, for the hint "Zwei Daumen!".
var _lone_finger: int = -1
var _lone_pimple: Pimple = null
var _lone_time: float = 0.0

@onready var _character: Character = %Character
@onready var _hud: Hud = %Hud
@onready var _effects: Node2D = %Effects
@onready var _pause_button: Button = %PauseButton
@onready var _pause_menu: PauseMenu = %PauseMenu


func _ready() -> void:
	if level == null:
		level = GameState.current_level
	if balancing == null:
		balancing = GameState.balancing
	_rng.randomize()
	time_left = level.time_limit
	if not practice:
		_queue = level.spawn_order(_rng)
	_character.setup(level, balancing, _rng)
	_hud.visible = not practice
	_pause_button.visible = not practice
	_pause_button.pressed.connect(pause)
	_pause_menu.requested.connect(pause)
	SoundManager.left.connect(pause)
	if not practice:
		_pause_menu.watch_back()
	_update_hud()


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_D:
		_character.toggle_debug_overlay()
		get_viewport().set_input_as_handled()
		return
	var touch := event as InputEventScreenTouch
	if touch:
		handle_touch(touch.index, touch.pressed, touch.position)
		get_viewport().set_input_as_handled()
		return
	var drag := event as InputEventScreenDrag
	if drag:
		handle_drag(drag.index, drag.position)
		get_viewport().set_input_as_handled()
		return
	# Mouse events Godot made up from a touch (for the buttons) are not the mouse.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		handle_mouse_button(button.pressed, button.position)
		get_viewport().set_input_as_handled()
		return
	var motion := event as InputEventMouseMotion
	if motion:
		handle_mouse_motion(motion.position)


## Outside a browser a window without focus pauses the round too (on a phone: the
## notification shade, a call); a browser tab pauses when it is hidden (SoundManager).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not OS.has_feature("web") and is_node_ready():
		pause()


func _exit_tree() -> void:
	if gripped() != null:
		SoundManager.stop_grip()


## Opens the pause dialog (the pause button, back navigation, Escape, leaving the
## page or app). Whatever the fingers were doing is over: while paused the game does
## not see them lift.
func pause() -> void:
	if practice or ended or _pause_menu.visible:
		return
	_drop_input()
	_pause_menu.open()


## Makes the round repeatable (spawn order, positions, ripening). Call before the first advance().
func set_seed(new_seed: int) -> void:
	_rng.seed = new_seed
	if not _started and not practice:
		_queue = level.spawn_order(_rng)
		_character.setup(level, balancing, _rng)


## Moves the round forward by `delta` seconds.
func advance(delta: float) -> void:
	if ended:
		return
	if not _started:
		_started = true
		for _i in mini(level.pimples_at_start, _queue.size()):
			_spawn_next()
	if not practice:
		time_left = maxf(time_left - delta, 0.0)
	# Counted before the pimples move on: one that leaves in this frame starts it at 0.
	_refill_wait += delta
	aua = maxf(aua - balancing.aua_decay_per_second * delta, 0.0)
	_character.advance(delta)
	for pimple in pimples():
		pimple.advance(delta)
		if pimple.irritation_rising:
			_character.squint(balancing.squint_hold)
	if ended:
		return
	_follow_thumbs(delta)
	_update_grip_sound()
	_update_relief(delta)
	_update_lone_finger(delta)
	_update_spawning()
	_check_end()
	_character.set_aua(aua)
	_update_hud()


## A touch went down or up at `pos` (canvas coordinates). Only two fingers count;
## two of them around a pimple grip it, one on a blackhead swipes it, and any
## finger landing on a sore spot hurts.
func handle_touch(index: int, pressed: bool, pos: Vector2) -> void:
	if ended:
		return
	if pressed:
		_finger_down(index, pos)
	elif _fingers.has(index):
		_finger_up(index)


## A touch moved to `pos` (canvas coordinates).
func handle_drag(index: int, pos: Vector2) -> void:
	if ended or not _fingers.has(index):
		return
	_fingers[index] = pos
	if not _grip_fingers.has(index):
		return
	match _grip:
		Grip.SWIPE:
			_pressed.drag_to(pos)
		Grip.THUMBS:
			_update_thumbs()


## The left mouse button went down or up at `pos`. The mouse swipes blackheads;
## every other pimple needs two thumbs, a click only says so.
func handle_mouse_button(pressed: bool, pos: Vector2) -> void:
	if ended:
		return
	if pressed:
		if _pressed != null:
			return
		var pimple := pimple_at(pos)
		if pimple == null:
			return
		if pimple.kind != Pimple.Kind.BLACKHEAD:
			_float_text(pimple, MOUSE_HINT, TEXT_HINT)
		elif pimple.begin_press(pos):
			_pressed = pimple
			_grip = Grip.MOUSE
	elif _grip == Grip.MOUSE:
		var pimple := _pressed
		_clear_press()
		pimple.release()


## The mouse moved to `pos` (swipes a held blackhead).
func handle_mouse_motion(pos: Vector2) -> void:
	if not ended and _grip == Grip.MOUSE:
		_pressed.drag_to(pos)


## The pimple on the skin (no blackhead, ripe or not) nearest to `center` within
## the grip distance (bigger for the boss), or null.
func _grip_target(center: Vector2) -> Pimple:
	var best: Pimple = null
	var best_distance := INF
	for pimple in pimples():
		if not pimple.is_pressable() or pimple.kind == Pimple.Kind.BLACKHEAD:
			continue
		var limit := balancing.grip_max_center_distance
		if pimple.kind == Pimple.Kind.BOSS:
			limit = balancing.grip_max_center_distance_boss
		var distance := pimple.global_position.distance_to(center)
		if distance <= limit and distance < best_distance:
			best = pimple
			best_distance = distance
	return best


## True while a pimple is held by thumbs, mouse or a swipe.
func is_holding() -> bool:
	return _pressed != null


## The pimple the thumbs hold, or null.
func gripped() -> Pimple:
	return _pressed if _grip == Grip.THUMBS else null


## Travel of the left and the right thumb (px) in the gripped pimple's direction:
## toward it for a squeeze, away for a pull.
func thumb_travel() -> Vector2:
	if _grip != Grip.THUMBS:
		return Vector2.ZERO
	var way := 1.0 if _thumb_motion == Balancing.Motion.SQUEEZE else -1.0
	var result := Vector2.ZERO
	for i in 2:
		var index := _grip_fingers[i]
		result[i] = way * (_fingers[index] - _thumb_start[index]).dot(_thumb_inward[index])
	return result


func _finger_down(index: int, pos: Vector2) -> void:
	if _fingers.has(index):
		return
	# A sore spot hurts whatever else is going on; that finger counts for nothing.
	var sore := sore_spot_at(pos)
	if sore != null:
		_touch_sore(sore)
		return
	# A pimple in work ignores new fingers (but a thumb that landed on a blackhead
	# may still become part of a grip), and never more than two count.
	if _fingers.size() >= 2 or (_pressed != null and _grip != Grip.SWIPE):
		return
	_fingers[index] = pos
	_lone_finger = -1
	if _grip == Grip.SWIPE:
		if not _try_grip():
			_fingers.erase(index)
		return
	if _fingers.size() == 2 and _try_grip():
		return
	var pimple := pimple_at(pos)
	if pimple == null:
		return
	if pimple.kind == Pimple.Kind.BLACKHEAD:
		if pimple.begin_press(pos):
			_pressed = pimple
			_grip = Grip.SWIPE
			_grip_fingers = [index]
	elif _fingers.size() == 1:
		_lone_finger = index
		_lone_pimple = pimple
		_lone_time = 0.0


func _finger_up(index: int) -> void:
	_fingers.erase(index)
	if index == _lone_finger:
		_lone_finger = -1
	if not _grip_fingers.has(index):
		return
	var pimple := _pressed
	_clear_press()
	# Thumbs just let go and keep progress and irritation; a blackhead not swiped hurts.
	pimple.release()


## Two fingers are down: grips the pimple between them, if there is one. Returns
## true if the fingers were dealt with (a grip, or the hint that a squeeze needs
## the thumbs further apart). A blackhead swipe in progress gives way to a grip.
func _try_grip() -> bool:
	var indices: Array[int] = []
	indices.assign(_fingers.keys())
	if _fingers[indices[1]].x < _fingers[indices[0]].x:
		indices.reverse()
	var left := _fingers[indices[0]]
	var right := _fingers[indices[1]]
	var pimple := _grip_target((left + right) / 2.0)
	if pimple == null:
		return false
	if not pimple.ripe:
		# Not grippable yet: only the hint, nothing else.
		_float_text(pimple, UNRIPE_HINT, TEXT_HINT)
		return true
	var distance := left.distance_to(right)
	var squeeze := pimple.current_motion() == Balancing.Motion.SQUEEZE
	if squeeze and distance < balancing.squeeze_min_finger_distance:
		_float_text(pimple, FAR_APART_HINT, TEXT_HINT)
		pimple.targets_left = TARGET_TIME
		return true
	if distance < balancing.grip_min_finger_distance:
		return false
	if _grip == Grip.SWIPE:
		# The thumb only landed on a blackhead next to the pimple: no swipe, no penalty.
		var blackhead := _pressed
		_clear_press()
		blackhead.cancel_press()
	if not pimple.begin_press():
		return false
	_pressed = pimple
	_grip = Grip.THUMBS
	_grip_fingers = indices
	_anchor_thumbs()
	pimple.targets_left = 0.0
	_lone_finger = -1
	_update_thumbs()
	return true


## Travel is measured from here: for each gripping thumb where it is now and the
## unit vector from there toward the pimple, for the pimple's current motion.
func _anchor_thumbs() -> void:
	_thumb_start = {}
	_thumb_inward = {}
	_thumb_motion = _pressed.current_motion()
	for i in 2:
		var index := _grip_fingers[i]
		var start := _fingers[index]
		var inward := start.direction_to(_pressed.global_position)
		if start.distance_to(_pressed.global_position) < 1.0:
			# A thumb right on the pimple: inward is toward the other thumb.
			inward = start.direction_to(_fingers[_grip_fingers[1 - i]])
		_thumb_start[index] = start
		_thumb_inward[index] = inward


## The thumbs moved: hands the travel to the pimple.
func _update_thumbs() -> void:
	if _pressed.current_motion() != _thumb_motion:
		_anchor_thumbs()
	var travel := thumb_travel()
	var axis := _fingers[_grip_fingers[1]] - _fingers[_grip_fingers[0]]
	_pressed.set_travel(travel.x, travel.y, axis.angle())


## The grip loop follows the thumbs: pitch from the mean side pressure, the motion
## and the progress, volume from the pressure. Stopped by _clear_press().
func _update_grip_sound() -> void:
	var pimple := gripped()
	if pimple == null:
		return
	var pressure := (pimple.pressure_left + pimple.pressure_right) / 2.0
	SoundManager.play_grip(
		balancing.grip_pitch(pimple.current_motion(), pressure, pimple.progress),
		balancing.grip_volume_db(pressure)
	)


## "Aaah…" and the sound `relief` a moment after a clean pop, beside it.
func _update_relief(delta: float) -> void:
	if _relief_in < 0.0:
		return
	_relief_in -= delta
	if _relief_in < 0.0:
		SoundManager.play("relief")
		var side := RELIEF_SHIFT if _relief_at.x < size.x / 2.0 else -RELIEF_SHIFT
		_float_text_at(_relief_at + Vector2(side, 40), RELIEF_TEXT, TEXT_HINT, HINT_TIME * 0.8)


## After the pimples moved on: a section switch re-measures the travel, and the
## first times per round a lopsided or too hard grip gets its hint.
func _follow_thumbs(delta: float) -> void:
	var pimple := gripped()
	if pimple == null:
		_lopsided_time = 0.0
		_too_hard_time = 0.0
		return
	if pimple.current_motion() != _thumb_motion:
		_update_thumbs()
	_lopsided_time = _lopsided_time + delta if pimple.lopsided else 0.0
	# One thumb far ahead is both; it gets the more telling hint, "Schief!".
	var hard := pimple.too_hard and not pimple.lopsided
	_too_hard_time = _too_hard_time + delta if hard else 0.0
	# One hint at a time.
	if is_instance_valid(_work_hint):
		return
	if _lopsided_time >= balancing.hint_delay and _lopsided_hints < balancing.hint_count:
		_lopsided_hints += 1
		_lopsided_time = -INF
		_work_hint = _float_text(pimple, LOPSIDED_HINT, TEXT_BAD, HINT_TIME * 0.7)
	elif _too_hard_time >= balancing.hint_delay and _too_hard_hints < balancing.hint_count:
		_too_hard_hints += 1
		_too_hard_time = -INF
		_work_hint = _float_text(pimple, TOO_HARD_HINT, TEXT_BAD, HINT_TIME * 0.7)


func _update_lone_finger(delta: float) -> void:
	if _lone_finger < 0:
		return
	if _pressed != null or not is_instance_valid(_lone_pimple) or not _lone_pimple.is_pressable():
		_lone_finger = -1
		return
	_lone_time += delta
	if _lone_time >= balancing.lone_finger_hint_time:
		_lone_finger = -1
		if not _lone_pimple.ripe:
			_float_text(_lone_pimple, UNRIPE_HINT, TEXT_HINT)
			return
		_float_text(_lone_pimple, LONE_FINGER_HINT, TEXT_HINT)
		if _lone_pimple.current_motion() == Balancing.Motion.SQUEEZE:
			_lone_pimple.targets_left = TARGET_TIME


## All pimple nodes, including popped and burst ones that still show a mark.
func pimples() -> Array[Pimple]:
	var result: Array[Pimple] = []
	for child in _character.pimple_layer().get_children():
		var pimple := child as Pimple
		if pimple and not pimple.is_queued_for_deletion():
			result.append(pimple)
	return result


## Pimples that are not popped or burst yet.
func active_pimples() -> Array[Pimple]:
	var result: Array[Pimple] = []
	result.assign(pimples().filter(func(p: Pimple) -> bool: return not p.is_resolved()))
	return result


## Closest pressable pimple within touch range of `pos`, or null.
func pimple_at(pos: Vector2) -> Pimple:
	var best: Pimple = null
	var best_distance := INF
	for pimple in pimples():
		var distance := pimple.global_position.distance_to(pos)
		if pimple.is_pressable() and distance <= pimple.touch_radius() and distance < best_distance:
			best = pimple
			best_distance = distance
	return best


## Sore spot within its radius of `pos`, or null.
func sore_spot_at(pos: Vector2) -> Pimple:
	for pimple in pimples():
		if pimple.is_sore():
			if pimple.global_position.distance_to(pos) <= balancing.sore_spot_radius:
				return pimple
	return null


## Spawns a pimple of `kind` outside the spawn order (the order uses _spawn_next()).
func spawn_pimple(kind: Pimple.Kind = Pimple.Kind.SQUEEZE) -> Pimple:
	var pimple: Pimple = PIMPLE_SCENE.instantiate()
	pimple.setup(balancing, _rng, kind, level)
	pimple.position = _pick_spawn_position(pimple.touch_radius())
	_character.pimple_layer().add_child(pimple)
	pimple.popped.connect(_on_pimple_popped.bind(pimple))
	pimple.failed.connect(_on_pimple_failed.bind(pimple))
	pimple.burst.connect(_on_pimple_burst.bind(pimple))
	pimple.crushed.connect(_on_pimple_crushed.bind(pimple))
	pimple.irritated.connect(_on_pimple_irritated)
	pimple.hurt.connect(_on_pimple_hurt)
	spawned += 1
	_refill_wait = 0.0
	pimple_spawned.emit(pimple)
	# A mouse player cannot work these anyway.
	if HINTS.has(kind) and not _hinted.has(kind) and not GameState.uses_mouse:
		_hinted.append(kind)
		if is_instance_valid(_hint_label):
			_hint_label.queue_free()
		_hint_label = _float_text(pimple, HINTS[kind], TEXT_HINT, HINT_TIME)
	return pimple


## Adds Aua (not in practice) and shakes the figure (unless `shake` is off).
func add_aua(amount: float, shake: bool = true) -> void:
	if not practice:
		aua = minf(aua + amount, balancing.aua_max)
		_character.set_aua(aua)
	if shake:
		_character.shake()
	_check_end()


## Adds `points` to the score (never below 0; not in practice).
func _add_points(points: int) -> void:
	if not practice:
		score = maxi(score + points, 0)


## `text` with the points after it ("Plopp! +100"); in practice without them.
func _points_text(text: String, points: int) -> String:
	if practice:
		return text
	return "%s %s%d" % [text, "+" if points > 0 else "", points]


func end_level(reason: EndReason) -> void:
	if ended:
		return
	ended = true
	end_reason = reason
	_drop_input()
	_pause_button.disabled = true
	# A round he fled from earns no stars, whatever the score.
	var stars := 0 if reason == EndReason.FLED else level.stars_for(score)
	GameState.finish_level(level, score, stars, reason)
	_hud.show_banner(end_title(reason, stars))
	SoundManager.play("win" if reason != EndReason.FLED and stars > 0 else "fail")
	_update_hud()
	if show_result_on_end:
		get_tree().create_timer(RESULT_DELAY).timeout.connect(_go_to_result)


## Title for the end banner and the result screen.
static func end_title(reason: EndReason, stars: int) -> String:
	match reason:
		EndReason.TIME_UP:
			return "Zeit um!"
		EndReason.FLED:
			return "Er ist geflüchtet!"
	return "Geschafft!" if stars > 0 else "Das war nix!"


func _go_to_result() -> void:
	GameState.show_result()


func _update_spawning() -> void:
	if _queue.is_empty() or _refill_wait < level.refill_delay:
		return
	if active_pimples().size() < level.max_pimples_on_screen:
		_spawn_next()


func _spawn_next() -> void:
	spawn_pimple(_queue.pop_front())


func _check_end() -> void:
	if ended or practice:
		return
	if aua >= balancing.aua_max:
		end_level(EndReason.FLED)
	elif _started and _queue.is_empty() and active_pimples().is_empty():
		end_level(EndReason.DONE)
	elif time_left <= 0.0:
		end_level(EndReason.TIME_UP)


## Distance two pimples need: the level's minimum, and never less than both touch
## radii together, so their touch areas do not overlap.
func required_distance(radius_a: float, radius_b: float) -> float:
	var min_distance := level.min_pimple_distance * _character.image_rect().size.x
	return maxf(min_distance, radius_a + radius_b)


## Random point in a spawn zone (zones weighted by area) for a pimple with touch
## radius `radius`. First it tries to keep the distance to every pimple, marks of
## popped ones included, then only to the active ones and the sore spots. If
## neither works, the candidate with the most room to those.
func _pick_spawn_position(radius: float) -> Vector2:
	var zones: Array[Rect2] = []
	zones.assign(level.spawn_zones.values())
	if zones.is_empty():
		return _character.normalized_to_local(Vector2(0.5, 0.5))
	var best := Vector2.ZERO
	var best_room := -INF
	var blocking := pimples().filter(
		func(p: Pimple) -> bool: return not p.is_resolved() or p.is_sore()
	)
	for others in [pimples(), blocking]:
		for i in SPAWN_TRIES:
			var zone := _pick_zone(zones)
			var normalized := zone.position + Vector2(_rng.randf(), _rng.randf()) * zone.size
			var candidate := _character.normalized_to_local(normalized)
			var room := INF
			for other: Pimple in others:
				var needed := required_distance(radius, other.touch_radius())
				room = minf(room, candidate.distance_to(other.position) - needed)
			if room >= 0.0:
				return candidate
			if room > best_room:
				best = candidate
				best_room = room
	return best


func _pick_zone(zones: Array[Rect2]) -> Rect2:
	var total := 0.0
	for zone in zones:
		total += zone.get_area()
	var pick := _rng.randf() * total
	for zone in zones:
		pick -= zone.get_area()
		if pick <= 0.0:
			return zone
	return zones.back()


## Lets go of everything and forgets the fingers (the round ended or is paused).
func _drop_input() -> void:
	if _pressed:
		var pimple := _pressed
		_clear_press()
		pimple.cancel_press()
	_fingers.clear()
	_lone_finger = -1
	_lone_pimple = null


## Ends the grip on `pimple` (or on whatever is held). Fingers stay down, but a
## new grip needs a finger to go down again.
func _clear_press(pimple: Pimple = null) -> void:
	if pimple == null or pimple == _pressed:
		if _grip == Grip.THUMBS:
			SoundManager.stop_grip()
		_pressed = null
		_grip = Grip.NONE
		_grip_fingers = []
		_thumb_start = {}
		_thumb_inward = {}


## Base points of a pop of `pimple` (before combo or the cut for irritation).
func _base_points(pimple: Pimple) -> int:
	match pimple.kind:
		Pimple.Kind.BLACKHEAD:
			return balancing.points_blackhead
		Pimple.Kind.DEEP:
			return balancing.points_deep
		Pimple.Kind.BOSS:
			return balancing.points_boss
	return balancing.points_clean


func _on_pimple_popped(clean: bool, pimple: Pimple) -> void:
	var anchor := pimple.global_position
	_clear_press(pimple)
	_refill_wait = 0.0
	SoundManager.play("pop")
	var base := _base_points(pimple)
	if pimple.kind == Pimple.Kind.BLACKHEAD:
		# Flat points; the combo neither grows nor breaks.
		_add_points(base)
		_float_text_at(anchor, _points_text("Raus!", base), TEXT_GOOD)
	elif clean:
		var points := roundi(base * balancing.combo_multiplier(streak))
		_add_points(points)
		streak += 1
		var text := "Boss erledigt!" if pimple.kind == Pimple.Kind.BOSS else "Plopp!"
		_float_text_at(anchor, _points_text(text, points), TEXT_GOOD)
		# He breathes out, once the pop has had its moment.
		_character.relieve(balancing.relief_time)
		_relief_in = RELIEF_DELAY
		_relief_at = anchor
	else:
		# Irritated: a part of the points, no multiplier (the combo broke already).
		var points := roundi(base * balancing.messy_points_factor)
		_add_points(points)
		_float_text_at(anchor, _points_text("Plopp", points), TEXT_BAD)
	_check_end()
	_update_hud()


## A blackhead not swiped.
func _on_pimple_failed(_reason: Pimple.FailReason, pimple: Pimple) -> void:
	_clear_press(pimple)
	streak = 0
	_float_text(pimple, NO_SWIPE_TEXT, TEXT_BAD)
	SoundManager.play("ouch_small")
	add_aua(balancing.aua_no_swipe)
	_update_hud()


## The irritation went over the clean threshold: no clean pop, the combo is gone.
func _on_pimple_irritated() -> void:
	streak = 0
	SoundManager.play("ouch_small")
	_update_hud()


## The irritation rose: the Aua meter rises along with it (a full irritation is
## aua_full_irritation), without the shake of a sudden pain.
func _on_pimple_hurt(amount: float) -> void:
	add_aua(amount * balancing.aua_full_irritation, false)


## Full irritation crushed it: points off, big Aua, a sore spot stays.
func _on_pimple_crushed(pimple: Pimple) -> void:
	_clear_press(pimple)
	_refill_wait = 0.0
	_add_points(balancing.points_crush)
	streak = 0
	_float_text(pimple, _points_text("Zerquetscht!", balancing.points_crush), TEXT_BAD)
	SoundManager.play("ouch_big")
	add_aua(balancing.aua_crush)
	_check_end()
	_update_hud()


func _on_pimple_burst(pimple: Pimple) -> void:
	_clear_press(pimple)
	_refill_wait = 0.0
	_add_points(balancing.points_burst)
	streak = 0
	_float_text(pimple, _points_text("Geplatzt!", balancing.points_burst), TEXT_BAD)
	SoundManager.play("pop")
	SoundManager.play("ouch_small")
	add_aua(balancing.aua_burst)
	_check_end()
	_update_hud()


## A finger went down on a sore spot: he screams and cries.
func _touch_sore(spot: Pimple) -> void:
	_add_points(balancing.points_sore)
	streak = 0
	SoundManager.play("scream")
	_float_text(spot, "AUAAA!", TEXT_BAD, TEXT_TIME * 1.4, SCREAM_SIZE)
	add_aua(balancing.aua_sore)
	_character.scream(balancing.scream_time)
	_character.shake(SCREAM_SHAKE)
	_update_hud()


## A text about `pimple`, rising from it (also while the thumbs hold it: they are
## left and right of it).
func _float_text(
	pimple: Pimple,
	text: String,
	color: Color,
	duration: float = TEXT_TIME,
	font_size: int = TEXT_SIZE
) -> Label:
	return _float_text_at(pimple.global_position, text, color, duration, font_size)


## A text that rises from just above `anchor` and fades, kept on the screen and
## out of the HUD and the bar. Hints (TEXT_HINT) sit on a small panel.
func _float_text_at(
	anchor: Vector2,
	text: String,
	color: Color,
	duration: float = TEXT_TIME,
	font_size: int = TEXT_SIZE
) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", TEXT_OUTLINE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if color == TEXT_HINT:
		var panel := Style.panel(Color(Style.CREAM, 0.92), 24)
		panel.set_content_margin_all(10)
		panel.content_margin_left = 22
		panel.content_margin_right = 22
		label.add_theme_stylebox_override("normal", panel)
	_effects.add_child(label)
	label.text = _wrap(text, label.get_theme_font("font"), text_width() - 44.0)
	label.size = label.get_minimum_size()
	var start := anchor - Vector2(label.size.x / 2.0, label.size.y + 40.0)
	start.x = clampf(start.x, TEXT_MARGIN, size.x - label.size.x - TEXT_MARGIN)
	# The area of the HUD stays free of texts: rise less, or start lower.
	var top := TOP_AREA + TEXT_MARGIN
	start.y = maxf(start.y, top + TEXT_MIN_RISE)
	var rise := minf(TEXT_RISE, start.y - top)
	label.position = start
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", start.y - rise, duration).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_delay(duration * 0.4)
	tween.chain().tween_callback(label.queue_free)
	return label


## Widest a floating text may be: the screen width (at most the base width of
## 720 px, the width a phone in portrait shows) less a margin on both sides.
func text_width() -> float:
	var base: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	return minf(size.x, base) - 2.0 * TEXT_MARGIN


## Breaks `text` between words into lines no wider than `width` with the text font.
## Line breaks already in the text stay.
func _wrap(text: String, font: Font, width: float) -> String:
	var lines: Array[String] = []
	for paragraph in text.split("\n"):
		var first := true
		for word in paragraph.split(" "):
			var line: String = word if first else lines.back() + " " + word
			var line_width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
			if first:
				lines.append(word)
				first = false
			elif line_width + TEXT_OUTLINE <= width:
				lines[-1] = line
			else:
				lines.append(word)
	return "\n".join(lines)


func _update_hud() -> void:
	_hud.set_score(score)
	_hud.set_combo(streak, balancing.combo_multiplier(streak))
	_hud.set_aua(aua, balancing.aua_max)
	_hud.set_time_left(time_left)
