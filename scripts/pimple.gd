class_name Pimple
extends Node2D
## One pimple (PLAN.md 3.1 and 3.2): ripens by itself and is pressed and released.
## It has no clock of its own: the game drives it through advance(), and input
## arrives through begin_press(), drag_to() and release(). That keeps it testable headless.
##
## The pimple types of phase 2 are variants of this one class (`kind`): they differ
## in how many perfect presses they need, which perfect zone applies, whether they
## ripen, and whether they are swiped instead of pressed. The rest is shared.

signal popped(quality: Balancing.Outcome)
signal failed(reason: FailReason)
signal burst
## A perfect press that did not pop it yet (deep one, boss phase). `done` counts
## the perfect presses so far.
signal hit(done: int)

enum Kind { NORMAL, BLACKHEAD, DEEP, BOSS }
enum State { UNRIPE, RIPE, OVERRIPE, PRESSING, POPPED, BURST }
## NO_SWIPE: a blackhead was released or held too long without a swipe.
## TOO_HARD: only for the boss, which does not pop when pressed too hard.
enum FailReason { TOO_WEAK, UNRIPE, NO_SWIPE, TOO_HARD }

## Touch radius around the center in pixels (thumb-sized, above 96 px across).
const TOUCH_RADIUS := 64.0
## The boss is bigger, so is its touch area.
const BOSS_TOUCH_RADIUS := 100.0
const RING_RADIUS := 115.0
const RING_WIDTH := 22.0
## Seconds the mark of a perfect pop stays before it fades out.
const PERFECT_MARK_TIME := 1.2
## Boss radius in the first phase; it shrinks by BOSS_SHRINK per cleared phase.
const BOSS_RADIUS := 54.0
const BOSS_SHRINK := 8.0
const DEEP_SCALE := 1.3

const OUTLINE := Color("4a2c1d")
const UNRIPE_COLOR := Color("d9534f")
const RIPE_COLOR := Color("e47b7b")
const RIPE_HEAD := Color("fffbe6")
const OVERRIPE_COLOR := Color("c9a227")
const OVERRIPE_HEAD := Color("e8d16a")
const DEEP_UNRIPE_COLOR := Color("9e2f3c")
const DEEP_COLOR := Color("a8445c")
const DEEP_LOOSE_COLOR := Color("d77a8c")
const DEEP_OVERRIPE_COLOR := Color("9c7a17")
const BLACKHEAD_SKIN := Color("e3a985")
const BLACKHEAD_DOT := Color("2b211c")
const BOSS_COLOR := Color("c2414f")
const PIP_DONE := Color("3fbf5a")
const SPOT_COLOR := Color(0.85, 0.2, 0.2, 0.75)
const RING_BACK := Color(0, 0, 0, 0.3)
const RING_WEAK := Color("bdbdbd")
const RING_PERFECT := Color("3fbf5a")
const RING_HARD := Color("d93636")
const RING_FILL := Color("4a2c1d")
const RING_TIP := Color("ffffff")

static var _particle_texture: Texture2D

var balancing: Balancing
var kind: Kind = Kind.NORMAL
var state: State = State.UNRIPE
## Current pressure while pressing, 0 to 1.
var pressure: float = 0.0
## Ripeness stage underneath while the state is PRESSING.
var stage: State = State.UNRIPE
## Outcome of the pop (only meaningful in state POPPED).
var pop_quality: Balancing.Outcome = Balancing.Outcome.PERFECT
## Perfect presses so far that did not pop it yet (deep one, boss).
var hits_done: int = 0

var _ripen_factor: float = 1.0
var _stage_time_left: float = 0.0
var _ripe_time: float = 0.0
var _anim_time: float = 0.0
var _mark_time: float = 0.0
## Seconds the current press has lasted (blackhead swipe).
var _hold_time: float = 0.0
## Where the finger went down, and how far it moved since (blackhead swipe).
var _touch_start: Vector2 = Vector2.ZERO
var _drag: Vector2 = Vector2.ZERO


## `ripen_factor` scales all stage times (a level where pimples ripen faster).
func setup(
	p_balancing: Balancing,
	rng: RandomNumberGenerator,
	p_kind: Kind = Kind.NORMAL,
	ripen_factor: float = 1.0
) -> void:
	balancing = p_balancing
	kind = p_kind
	_ripen_factor = ripen_factor
	_stage_time_left = (
		rng.randf_range(balancing.unripe_time_min, balancing.unripe_time_max) * ripen_factor
	)
	_ripe_time = rng.randf_range(balancing.ripe_time_min, balancing.ripe_time_max) * ripen_factor
	_anim_time = rng.randf() * 10.0
	if not ripens():
		state = State.RIPE
		stage = State.RIPE


## Normal and deep ones ripen and burst; blackheads and the boss stay until removed.
func ripens() -> bool:
	return kind == Kind.NORMAL or kind == Kind.DEEP


## Perfect presses needed to pop it.
func hits_needed() -> int:
	match kind:
		Kind.DEEP:
			return balancing.deep_presses
		Kind.BOSS:
			return balancing.boss_phases()
	return 1


## Lowest perfect pressure for the next press (the boss narrows it per phase).
func perfect_min() -> float:
	if kind == Kind.BOSS:
		return balancing.boss_perfect_min[_boss_phase()]
	return balancing.perfect_min


## Highest perfect pressure for the next press.
func perfect_max() -> float:
	if kind == Kind.BOSS:
		return balancing.boss_perfect_max[_boss_phase()]
	return balancing.perfect_max


func _boss_phase() -> int:
	return mini(hits_done, balancing.boss_phases() - 1)


func touch_radius() -> float:
	return BOSS_TOUCH_RADIUS if kind == Kind.BOSS else TOUCH_RADIUS


func is_pressable() -> bool:
	return state == State.UNRIPE or state == State.RIPE or state == State.OVERRIPE


func is_resolved() -> bool:
	return state == State.POPPED or state == State.BURST


## Jumps to a ripeness stage with its full duration (used by tests and screenshots).
func set_stage(new_stage: State) -> void:
	state = new_stage
	stage = new_stage
	match new_stage:
		State.RIPE:
			_stage_time_left = _ripe_time
		State.OVERRIPE:
			_stage_time_left = balancing.overripe_time * _ripen_factor
	queue_redraw()


func advance(delta: float) -> void:
	_anim_time += delta
	match state:
		State.PRESSING:
			if kind == Kind.BLACKHEAD:
				_hold_time += delta
				if _hold_time > balancing.blackhead_swipe_time:
					_fail_swipe()
			else:
				pressure = minf(pressure + delta / balancing.pressure_fill_time, 1.0)
				if pressure >= 1.0:
					release()
		State.UNRIPE, State.RIPE, State.OVERRIPE:
			if ripens():
				_stage_time_left -= delta
				if _stage_time_left <= 0.0:
					_next_stage()
		State.POPPED:
			if pop_quality == Balancing.Outcome.PERFECT:
				_mark_time += delta
				if _mark_time >= PERFECT_MARK_TIME:
					queue_free()
	queue_redraw()


## Starts pressing at `touch_pos` (canvas coordinates, used for the blackhead swipe).
## Ripening pauses until release. Returns false if not pressable.
func begin_press(touch_pos: Vector2 = Vector2.ZERO) -> bool:
	if not is_pressable():
		return false
	stage = state
	state = State.PRESSING
	pressure = 0.0
	_hold_time = 0.0
	_touch_start = touch_pos
	_drag = Vector2.ZERO
	z_index = 10
	queue_redraw()
	return true


## The finger moved to `touch_pos` while pressing. Swipes a blackhead out once it
## is far enough from where the touch started. Other types ignore it.
func drag_to(touch_pos: Vector2) -> void:
	if state != State.PRESSING or kind != Kind.BLACKHEAD:
		return
	_drag = touch_pos - _touch_start
	if _drag.length() >= balancing.blackhead_swipe_distance:
		_end_press()
		# Light particles, not dark ones: dark specks all over the skin look dirty.
		_pop(Balancing.Outcome.PERFECT, RIPE_HEAD)
	queue_redraw()


## Judges the current pressure. Emits popped, hit or failed.
func release() -> void:
	if state != State.PRESSING:
		return
	var released_at := pressure
	_end_press()
	if kind == Kind.BLACKHEAD:
		state = stage
		failed.emit(FailReason.NO_SWIPE)
		return
	if stage == State.UNRIPE:
		state = stage
		failed.emit(FailReason.UNRIPE)
		return
	match balancing.judge_in(released_at, perfect_min(), perfect_max()):
		Balancing.Outcome.TOO_WEAK:
			state = stage
			if kind == Kind.DEEP:
				hits_done = 0
			failed.emit(FailReason.TOO_WEAK)
		Balancing.Outcome.TOO_HARD:
			if kind == Kind.BOSS:
				state = stage
				failed.emit(FailReason.TOO_HARD)
			else:
				_pop(Balancing.Outcome.TOO_HARD, RING_HARD)
		Balancing.Outcome.PERFECT:
			hits_done += 1
			if hits_done < hits_needed():
				set_stage(State.RIPE)
				_spawn_particles(RIPE_HEAD, 10)
				hit.emit(hits_done)
			else:
				_pop(Balancing.Outcome.PERFECT, RIPE_HEAD)


## Lets go without judging (level ended while pressing).
func cancel_press() -> void:
	if state == State.PRESSING:
		state = stage
		_end_press()
		queue_redraw()


func _end_press() -> void:
	pressure = 0.0
	_hold_time = 0.0
	_drag = Vector2.ZERO
	z_index = 0


func _fail_swipe() -> void:
	_end_press()
	state = stage
	queue_redraw()
	failed.emit(FailReason.NO_SWIPE)


func _pop(outcome: Balancing.Outcome, particle_color: Color) -> void:
	state = State.POPPED
	pop_quality = outcome
	_spawn_particles(particle_color)
	queue_redraw()
	popped.emit(outcome)


func _next_stage() -> void:
	match state:
		State.UNRIPE:
			state = State.RIPE
			_stage_time_left = _ripe_time
		State.RIPE:
			state = State.OVERRIPE
			_stage_time_left = balancing.overripe_time * _ripen_factor
		State.OVERRIPE:
			state = State.BURST
			_spawn_particles(OVERRIPE_HEAD)
			burst.emit()


func _spawn_particles(color: Color, amount: int = 22) -> void:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = amount
	particles.texture = _get_particle_texture()
	particles.lifetime = 0.55
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 180.0
	particles.initial_velocity_max = 360.0
	particles.gravity = Vector2(0, 700)
	particles.scale_amount_min = 0.35
	particles.scale_amount_max = 0.8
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


func _draw() -> void:
	var shown := stage if state == State.PRESSING else state
	match shown:
		State.POPPED:
			if pop_quality == Balancing.Outcome.PERFECT:
				var fade := 1.0 - _mark_time / PERFECT_MARK_TIME
				draw_circle(Vector2.ZERO, 9.0, Color(0.93, 0.55, 0.55, 0.6 * fade))
			else:
				_draw_spot()
		State.BURST:
			_draw_spot()
			draw_circle(Vector2(6, -4), 8.0, Color(0.85, 0.7, 0.2, 0.7))
		_:
			match kind:
				Kind.BLACKHEAD:
					_draw_blackhead()
				Kind.BOSS:
					_draw_boss()
				_:
					_draw_ripening(shown)
	if state == State.PRESSING and kind != Kind.BLACKHEAD:
		_draw_ring()


## Normal and deep ones: the look follows the ripeness stage.
func _draw_ripening(shown: State) -> void:
	var squeeze := 1.0 + 0.35 * pressure
	var deep := kind == Kind.DEEP
	var size := (DEEP_SCALE if deep else 1.0) * squeeze
	var radius := 0.0
	match shown:
		State.UNRIPE:
			radius = 13.0 * size
			_draw_bump(radius, DEEP_UNRIPE_COLOR if deep else UNRIPE_COLOR, Color.TRANSPARENT, 0.0)
		State.RIPE:
			var pulse := 1.0 + 0.08 * sin(_anim_time * 6.0)
			radius = 20.0 * pulse * size
			var color := RIPE_COLOR
			var head := 10.0 * pulse * size
			if deep:
				color = DEEP_LOOSE_COLOR if hits_done > 0 else DEEP_COLOR
				head *= 1.5 if hits_done > 0 else 0.7
			_draw_bump(radius, color, RIPE_HEAD, head)
		State.OVERRIPE:
			var wobble := Vector2(sin(_anim_time * 28.0) * 3.0, 0)
			draw_set_transform(wobble)
			radius = 27.0 * size
			var color := DEEP_OVERRIPE_COLOR if deep else OVERRIPE_COLOR
			_draw_bump(radius, color, OVERRIPE_HEAD, 15.0 * size)
			draw_set_transform(Vector2.ZERO)
	if deep and shown != State.UNRIPE:
		_draw_pips(radius)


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


func _draw_boss() -> void:
	var squeeze := 1.0 + 0.2 * pressure
	var pulse := 1.0 + 0.05 * sin(_anim_time * 4.0)
	var radius := (BOSS_RADIUS - BOSS_SHRINK * hits_done) * pulse * squeeze
	_draw_bump(radius, BOSS_COLOR, RIPE_HEAD, radius * 0.5)
	# Angry brows make it the boss.
	var brow_y := -radius * 0.62
	var brow_width := maxf(radius * 0.12, 4.0)
	draw_line(
		Vector2(-radius * 0.62, brow_y - 10), Vector2(-radius * 0.12, brow_y), OUTLINE, brow_width
	)
	draw_line(
		Vector2(radius * 0.62, brow_y - 10), Vector2(radius * 0.12, brow_y), OUTLINE, brow_width
	)
	_draw_pips(radius)


## Small dots under the pimple: one per perfect press needed, green when done.
func _draw_pips(radius: float) -> void:
	var count := hits_needed()
	var gap := 22.0
	var y := radius + 18.0
	for i in count:
		var center := Vector2((i - (count - 1) / 2.0) * gap, y)
		draw_circle(center, 8.0, OUTLINE)
		draw_circle(center, 5.5, PIP_DONE if i < hits_done else Color.WHITE)


func _draw_bump(radius: float, color: Color, head: Color, head_radius: float) -> void:
	draw_circle(Vector2.ZERO, radius + 3.0, OUTLINE)
	draw_circle(Vector2.ZERO, radius, color)
	if head_radius > 0.0:
		draw_circle(Vector2(0, -radius * 0.15), head_radius, head)
	draw_circle(Vector2(-radius * 0.35, -radius * 0.4), radius * 0.2, Color(1, 1, 1, 0.5))


func _draw_spot() -> void:
	draw_circle(Vector2.ZERO, 18.0, SPOT_COLOR)
	draw_circle(Vector2(12, 8), 11.0, SPOT_COLOR)
	draw_circle(Vector2(-11, 9), 9.0, SPOT_COLOR)


func _draw_ring() -> void:
	var zone_min := perfect_min()
	var zone_max := perfect_max()
	draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 96, RING_BACK, RING_WIDTH + 8.0, true)
	_draw_ring_part(0.0, zone_min, RING_WEAK, RING_WIDTH)
	_draw_ring_part(zone_min, zone_max, RING_PERFECT, RING_WIDTH)
	_draw_ring_part(zone_max, 1.0, RING_HARD, RING_WIDTH)
	_draw_ring_part(0.0, pressure, RING_FILL, RING_WIDTH * 0.4)
	var tip := Vector2.from_angle(ring_angle(pressure)) * RING_RADIUS
	draw_circle(tip, RING_WIDTH * 0.75, RING_TIP)
	draw_circle(tip, RING_WIDTH * 0.75, OUTLINE, false, 4.0, true)


func _draw_ring_part(from: float, to: float, color: Color, width: float) -> void:
	if to <= from:
		return
	var points := maxi(4, int(96 * (to - from)))
	draw_arc(
		Vector2.ZERO, RING_RADIUS, ring_angle(from), ring_angle(to), points, color, width, true
	)


## Ring angle for a pressure value. The ring runs clockwise and is turned so that
## the middle of the current perfect zone sits at the top, above the thumb.
func ring_angle(value: float) -> float:
	return -PI / 2.0 + TAU * (value - (perfect_min() + perfect_max()) / 2.0)
