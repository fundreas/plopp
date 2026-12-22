class_name Pimple
extends Node2D
## One pimple (PLAN.md 3.1 and phase 4): ripens by itself and is worked step by step
## with two thumbs. It has no clock of its own: the game drives it through advance(),
## and input arrives through begin_press(), set_travel(), drag_to() and release().
## That keeps it testable headless and free of input details: the game turns the
## fingers into a travel per thumb (px toward the pimple for a squeeze step, away
## from it for a pull step), the pimple owns its step sequence, progress, mistakes
## and look.
##
## The pimple types are variants of this one class (`kind`): they differ in their
## steps, green zone, whether they ripen, and whether they are swiped instead.

## Popped by its last step; `clean` when no step went wrong on it.
signal popped(clean: bool)
signal failed(reason: FailReason)
signal burst
## The mistake that crushed it (never the boss).
signal crushed
## A step finished that did not pop it yet. `done` counts the steps so far.
signal step_done(done: int)

enum Kind { SQUEEZE, PULL, BLACKHEAD, DEEP, BOSS }
## BURST and CRUSHED leave a sore spot behind.
enum State { UNRIPE, RIPE, OVERRIPE, PRESSING, POPPED, BURST, CRUSHED }
## Which thumb a step wants.
enum Thumb { LEFT, RIGHT, BOTH }
## While pressing: a step is due, or both thumbs have to go back to rest first.
enum Phase { STEP, RETURN }
## NO_SWIPE: a blackhead was released without a swipe or swiped too slowly.
## TOO_HARD: a marker went into the red zone. WRONG_THUMB: the thumb that should
## hold still moved.
enum FailReason { NO_SWIPE, TOO_HARD, WRONG_THUMB }

## Touch radius around the center in pixels (thumb-sized, above 96 px across).
const TOUCH_RADIUS := 64.0
## The boss is bigger, so is its touch area.
const BOSS_TOUCH_RADIUS := 100.0
## Seconds the mark of a clean pop stays before it is gone.
const CLEAN_MARK_TIME := 1.2
const BOSS_RADIUS := 50.0
const DEEP_SCALE := 1.3
## The pull pimple is a wide, flat oval: width and height factors of its body.
const PULL_WIDE := 1.65
const PULL_FLAT := 0.6
## Growth at full progress, extra head size, and wobble (px) per step done.
const SWELL := 0.5
const HEAD_BULGE := 0.7
const WOBBLE := 3.0
## Shiver (px) while the last step is due.
const TREMBLE := 2.6
## Deformation per thumb at full travel (green_max): along and across the thumb
## axis, and the shift away from (squeeze) or toward (pull) a working thumb.
const DEFORM_ALONG := 0.2
const DEFORM_ACROSS := 0.22
const DEFORM_SHIFT := 0.3
## Seconds of the swell punch after a step and of the red flash after a mistake.
const KNACK_TIME := 0.25
const FLASH_TIME := 0.45
## Seconds of the splash ring of a clean pop.
const SPLASH_TIME := 0.4
## Seconds of the short pop-up when it turns ripe.
const RIPE_POP_TIME := 0.35
## Gap between the body and the ring around a gripped pimple (px).
const GRIP_RING_GAP := 14.0
## Target circles for the thumbs: radius, and the extra room beyond the squeeze
## distance (px, split on both sides).
const TARGET_RADIUS := 40.0
const TARGET_EXTRA := 40.0
## Seconds a sore spot needs to fade out at the end of its time.
const SORE_FADE := 3.0
## Gesture arrows: gap to the pimple, length, head size and line width (px).
const ARROW_GAP := 12.0
const ARROW_LENGTH := 36.0
const ARROW_HEAD := 18.0
const ARROW_WIDTH := 9.0

const OUTLINE := Style.OUTLINE
const UNRIPE_COLOR := Color("e8a493")
const RIPE_COLOR := Color("e2535c")
const RIPE_HEAD := Color("fffbe6")
const OVERRIPE_COLOR := Color("d9b43a")
const OVERRIPE_HEAD := Color("e8d16a")
const PULL_UNRIPE_COLOR := Color("d7a6c4")
const PULL_COLOR := Color("a65ccb")
const PULL_CORE := Color("4e1f60")
const PULL_OVERRIPE_COLOR := Color("b9a24a")
const DEEP_UNRIPE_COLOR := Color("c98a8a")
const DEEP_COLOR := Color("a8445c")
const DEEP_LOOSE_COLOR := Color("d77a8c")
const DEEP_OVERRIPE_COLOR := Color("9c7a17")
const BLACKHEAD_SKIN := Color("e3a985")
const BLACKHEAD_DOT := Color("2b211c")
const BOSS_COLOR := Color("c2414f")
const INFLAMED := Color("d0101e")
const HALO := Color(0.95, 0.15, 0.15)
const PIP_DONE := Color("3fbf5a")
const SPOT_COLOR := Color(0.85, 0.2, 0.2, 0.75)
const SORE_COLOR := Color("e3303c")
const SORE_CORE := Color("8f1420")
const ARROW_SQUEEZE := Style.SQUEEZE
const ARROW_PULL := Style.PULL
const COUNTDOWN := Color("e0861b")
const SHADOW := Color(0.2, 0.08, 0.02, 0.18)

static var _particle_texture: Texture2D

var balancing: Balancing
var kind: Kind = Kind.SQUEEZE
var state: State = State.UNRIPE
## Ripeness stage underneath while the state is PRESSING.
var stage: State = State.UNRIPE
## True if the pop came without mistakes (only meaningful in state POPPED).
var pop_clean: bool = true
## The step sequence: which thumb and which motion, one entry per step.
var step_thumbs: Array[Thumb] = []
var step_motions: Array[Balancing.Motion] = []
## Steps finished so far; kept when the thumbs lift.
var steps_done: int = 0
## Mistakes made on this pimple so far.
var mistakes: int = 0
var phase: Phase = Phase.STEP
## Travel of each thumb in the direction of the current step (px), set by the game.
var travel_left: float = 0.0
var travel_right: float = 0.0
## Angle of the line from the left to the right thumb, for the deformation.
var thumb_angle: float = 0.0
## Stops its clock (ripening, and the time a mark or sore spot stays); the
## tutorial uses it so nothing bursts or heals while it explains.
var frozen: bool = false
## Seconds the two target circles for the thumbs still show (thumbs too close for
## a squeeze, or only one thumb on it).
var targets_left: float = 0.0
## True from ripe on (also while held): only then can thumbs grip it.
var ripe: bool:
	get:
		var shown := stage if state == State.PRESSING else state
		return shown == State.RIPE or shown == State.OVERRIPE
## Distance (px) from the pimple to each target circle: half the squeeze distance
## and a little more.
var target_offset: float:
	get:
		return (balancing.squeeze_min_finger_distance + TARGET_EXTRA) / 2.0
## True while thumbs hold it: it shows the bright ring that ties it to the bar.
var shows_grip_ring: bool:
	get:
		return state == State.PRESSING and kind != Kind.BLACKHEAD
## How far the dwell in green is, 0 to 1 (the bar fills its green zone with it).
var dwell_fraction: float:
	get:
		return clampf(_dwell / maxf(balancing.step_dwell_time, 0.001), 0.0, 1.0)
## The green zone of this pimple (px of travel): from green_min (inclusive) to
## green_max (exclusive, red from there). The boss has its own.
var green_min: float:
	get:
		return balancing.boss_green_min if kind == Kind.BOSS else balancing.green_min
var green_max: float:
	get:
		return balancing.boss_green_max if kind == Kind.BOSS else balancing.green_max

var _ripen_factor: float = 1.0
var _stage_time_left: float = 0.0
var _unripe_time: float = 0.0
var _ripe_time: float = 0.0
var _anim_time: float = 0.0
var _mark_time: float = 0.0
## Seconds the active marker(s) have been in green.
var _dwell: float = 0.0
var _knack_time: float = INF
var _flash_time: float = INF
var _ripe_pop_time: float = INF
## Blackhead swipe: where the finger went down, how far it moved since, and the
## clock that starts once it moves.
var _touch_start: Vector2 = Vector2.ZERO
var _drag: Vector2 = Vector2.ZERO
var _swipe_started: bool = false
var _hold_time: float = 0.0


## `ripen_factor` scales all stage times (a level where pimples ripen faster);
## `step_count` is the length of a squeeze or pull pimple's sequence.
func setup(
	p_balancing: Balancing,
	rng: RandomNumberGenerator,
	p_kind: Kind = Kind.SQUEEZE,
	ripen_factor: float = 1.0,
	step_count: int = 2
) -> void:
	balancing = p_balancing
	kind = p_kind
	_ripen_factor = ripen_factor
	_unripe_time = (
		rng.randf_range(balancing.unripe_time_min, balancing.unripe_time_max) * ripen_factor
	)
	_stage_time_left = _unripe_time
	_ripe_time = rng.randf_range(balancing.ripe_time_min, balancing.ripe_time_max) * ripen_factor
	_anim_time = rng.randf() * 10.0
	_roll_steps(rng, step_count)
	if not _ripens():
		state = State.RIPE
		stage = State.RIPE


## Rolls the sequence: the motions come from the type, every step but the last is
## the left or the right thumb at random, the last one is always both.
func _roll_steps(rng: RandomNumberGenerator, step_count: int) -> void:
	step_motions = []
	match kind:
		Kind.BLACKHEAD:
			pass
		Kind.DEEP:
			step_motions.assign(balancing.deep_motions)
		Kind.BOSS:
			step_motions.assign(balancing.boss_motions)
		_:
			var motion := Balancing.Motion.PULL if kind == Kind.PULL else Balancing.Motion.SQUEEZE
			for i in maxi(step_count, 1):
				step_motions.append(motion)
	var thumbs: Array[Thumb] = []
	for i in step_motions.size() - 1:
		thumbs.append(Thumb.LEFT if rng.randf() < 0.5 else Thumb.RIGHT)
	if not step_motions.is_empty():
		thumbs.append(Thumb.BOTH)
	step_thumbs = thumbs


## Replaces the rolled sides (tests and screenshots). The last one stays both.
func set_thumbs(thumbs: Array) -> void:
	for i in mini(thumbs.size(), step_thumbs.size() - 1):
		step_thumbs[i] = thumbs[i]
	queue_redraw()


## Squeeze, pull and deep ones ripen and burst; blackheads and the boss stay until removed.
func _ripens() -> bool:
	return kind != Kind.BLACKHEAD and kind != Kind.BOSS


func steps_total() -> int:
	return step_thumbs.size()


## Thumb the current step wants.
func current_thumb() -> Thumb:
	return step_thumbs[mini(steps_done, steps_total() - 1)]


## Motion of the current step.
func current_motion() -> Balancing.Motion:
	return step_motions[mini(steps_done, steps_total() - 1)]


func _is_last_step() -> bool:
	return steps_done == steps_total() - 1


## True if `thumb` (LEFT or RIGHT) has to move in the current step.
func is_active(thumb: Thumb) -> bool:
	var due := current_thumb()
	return due == Thumb.BOTH or due == thumb


func _in_green(travel: float) -> bool:
	return travel >= green_min and travel < green_max


func touch_radius() -> float:
	return BOSS_TOUCH_RADIUS if kind == Kind.BOSS else TOUCH_RADIUS


func is_pressable() -> bool:
	return state == State.UNRIPE or state == State.RIPE or state == State.OVERRIPE


func is_resolved() -> bool:
	return state == State.POPPED or state == State.BURST or state == State.CRUSHED


## True while it is a sore spot (burst or crushed, not healed yet).
func is_sore() -> bool:
	return (
		(state == State.BURST or state == State.CRUSHED) and _mark_time < balancing.sore_spot_time
	)


## Jumps to a ripeness stage with its full duration (used by tests and screenshots).
func set_stage(new_stage: State) -> void:
	state = new_stage
	stage = new_stage
	match new_stage:
		State.UNRIPE:
			_stage_time_left = _unripe_time
		State.RIPE:
			_stage_time_left = _ripe_time
		State.OVERRIPE:
			_stage_time_left = balancing.overripe_time * _ripen_factor
	queue_redraw()


func advance(delta: float) -> void:
	_anim_time += delta
	_knack_time += delta
	_flash_time += delta
	_ripe_pop_time += delta
	targets_left = maxf(targets_left - delta, 0.0)
	queue_redraw()
	if frozen and state != State.PRESSING:
		return
	match state:
		State.PRESSING:
			if kind == Kind.BLACKHEAD:
				if _swipe_started:
					_hold_time += delta
					if _hold_time > balancing.blackhead_swipe_time:
						_fail_swipe()
			elif phase == Phase.STEP and _active_in_green():
				_dwell += delta
				if _dwell >= balancing.step_dwell_time:
					_complete_step()
		State.UNRIPE, State.RIPE, State.OVERRIPE:
			if _ripens():
				_stage_time_left -= delta
				if _stage_time_left <= 0.0:
					_next_stage()
		State.POPPED, State.BURST, State.CRUSHED:
			_mark_time += delta
			if _mark_time >= _mark_lifetime():
				queue_free()


## Seconds the mark of a popped, burst or crushed pimple stays, fading included.
func _mark_lifetime() -> float:
	if state == State.POPPED:
		return CLEAN_MARK_TIME if pop_clean else balancing.spot_time + balancing.spot_fade_time
	return balancing.sore_spot_time


## Starts pressing (thumbs gripped it, or a finger is on a blackhead at `touch_pos`,
## canvas coordinates). Both thumbs start at rest; steps done stay. Ripening
## pauses until release. Returns false if not pressable or not ripe yet.
func begin_press(touch_pos: Vector2 = Vector2.ZERO) -> bool:
	if not is_pressable() or not ripe:
		return false
	stage = state
	state = State.PRESSING
	_reset_press()
	_touch_start = touch_pos
	z_index = 10
	queue_redraw()
	return true


## Sets how far each thumb has moved in the direction of the current step (px,
## negative: the other way) and the angle of the thumb axis. Judges mistakes and
## the return to rest at once; the dwell time in green runs in advance().
func set_travel(left: float, right: float, angle: float = 0.0) -> void:
	if state != State.PRESSING or kind == Kind.BLACKHEAD:
		return
	travel_left = left
	travel_right = right
	thumb_angle = angle
	queue_redraw()
	if phase == Phase.RETURN:
		if absf(left) < balancing.rest_travel and absf(right) < balancing.rest_travel:
			phase = Phase.STEP
			_dwell = 0.0
		return
	var left_active := is_active(Thumb.LEFT)
	var right_active := is_active(Thumb.RIGHT)
	if (left_active and left >= green_max) or (right_active and right >= green_max):
		_mistake(FailReason.TOO_HARD)
	elif (
		(not left_active and absf(left) >= balancing.still_travel)
		or (not right_active and absf(right) >= balancing.still_travel)
	):
		_mistake(FailReason.WRONG_THUMB)
	elif not _active_in_green():
		_dwell = 0.0


## True if every thumb the current step wants has its marker in green.
func _active_in_green() -> bool:
	if is_active(Thumb.LEFT) and not _in_green(travel_left):
		return false
	return not is_active(Thumb.RIGHT) or _in_green(travel_right)


func _complete_step() -> void:
	_dwell = 0.0
	phase = Phase.RETURN
	steps_done += 1
	_knack_time = 0.0
	if steps_done >= steps_total():
		_end_press()
		_pop(mistakes == 0)
	else:
		step_done.emit(steps_done)


func _mistake(reason: FailReason) -> void:
	mistakes += 1
	_dwell = 0.0
	phase = Phase.RETURN
	_flash_time = 0.0
	if kind != Kind.BOSS and mistakes >= balancing.mistakes_to_crush:
		_end_press()
		state = State.CRUSHED
		_mark_time = 0.0
		_spawn_particles(INFLAMED, 16, 0.7)
		crushed.emit()
		return
	failed.emit(reason)


## The finger moved to `touch_pos` while pressing. Swipes a blackhead out once it
## is far enough from where the touch started. Other types ignore it.
func drag_to(touch_pos: Vector2) -> void:
	if state != State.PRESSING or kind != Kind.BLACKHEAD:
		return
	_drag = touch_pos - _touch_start
	if _drag.length() >= balancing.blackhead_swipe_start:
		_swipe_started = true
	if _drag.length() >= balancing.blackhead_swipe_distance:
		_end_press()
		# Light particles, not dark ones: dark specks all over the skin look dirty.
		_pop(true, RIPE_HEAD)
	queue_redraw()


## The finger(s) lifted. A blackhead that was not swiped hurts; a thumb pimple just
## lets go and keeps its steps and mistakes.
func release() -> void:
	if state != State.PRESSING:
		return
	if kind == Kind.BLACKHEAD:
		_fail_swipe()
	else:
		cancel_press()


## Lets go without any judging (thumbs lifted, a grip that took over, level end).
func cancel_press() -> void:
	if state == State.PRESSING:
		state = stage
		_end_press()
		queue_redraw()


func _reset_press() -> void:
	phase = Phase.STEP
	travel_left = 0.0
	travel_right = 0.0
	thumb_angle = 0.0
	_dwell = 0.0
	_hold_time = 0.0
	_drag = Vector2.ZERO
	_swipe_started = false


func _end_press() -> void:
	_reset_press()
	z_index = 0


func _fail_swipe() -> void:
	_end_press()
	state = stage
	queue_redraw()
	failed.emit(FailReason.NO_SWIPE)


func _pop(clean: bool, particle_color: Color = RIPE_HEAD) -> void:
	state = State.POPPED
	pop_clean = clean
	_mark_time = 0.0
	if kind == Kind.BLACKHEAD:
		_spawn_particles(particle_color)
	elif clean:
		# The reward: a big, bright splash.
		_spawn_particles(particle_color, 46, 1.5)
		_spawn_particles(Color("ffd84d"), 14, 1.1)
	else:
		_spawn_particles(Color("e8b0a0"), 10, 0.6)
	queue_redraw()
	popped.emit(clean)


func _next_stage() -> void:
	match state:
		State.UNRIPE:
			state = State.RIPE
			_stage_time_left = _ripe_time
			_ripe_pop_time = 0.0
		State.RIPE:
			state = State.OVERRIPE
			_stage_time_left = balancing.overripe_time * _ripen_factor
		State.OVERRIPE:
			state = State.BURST
			_mark_time = 0.0
			_spawn_particles(OVERRIPE_HEAD)
			burst.emit()


func _spawn_particles(color: Color, amount: int = 22, power: float = 1.0) -> void:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.texture = _get_particle_texture()
	particles.lifetime = 0.45 + 0.15 * power
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 180.0 * power
	particles.initial_velocity_max = 360.0 * power
	particles.gravity = Vector2(0, 700)
	particles.scale_amount_min = 0.35 * sqrt(power)
	particles.scale_amount_max = 0.8 * sqrt(power)
	particles.color = color
	particles.z_index = 20
	add_child(particles)
	particles.emitting = true


## A soft round dot, shared by all pimples.
static func _get_particle_texture() -> Texture2D:
	if _particle_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.75, Color.WHITE)
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 32
		texture.height = 32
		_particle_texture = texture
	return _particle_texture


# --- Look ---


func _draw() -> void:
	var shown := stage if state == State.PRESSING else state
	match shown:
		State.POPPED:
			if pop_clean:
				_draw_clean_mark()
			else:
				_draw_spot(_spot_alpha())
		State.BURST, State.CRUSHED:
			_draw_sore()
		_:
			if kind == Kind.BLACKHEAD:
				_draw_blackhead()
			else:
				_draw_thumb_pimple(shown)


## 0 before the first step, 1 when all steps are done.
func progress() -> float:
	return float(steps_done) / maxf(steps_total(), 1)


## 0 without mistakes, 1 at the mistake that would crush it.
func inflammation() -> float:
	return clampf(float(mistakes) / maxf(balancing.mistakes_to_crush, 1), 0.0, 1.0)


## True while the last step is due: the pimple shivers.
func is_trembling() -> bool:
	return steps_done > 0 and _is_last_step()


## Resting radius of the body before progress (by type and stage).
func _base_radius(shown: State) -> float:
	if kind == Kind.BOSS:
		return BOSS_RADIUS
	var radius: float = {State.UNRIPE: 14.0, State.RIPE: 22.0, State.OVERRIPE: 26.0}.get(
		shown, 22.0
	)
	return radius * (DEEP_SCALE if kind == Kind.DEEP else 1.0)


## Body offset from wobble (grows per step) and the shiver before the last step.
func _jiggle() -> Vector2:
	var p := progress()
	var offset := Vector2(sin(_anim_time * 9.0), cos(_anim_time * 7.0) * 0.5) * WOBBLE * p * 1.5
	if is_trembling():
		offset += (
			Vector2(sin(_anim_time * 61.0) + sin(_anim_time * 37.0), cos(_anim_time * 53.0))
			* TREMBLE
		)
	return offset


## Deformation by the thumbs while a step is worked, along the thumb axis.
func _deform(radius: float) -> Transform2D:
	if state != State.PRESSING:
		return Transform2D.IDENTITY
	var full := green_max
	var left := clampf(travel_left / full, -0.3, 1.2)
	var right := clampf(travel_right / full, -0.3, 1.2)
	var along := 1.0
	var across := 1.0
	var shift := 0.0
	if current_motion() == Balancing.Motion.SQUEEZE:
		along = 1.0 - DEFORM_ALONG * (left + right)
		across = 1.0 + DEFORM_ACROSS * (left + right)
		# Pushed away from the thumb that works.
		shift = (left - right) * DEFORM_SHIFT * radius
	else:
		along = 1.0 + DEFORM_ALONG * (left + right)
		across = 1.0 - DEFORM_ACROSS * 0.7 * (left + right)
		# Dragged toward the thumb that pulls.
		shift = (right - left) * DEFORM_SHIFT * radius
	var turn := Transform2D(thumb_angle, Vector2.ZERO)
	var local := Transform2D.IDENTITY.scaled(Vector2(along, across)).translated(Vector2(shift, 0))
	return turn * local * turn.affine_inverse()


## Squeeze, pull and deep ones and the boss: stage look plus progress and mistakes.
func _draw_thumb_pimple(shown: State) -> void:
	var rest := _base_radius(shown)
	var punch := 0.0
	if _knack_time < KNACK_TIME:
		punch = 0.18 * (1.0 - _knack_time / KNACK_TIME)
	if _ripe_pop_time < RIPE_POP_TIME:
		# The short pop-up when it turns ripe.
		punch += 0.45 * sin(PI * _ripe_pop_time / RIPE_POP_TIME)
	var pulse := 1.0
	if shown == State.RIPE or kind == Kind.BOSS:
		pulse = 1.0 + 0.06 * sin(_anim_time * 6.0)
	var radius := rest * (1.0 + SWELL * progress()) * (pulse + punch)
	var body := _deform(radius).translated(_jiggle())
	if shown == State.OVERRIPE:
		body = body.translated(Vector2(sin(_anim_time * 28.0) * 3.0, cos(_anim_time * 23.0)))
	elif shown == State.UNRIPE:
		# Flat: barely raised from the skin.
		body = body * Transform2D.IDENTITY.scaled(Vector2(1.25, 0.7))
	_draw_targets()
	if shows_grip_ring:
		_draw_grip_ring(radius)
	draw_set_transform_matrix(_shape(body.translated(Vector2(0, radius * 0.3))))
	draw_circle(Vector2.ZERO, radius + 4.0, SHADOW)
	draw_set_transform_matrix(body)
	_draw_halo(radius, body)
	match kind:
		Kind.PULL:
			_draw_pull_body(shown, radius, body)
		Kind.BOSS:
			_draw_boss_body(radius)
		_:
			_draw_round_body(shown, radius)
	_draw_flash(radius, body)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if shown == State.OVERRIPE and _ripens():
		_draw_countdown(radius)
	if state != State.PRESSING and shown != State.UNRIPE:
		var reach := radius * (PULL_FLAT if kind == Kind.PULL else 1.0)
		_draw_pips(reach + 6.0)
		# Arrows next to the swollen size, without the pulse.
		var swollen := rest * (1.0 + SWELL * progress())
		_draw_arrows(swollen * (PULL_WIDE if kind == Kind.PULL else 1.0))


## A bright ring around the gripped pimple, so it is clear which one the bar shows.
func _draw_grip_ring(radius: float) -> void:
	var reach := radius * (PULL_WIDE if kind == Kind.PULL else 1.0) + GRIP_RING_GAP
	var pulse := 0.5 + 0.5 * sin(_anim_time * 8.0)
	draw_circle(
		Vector2.ZERO, reach + 6.0, Color(Style.GLOW, 0.25 + 0.15 * pulse), false, 14.0, true
	)
	draw_circle(Vector2.ZERO, reach, Color.WHITE, false, 6.0, true)


## The ring around an overripe pimple runs out as it is about to burst.
func _draw_countdown(radius: float) -> void:
	var total := maxf(balancing.overripe_time * _ripen_factor, 0.001)
	var left := clampf(_stage_time_left / total, 0.0, 1.0)
	var reach := radius * (PULL_WIDE if kind == Kind.PULL else 1.0) + 12.0
	draw_circle(Vector2.ZERO, reach, Color(OUTLINE, 0.25), false, 7.0, true)
	if left > 0.0:
		draw_arc(Vector2.ZERO, reach, -PI / 2.0, -PI / 2.0 + TAU * left, 48, COUNTDOWN, 7.0, true)


## Two pale circles left and right of it: where the thumbs belong for a squeeze.
func _draw_targets() -> void:
	if targets_left <= 0.0:
		return
	var alpha := clampf(targets_left / 0.3, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_anim_time * 6.0)
	var x := target_offset
	for side: float in [-1.0, 1.0]:
		var center := Vector2(side * x, 0)
		draw_circle(center, TARGET_RADIUS, Color(1, 1, 1, (0.3 + 0.15 * pulse) * alpha))
		draw_circle(center, TARGET_RADIUS, Color(1, 1, 1, 0.9 * alpha), false, 5.0, true)


## The body's own shape on top of `body`: a wide flat oval for the pull pimple.
func _shape(body: Transform2D) -> Transform2D:
	if kind == Kind.PULL:
		return body * Transform2D.IDENTITY.scaled(Vector2(PULL_WIDE, PULL_FLAT))
	return body


## Inflamed halo, bigger and redder with every mistake.
func _draw_halo(radius: float, body: Transform2D) -> void:
	if mistakes == 0:
		return
	var level := inflammation()
	var halo := radius * (1.45 + 0.35 * level)
	draw_set_transform_matrix(_shape(body))
	draw_circle(Vector2.ZERO, halo, Color(HALO, 0.16 + 0.14 * level))
	draw_circle(Vector2.ZERO, halo * 0.8, Color(HALO, 0.12 + 0.12 * level))
	draw_set_transform_matrix(body)


## Body colour turned toward an angry red by the mistakes.
func _inflamed(color: Color) -> Color:
	return color.lerp(INFLAMED, 0.65 * inflammation())


func _draw_round_body(shown: State, radius: float) -> void:
	var deep := kind == Kind.DEEP
	var bulge := 1.0 + HEAD_BULGE * progress()
	match shown:
		State.UNRIPE:
			var pale := _inflamed(DEEP_UNRIPE_COLOR if deep else UNRIPE_COLOR)
			_draw_bump(radius, pale, 0.0, RIPE_HEAD, Color(OUTLINE, 0.55))
		State.RIPE:
			var color := RIPE_COLOR
			var head := 0.5
			if deep:
				var loose := current_motion() == Balancing.Motion.PULL
				color = DEEP_LOOSE_COLOR if loose else DEEP_COLOR
				head = 0.6 if loose else 0.38
			_draw_bump(radius, _inflamed(color), radius * head * bulge, RIPE_HEAD)
		State.OVERRIPE:
			var color := DEEP_OVERRIPE_COLOR if deep else OVERRIPE_COLOR
			_draw_bump(radius, _inflamed(color), radius * 0.55 * bulge, OVERRIPE_HEAD)


## The pull pimple sits flat under the skin: a wide oval with a dark core line
## instead of a white head.
func _draw_pull_body(shown: State, radius: float, body: Transform2D) -> void:
	draw_set_transform_matrix(_shape(body))
	var color := PULL_COLOR
	match shown:
		State.UNRIPE:
			color = PULL_UNRIPE_COLOR
		State.OVERRIPE:
			color = PULL_OVERRIPE_COLOR
	var outline := Color(OUTLINE, 0.45) if shown == State.UNRIPE else OUTLINE
	draw_circle(Vector2.ZERO, radius + 3.0 / PULL_FLAT, outline)
	draw_circle(Vector2.ZERO, radius, _inflamed(color))
	draw_set_transform_matrix(body)
	if shown != State.UNRIPE:
		var core := radius * PULL_WIDE * (0.45 + 0.25 * progress())
		var thick := radius * PULL_FLAT * (0.28 + 0.3 * progress())
		draw_line(Vector2(-core, 0), Vector2(core, 0), PULL_CORE, thick, true)
		draw_circle(Vector2(-core, 0), thick / 2.0, PULL_CORE)
		draw_circle(Vector2(core, 0), thick / 2.0, PULL_CORE)
	draw_circle(
		Vector2(-radius * 0.7, -radius * PULL_FLAT * 0.45), radius * 0.16, Color(1, 1, 1, 0.45)
	)


func _draw_boss_body(radius: float) -> void:
	var bulge := 1.0 + HEAD_BULGE * 0.6 * progress()
	_draw_bump(radius, _inflamed(BOSS_COLOR), radius * 0.45 * bulge, RIPE_HEAD)
	# Angry brows make it the boss.
	var brow_y := -radius * 0.62
	var brow_width := maxf(radius * 0.12, 4.0)
	draw_line(
		Vector2(-radius * 0.62, brow_y - 10), Vector2(-radius * 0.12, brow_y), OUTLINE, brow_width
	)
	draw_line(
		Vector2(radius * 0.62, brow_y - 10), Vector2(radius * 0.12, brow_y), OUTLINE, brow_width
	)


## Red outline flash right after a mistake (or a step on an unripe pimple).
func _draw_flash(radius: float, body: Transform2D) -> void:
	if _flash_time >= FLASH_TIME:
		return
	var alpha := 1.0 - _flash_time / FLASH_TIME
	draw_set_transform_matrix(_shape(body))
	draw_circle(Vector2.ZERO, radius + 9.0, Color(INFLAMED, alpha), false, 6.0, true)
	draw_set_transform_matrix(body)


## Small dots under the pimple: one per step, green when done.
## `below` is how far the body reaches down.
func _draw_pips(below: float) -> void:
	var count := steps_total()
	var gap := 18.0
	var y := below + 14.0
	for i in count:
		var center := Vector2((i - (count - 1) / 2.0) * gap, y)
		draw_circle(center, 7.0, OUTLINE)
		draw_circle(center, 4.5, PIP_DONE if i < steps_done else Color.WHITE)


## Arrows left and right of a pimple of half width `reach`: pointing at it for a
## squeeze, away from it for a pull (the current step's motion).
func _draw_arrows(reach: float) -> void:
	var squeeze := current_motion() == Balancing.Motion.SQUEEZE
	var color := ARROW_SQUEEZE if squeeze else ARROW_PULL
	for side: float in [-1.0, 1.0]:
		var near := Vector2(side * (reach + ARROW_GAP), 0)
		var far := near + Vector2(side * ARROW_LENGTH, 0)
		if squeeze:
			_draw_arrow(far, near, color)
		else:
			_draw_arrow(near, far, color)


## One arrow from `from` to its tip at `to`, with a dark outline.
func _draw_arrow(from: Vector2, to: Vector2, color: Color) -> void:
	var direction := (to - from).normalized()
	var side := direction.orthogonal() * ARROW_HEAD * 0.7
	var head_base := to - direction * ARROW_HEAD
	var head := PackedVector2Array([to, head_base + side, head_base - side, to])
	draw_line(from, head_base, OUTLINE, ARROW_WIDTH + 6.0)
	draw_polyline(head, OUTLINE, 6.0, true)
	draw_line(from, head_base + direction, color, ARROW_WIDTH)
	draw_colored_polygon(head.slice(0, 3), color)


func _draw_bump(
	radius: float,
	color: Color,
	head_radius: float,
	head: Color = RIPE_HEAD,
	outline: Color = OUTLINE
) -> void:
	draw_circle(Vector2.ZERO, radius + 3.0, outline)
	draw_circle(Vector2.ZERO, radius, color)
	if head_radius > 0.0:
		var lift := radius * (0.15 + 0.15 * progress())
		draw_circle(Vector2(0, -lift), head_radius, head)
	draw_circle(Vector2(-radius * 0.35, -radius * 0.4), radius * 0.2, Color(1, 1, 1, 0.5))


func _draw_blackhead() -> void:
	draw_circle(Vector2.ZERO, 17.0, BLACKHEAD_SKIN)
	draw_circle(Vector2.ZERO, 17.0, Color(OUTLINE, 0.35), false, 2.0, true)
	if state == State.PRESSING:
		# Target distance for the swipe, and the plug following the finger.
		var reach := balancing.blackhead_swipe_distance
		draw_circle(Vector2.ZERO, reach, Color(1, 1, 1, 0.7), false, 4.0, true)
		var plug := _drag.limit_length(reach)
		draw_line(Vector2.ZERO, plug, Color(BLACKHEAD_DOT, 0.5), 8.0, true)
		draw_circle(plug, 10.0, BLACKHEAD_DOT)
	else:
		draw_circle(Vector2.ZERO, 9.0, BLACKHEAD_DOT)
		draw_circle(Vector2(-3, -3), 2.5, Color(1, 1, 1, 0.45))


## A clean pop leaves a splash ring that widens and a faint mark that fades.
func _draw_clean_mark() -> void:
	var fade := 1.0 - _mark_time / CLEAN_MARK_TIME
	draw_circle(Vector2.ZERO, 9.0, Color(0.93, 0.55, 0.55, 0.6 * fade))
	if _mark_time < SPLASH_TIME and kind != Kind.BLACKHEAD:
		var t := _mark_time / SPLASH_TIME
		var big := 2.0 if kind == Kind.BOSS else 1.0
		var ring := lerpf(20.0, 110.0, t) * big
		draw_circle(Vector2.ZERO, ring, Color(1, 0.95, 0.6, 1.0 - t), false, 10.0 * (1.0 - t) + 2.0)
		for i in 8:
			var dir := Vector2.from_angle(TAU * i / 8.0 + 0.3)
			draw_line(dir * ring * 0.55, dir * ring * 0.85, Color(1, 1, 1, 1.0 - t), 6.0, true)


## 1 while a red spot is fresh, then down to 0 over the fade time.
func _spot_alpha() -> float:
	var fading := _mark_time - balancing.spot_time
	if fading <= 0.0:
		return 1.0
	return clampf(1.0 - fading / maxf(balancing.spot_fade_time, 0.001), 0.0, 1.0)


func _draw_spot(alpha: float = 1.0) -> void:
	var color := Color(SPOT_COLOR, SPOT_COLOR.a * alpha)
	draw_circle(Vector2.ZERO, 18.0, color)
	draw_circle(Vector2(12, 8), 11.0, color)
	draw_circle(Vector2(-11, 9), 9.0, color)


## A sore spot: raw, pulsing red, with a warning ring as wide as its touch area.
## It fades during its last seconds as it heals.
func _draw_sore() -> void:
	var left := balancing.sore_spot_time - _mark_time
	var alpha := clampf(left / SORE_FADE, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_anim_time * 7.0)
	var radius := balancing.sore_spot_radius
	draw_circle(Vector2.ZERO, radius, Color(SORE_COLOR, (0.14 + 0.12 * pulse) * alpha))
	draw_circle(
		Vector2.ZERO, radius, Color(SORE_COLOR, (0.5 + 0.4 * pulse) * alpha), false, 4.0, true
	)
	var raw := Color(SORE_COLOR, 0.95 * alpha)
	draw_circle(Vector2.ZERO, 22.0, raw)
	draw_circle(Vector2(14, 7), 12.0, raw)
	draw_circle(Vector2(-12, 9), 10.0, raw)
	draw_circle(Vector2(2, 2), 11.0, Color(SORE_CORE, 0.9 * alpha))
	if state == State.BURST:
		draw_circle(Vector2(8, -6), 7.0, Color(0.9, 0.75, 0.2, 0.8 * alpha))
	draw_circle(Vector2(-7, -8), 4.0, Color(1, 1, 1, 0.55 * alpha))
