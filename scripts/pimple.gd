class_name Pimple
extends Node2D
## One pimple (PLAN.md 3.1 and 3.2): ripens by itself and is pressed and released.
## It has no clock of its own: the game drives it through advance(), and input
## arrives through begin_press() and release(). That keeps it testable headless.

signal popped(quality: Balancing.Outcome)
signal failed(reason: FailReason)
signal burst

enum State { UNRIPE, RIPE, OVERRIPE, PRESSING, POPPED, BURST }
enum FailReason { TOO_WEAK, UNRIPE }

## Touch radius around the center in pixels (thumb-sized, above 96 px across).
const TOUCH_RADIUS := 64.0
const RING_RADIUS := 76.0
const RING_WIDTH := 16.0
## Seconds the mark of a perfect pop stays before it fades out.
const PERFECT_MARK_TIME := 1.2

const OUTLINE := Color("4a2c1d")
const UNRIPE_COLOR := Color("d9534f")
const RIPE_COLOR := Color("e47b7b")
const RIPE_HEAD := Color("fffbe6")
const OVERRIPE_COLOR := Color("c9a227")
const OVERRIPE_HEAD := Color("e8d16a")
const SPOT_COLOR := Color(0.85, 0.2, 0.2, 0.75)
const RING_BACK := Color(0, 0, 0, 0.3)
const RING_WEAK := Color("bdbdbd")
const RING_PERFECT := Color("3fbf5a")
const RING_HARD := Color("d93636")
const RING_FILL := Color("4a2c1d")
const RING_TIP := Color("ffffff")

static var _particle_texture: Texture2D

var balancing: Balancing
var state: State = State.UNRIPE
## Current pressure while pressing, 0 to 1.
var pressure: float = 0.0
## Ripeness stage underneath while the state is PRESSING.
var stage: State = State.UNRIPE
## Outcome of the pop (only meaningful in state POPPED).
var pop_quality: Balancing.Outcome = Balancing.Outcome.PERFECT

var _stage_time_left: float = 0.0
var _ripe_time: float = 0.0
var _anim_time: float = 0.0
var _mark_time: float = 0.0


func setup(p_balancing: Balancing, rng: RandomNumberGenerator) -> void:
	balancing = p_balancing
	_stage_time_left = rng.randf_range(balancing.unripe_time_min, balancing.unripe_time_max)
	_ripe_time = rng.randf_range(balancing.ripe_time_min, balancing.ripe_time_max)
	_anim_time = rng.randf() * 10.0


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
			_stage_time_left = balancing.overripe_time
	queue_redraw()


func advance(delta: float) -> void:
	_anim_time += delta
	match state:
		State.PRESSING:
			pressure = minf(pressure + delta / balancing.pressure_fill_time, 1.0)
			if pressure >= 1.0:
				release()
		State.UNRIPE, State.RIPE, State.OVERRIPE:
			_stage_time_left -= delta
			if _stage_time_left <= 0.0:
				_next_stage()
		State.POPPED:
			if pop_quality == Balancing.Outcome.PERFECT:
				_mark_time += delta
				if _mark_time >= PERFECT_MARK_TIME:
					queue_free()
	queue_redraw()


## Starts pressing. Ripening pauses until release. Returns false if not pressable.
func begin_press() -> bool:
	if not is_pressable():
		return false
	stage = state
	state = State.PRESSING
	pressure = 0.0
	z_index = 10
	queue_redraw()
	return true


## Judges the current pressure. Emits popped or failed.
func release() -> void:
	if state != State.PRESSING:
		return
	var released_at := pressure
	pressure = 0.0
	z_index = 0
	if stage == State.UNRIPE:
		state = stage
		failed.emit(FailReason.UNRIPE)
		return
	var outcome := balancing.judge(released_at)
	if outcome == Balancing.Outcome.TOO_WEAK:
		state = stage
		failed.emit(FailReason.TOO_WEAK)
		return
	state = State.POPPED
	pop_quality = outcome
	_spawn_particles(RIPE_HEAD if outcome == Balancing.Outcome.PERFECT else RING_HARD)
	queue_redraw()
	popped.emit(outcome)


## Lets go without judging (level ended while pressing).
func cancel_press() -> void:
	if state == State.PRESSING:
		state = stage
		pressure = 0.0
		z_index = 0
		queue_redraw()


func _next_stage() -> void:
	match state:
		State.UNRIPE:
			state = State.RIPE
			_stage_time_left = _ripe_time
		State.RIPE:
			state = State.OVERRIPE
			_stage_time_left = balancing.overripe_time
		State.OVERRIPE:
			state = State.BURST
			_spawn_particles(OVERRIPE_HEAD)
			burst.emit()


func _spawn_particles(color: Color) -> void:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.amount = 22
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
	var squeeze := 1.0 + 0.35 * pressure
	match shown:
		State.UNRIPE:
			_draw_bump(13.0 * squeeze, UNRIPE_COLOR, Color.TRANSPARENT, 0.0)
		State.RIPE:
			var pulse := 1.0 + 0.08 * sin(_anim_time * 6.0)
			_draw_bump(20.0 * pulse * squeeze, RIPE_COLOR, RIPE_HEAD, 10.0 * pulse * squeeze)
		State.OVERRIPE:
			var wobble := Vector2(sin(_anim_time * 28.0) * 3.0, 0)
			draw_set_transform(wobble)
			_draw_bump(27.0 * squeeze, OVERRIPE_COLOR, OVERRIPE_HEAD, 15.0 * squeeze)
			draw_set_transform(Vector2.ZERO)
		State.POPPED:
			if pop_quality == Balancing.Outcome.PERFECT:
				var fade := 1.0 - _mark_time / PERFECT_MARK_TIME
				draw_circle(Vector2.ZERO, 9.0, Color(0.93, 0.55, 0.55, 0.6 * fade))
			else:
				_draw_spot()
		State.BURST:
			_draw_spot()
			draw_circle(Vector2(6, -4), 8.0, Color(0.85, 0.7, 0.2, 0.7))
	if state == State.PRESSING:
		_draw_ring()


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
	draw_arc(Vector2.ZERO, RING_RADIUS, 0.0, TAU, 64, RING_BACK, RING_WIDTH + 8.0, true)
	_draw_ring_part(0.0, balancing.perfect_min, RING_WEAK, RING_WIDTH)
	_draw_ring_part(balancing.perfect_min, balancing.perfect_max, RING_PERFECT, RING_WIDTH)
	_draw_ring_part(balancing.perfect_max, 1.0, RING_HARD, RING_WIDTH)
	_draw_ring_part(0.0, pressure, RING_FILL, RING_WIDTH * 0.4)
	var tip := Vector2.from_angle(_ring_angle(pressure)) * RING_RADIUS
	draw_circle(tip, RING_WIDTH * 0.75, RING_TIP)
	draw_circle(tip, RING_WIDTH * 0.75, OUTLINE, false, 4.0, true)


func _draw_ring_part(from: float, to: float, color: Color, width: float) -> void:
	if to <= from:
		return
	var points := maxi(4, int(64 * (to - from)))
	draw_arc(
		Vector2.ZERO, RING_RADIUS, _ring_angle(from), _ring_angle(to), points, color, width, true
	)


## Ring angle for a pressure value: starts at the top, runs clockwise.
func _ring_angle(value: float) -> float:
	return -PI / 2.0 + TAU * value
