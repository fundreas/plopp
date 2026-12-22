class_name PimpleLook
extends RefCounted
## How a pimple looks (PLAN.md phase 6): the pimple is the display. Everything the
## player needs is drawn here, in code, with soft transitions:
##
## - Shape: the two halves are drawn one by one and follow their side pressure. A
##   squeezed half gets narrower and bulges up (taller), a pulled half gets flat and
##   wide; different pressures make an egg, symmetric means right.
## - Head and core: the white head (squeeze) or the opening pore with its rising core
##   (pull) grow with the progress; the skin shines more and more; just before the
##   pop it trembles and a first droplet shows.
## - Colour: healthy pink while worked well; red from the overloaded side when
##   lopsided, from both sides when too hard; the inflamed halo shows the irritation;
##   the skin turns pale where the thumbs press.
## - Arrows: the side that has to catch up gets a big pulsing arrow, the side that is
##   ahead a small one pointing back; balanced, both are the same and calm.
## - Magnifier: gripped, it grows to about double size; released, it shrinks back.
## - Motion: side pressures, size and progress follow springs (wobbly, not stiff).
##
## The pimple owns one of these, calls advance() from its own advance() and draw()
## from its _draw(); nothing here changes the rules.

## What a side's arrow shows (see arrows()).
enum Arrow { CALM, BIG, BACK, FAINT }

## Seconds the mark of a clean pop stays before it is gone (collapse and crater).
const CLEAN_MARK_TIME := 2.0
## Seconds the body needs to fall in on itself after a clean pop.
const COLLAPSE_TIME := 0.2
## Seconds the squirt of a clean pop flies.
const SQUIRT_TIME := 0.35
## Seconds of the short pop-up when it turns ripe, and of the swell when a section
## is done (deep one, boss).
const RIPE_POP_TIME := 0.35
const SECTION_TIME := 0.4
const BOSS_RADIUS := 50.0
const DEEP_SCALE := 1.3
## The pull pimple is a wide, flat oval: width and height factors of its body.
const PULL_WIDE := 1.5
const PULL_FLAT := 0.78
## Size when gripped (the magnifier), per kind.
const MAGNIFY: Dictionary[Pimple.Kind, float] = {
	Pimple.Kind.SQUEEZE: 2.0,
	Pimple.Kind.PULL: 1.75,
	Pimple.Kind.DEEP: 1.6,
	Pimple.Kind.BOSS: 1.15,
}
## Swelling at full progress.
const SWELL := 0.15
## Shape change of a half at full side pressure: squeezed narrower and taller,
## pulled wider and flatter.
const SQUEEZE_NARROW := 0.22
const SQUEEZE_TALL := 0.45
const PULL_WIDEN := 0.5
const PULL_FLATTEN := 0.22
## How much the taller half's height leans toward its end (the egg).
const EGG := 2.4
## Springs of the side pressures, the size and the progress: stiffness (1/s²) and
## damping (1/s). Low damping wobbles.
const SIDE_STIFF := 220.0
const SIDE_DAMP := 11.0
const SIZE_STIFF := 160.0
const SIZE_DAMP := 13.0
## How far the halves sway against each other while the content shifts.
const SHIFT_SWAY := 0.12
## Seconds per spring sub-step (keeps the springs the same at any frame rate).
const SPRING_STEP := 1.0 / 240.0
## How fast colours and the axis angle follow (1/s).
const FOLLOW := 14.0
## Trembling (px) at full progress of the last section, and where it starts.
const TREMBLE := 2.6
const TREMBLE_FROM := 0.8
## The droplet shows from this progress of the last section on.
const DROP_FROM := 0.85
## Gesture arrows: gap to the pimple, length, head size and line width (px), and
## how far they rise above the axis while gripped (radians), out of the thumbs' way.
const ARROW_GAP := 12.0
const ARROW_LENGTH := 36.0
const ARROW_HEAD := 18.0
const ARROW_WIDTH := 9.0
const ARROW_RISE := 0.75
## Target circles for the thumbs: radius.
const TARGET_RADIUS := 40.0
## Seconds a sore spot needs to fade out at the end of its time.
const SORE_FADE := 3.0

const OUTLINE := Style.OUTLINE
const UNRIPE_COLOR := Color("eba79a")
## Healthy, well worked: rosy.
const RIPE_COLOR := Color("f39aa0")
const RIPE_HEAD := Color("fffbea")
const PUS := Color("f5e3a0")
const OVERRIPE_COLOR := Color("d9b43a")
const OVERRIPE_HEAD := Color("e8d16a")
const PULL_UNRIPE_COLOR := Color("d9abc8")
const PULL_COLOR := Color("b77ad6")
const PULL_CORE := Color("4e1f60")
const CORE := Color("efd579")
const PULL_OVERRIPE_COLOR := Color("b9a24a")
const DEEP_UNRIPE_COLOR := Color("c98a8a")
const DEEP_COLOR := Color("b9546a")
const DEEP_OVERRIPE_COLOR := Color("9c7a17")
const BLACKHEAD_SKIN := Color("e3a985")
const BLACKHEAD_DOT := Color("2b211c")
const BOSS_COLOR := Color("cf5462")
## Red of pain (lopsided, too hard) and of the inflamed halo.
const INFLAMED := Color("d8101e")
const HALO := Color(0.95, 0.12, 0.12)
## Skin pressed pale under the thumbs.
const PALE := Color("fff0e2")
const DROP := Color("ffe37a")
const SPOT_COLOR := Color(0.85, 0.2, 0.2, 0.75)
const CRATER := Color("c9666b")
const SORE_COLOR := Color("e3303c")
const SORE_CORE := Color("8f1420")
const COUNTDOWN := Color("e0861b")
const SHADOW := Color(0.2, 0.08, 0.02, 0.18)

static var _particle_texture: Texture2D

## Displayed side pressures (springs toward the real ones).
var left: float = 0.0
var right: float = 0.0
## Displayed magnification (spring toward 1 or the kind's MAGNIFY).
var magnify: float = 1.0
## Displayed progress of the section (spring).
var head: float = 0.0
## Displayed redness per side (lopsided, too hard), 0 to 1, and the pale pressure.
var red_left: float = 0.0
var red_right: float = 0.0
var pale_left: float = 0.0
var pale_right: float = 0.0
var angle: float = 0.0

## Speeds of the springs above.
var _left_speed: float = 0.0
var _right_speed: float = 0.0
var _magnify_speed: float = 0.0
var _head_speed: float = 0.0
var _anim_time: float = 0.0
var _ripe_pop_time: float = INF
var _section_time: float = INF
var _pop_color: Color = RIPE_COLOR
## Direction of a clean pop's squirt.
var _squirt: Vector2 = Vector2.UP


func setup(rng: RandomNumberGenerator) -> void:
	_anim_time = rng.randf() * 10.0


## The spring and colour targets from the pimple's state; frame-rate independent.
func advance(pimple: Pimple, delta: float) -> void:
	_anim_time += delta
	_ripe_pop_time += delta
	_section_time += delta
	var pressing := pimple.state == Pimple.State.PRESSING
	var grow: float = MAGNIFY.get(pimple.kind, 1.0) if pressing else 1.0
	var target_head := pimple.progress
	# While the content shifts, the halves sway against each other.
	var sway := SHIFT_SWAY * sin(_anim_time * 7.0) if pimple.shifting else 0.0
	var target_left := pimple.pressure_left + sway
	var target_right := pimple.pressure_right - sway
	var steps := maxi(ceili(delta / SPRING_STEP), 1)
	var step := delta / steps
	for i in steps:
		var a := _spring(left, _left_speed, target_left, SIDE_STIFF, SIDE_DAMP, step)
		left = a.x
		_left_speed = a.y
		var b := _spring(right, _right_speed, target_right, SIDE_STIFF, SIDE_DAMP, step)
		right = b.x
		_right_speed = b.y
		var c := _spring(magnify, _magnify_speed, grow, SIZE_STIFF, SIZE_DAMP, step)
		magnify = c.x
		_magnify_speed = c.y
		var d := _spring(head, _head_speed, target_head, SIZE_STIFF, SIZE_DAMP, step)
		head = d.x
		_head_speed = d.y
	var follow := 1.0 - exp(-FOLLOW * delta)
	var reds := _redness(pimple)
	red_left = lerpf(red_left, reds.x, follow)
	red_right = lerpf(red_right, reds.y, follow)
	pale_left = lerpf(pale_left, minf(pimple.push_left, 1.2), follow)
	pale_right = lerpf(pale_right, minf(pimple.push_right, 1.2), follow)
	angle = lerp_angle(angle, pimple.thumb_angle if pressing else 0.0, follow)


## One spring step: returns (position, speed).
static func _spring(
	x: float, speed: float, target: float, stiff: float, damp: float, dt: float
) -> Vector2:
	speed += (stiff * (target - x) - damp * speed) * dt
	return Vector2(x + speed * dt, speed)


## Redness of the left and the right side: the stronger side when lopsided (it
## starts a little before the limit, as a warning), a pushing side too far ahead.
func _redness(pimple: Pimple) -> Vector2:
	if pimple.state != Pimple.State.PRESSING:
		return Vector2.ZERO
	var limit := pimple.balance_limit
	var diff := pimple.pressure_left - pimple.pressure_right
	var strong_push := pimple.push_left if diff > 0.0 else pimple.push_right
	var lop := smoothstep(limit * 0.6, limit + 0.2, absf(diff))
	# Only what a thumb does turns red: a thick side resting under its thumb is just thick.
	lop *= smoothstep(0.0, 0.12, strong_push)
	var margin := pimple.balancing.too_hard_margin
	var ahead_left := pimple.pressure_left - pimple.progress
	var ahead_right := pimple.pressure_right - pimple.progress
	var hard_left := smoothstep(margin - 0.15, margin + 0.2, ahead_left)
	var hard_right := smoothstep(margin - 0.15, margin + 0.2, ahead_right)
	if pimple.push_left < Pimple.PUSHING:
		hard_left = 0.0
	if pimple.push_right < Pimple.PUSHING:
		hard_right = 0.0
	return Vector2(
		maxf(lop if diff > 0.0 else 0.0, hard_left), maxf(lop if diff < 0.0 else 0.0, hard_right)
	)


func on_ripe() -> void:
	_ripe_pop_time = 0.0


func on_section() -> void:
	_section_time = 0.0
	head = 0.0
	_head_speed = 0.0


## The pop: a clean one sprays its content out in an arc, an irritated one smears.
func on_pop(pimple: Pimple, clean: bool) -> void:
	_pop_color = _body_color(pimple, pimple.stage)
	if pimple.kind == Pimple.Kind.BLACKHEAD:
		particles(pimple, RIPE_HEAD)
		return
	var big := 1.6 if pimple.kind == Pimple.Kind.BOSS else 1.0
	if clean:
		_squirt = Vector2.UP.rotated(sin(_anim_time * 3.7) * 0.5)
		var content := CORE if pimple.current_motion() == Balancing.Motion.PULL else PUS
		particles(pimple, RIPE_HEAD, roundi(30 * big), 2.4 * big, _squirt, 9.0, 1700.0)
		particles(pimple, content, roundi(14 * big), 1.9 * big, _squirt, 16.0, 1700.0)
	else:
		particles(pimple, Color("e8a090"), 10, 0.6, Vector2.UP, 70.0)


## A one-shot burst of round particles from the pimple: `direction` and `spread`
## (degrees) aim it, `gravity` bends it into an arc.
static func particles(
	pimple: Pimple,
	color: Color,
	amount: int = 22,
	power: float = 1.0,
	direction: Vector2 = Vector2.UP,
	spread: float = 180.0,
	gravity: float = 700.0
) -> void:
	var emitter := CPUParticles2D.new()
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.amount = amount
	emitter.texture = _get_particle_texture()
	emitter.lifetime = 0.45 + 0.2 * power
	emitter.direction = direction
	emitter.spread = spread
	emitter.initial_velocity_min = 180.0 * power
	emitter.initial_velocity_max = 360.0 * power
	emitter.gravity = Vector2(0, gravity)
	emitter.scale_amount_min = 0.35 * sqrt(power)
	emitter.scale_amount_max = 0.8 * sqrt(power)
	emitter.color = color
	emitter.z_index = 20
	pimple.add_child(emitter)
	emitter.emitting = true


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


# --- Drawing ---


func draw(pimple: Pimple) -> void:
	var shown := pimple.stage if pimple.state == Pimple.State.PRESSING else pimple.state
	match shown:
		Pimple.State.POPPED:
			if pimple.kind == Pimple.Kind.BLACKHEAD:
				_draw_crater(pimple, 0.5)
			elif pimple.pop_clean:
				_draw_crater(pimple, 1.0)
			else:
				_draw_smear(pimple)
		Pimple.State.BURST, Pimple.State.CRUSHED:
			_draw_sore(pimple)
		_:
			if pimple.kind == Pimple.Kind.BLACKHEAD:
				_draw_blackhead(pimple)
			else:
				_draw_pimple(pimple, shown)


## Resting radius of the body (by type and stage), before swelling and magnifier.
static func base_radius(pimple: Pimple, shown: Pimple.State) -> float:
	if pimple.kind == Pimple.Kind.BOSS:
		return BOSS_RADIUS
	var radius: float = {Pimple.State.UNRIPE: 14.0, Pimple.State.OVERRIPE: 26.0}.get(shown, 22.0)
	return radius * (DEEP_SCALE if pimple.kind == Pimple.Kind.DEEP else 1.0)


## Radius as drawn now: swelling, pulse, the pop-ups and the magnifier.
func radius(pimple: Pimple, shown: Pimple.State) -> float:
	var punch := 0.0
	if _ripe_pop_time < RIPE_POP_TIME:
		punch += 0.45 * sin(PI * _ripe_pop_time / RIPE_POP_TIME)
	if _section_time < SECTION_TIME:
		punch += 0.25 * sin(PI * _section_time / SECTION_TIME)
	var pulse := 1.0
	if shown == Pimple.State.RIPE and pimple.state != Pimple.State.PRESSING:
		pulse = 1.0 + 0.05 * sin(_anim_time * 5.0)
	var swell := 1.0 + SWELL * pimple.total_progress
	return base_radius(pimple, shown) * swell * (pulse + punch) * magnify


## The width and height factors of the body before the halves deform it.
func _base_shape(pimple: Pimple, shown: Pimple.State) -> Vector2:
	if shown == Pimple.State.UNRIPE:
		var wide := PULL_WIDE if pimple.kind == Pimple.Kind.PULL else 1.25
		return Vector2(wide, 0.6 if pimple.kind == Pimple.Kind.PULL else 0.7)
	if pimple.kind == Pimple.Kind.PULL:
		return Vector2(PULL_WIDE, PULL_FLAT)
	return Vector2.ONE


## Half-width and half-height factors of one half at displayed side pressure `q`.
static func _half(q: float, pull: bool) -> Vector2:
	q = clampf(q, -0.2, 1.3)
	if pull:
		return Vector2(1.0 + PULL_WIDEN * q, 1.0 - PULL_FLATTEN * q)
	return Vector2(1.0 - SQUEEZE_NARROW * q, 1.0 + SQUEEZE_TALL * q)


## Outline point of the body at angle `theta` (0: toward the right thumb), for the
## halves `half_left` and `half_right` (width, height factors) and radius `r`.
static func _outline_point(
	theta: float, r: float, base: Vector2, half_left: Vector2, half_right: Vector2
) -> Vector2:
	var c := cos(theta)
	var t := smoothstep(-0.35, 0.35, c)
	var width := lerpf(half_left.x, half_right.x, t)
	var middle := (half_left.y + half_right.y) / 2.0
	var side := lerpf(half_left.y, half_right.y, t)
	var height := middle + EGG * (side - middle) * absf(c)
	return Vector2(c * width * base.x, sin(theta) * height * base.y) * r


func _draw_pimple(pimple: Pimple, shown: Pimple.State) -> void:
	var r := radius(pimple, shown)
	var base := _base_shape(pimple, shown)
	var pull := pimple.current_motion() == Balancing.Motion.PULL
	var pressing := pimple.state == Pimple.State.PRESSING
	var half_left := _half(left, pull)
	var half_right := _half(right, pull)
	_draw_targets(pimple)
	var offset := _jiggle(pimple, shown)
	pimple.draw_set_transform(offset, angle)
	if pressing:
		_draw_pale(pimple, r, base, half_left, half_right)
	_draw_halo(pimple, r, base, half_left, half_right)
	var rim := PackedVector2Array()
	var count := 48
	for i in count:
		rim.append(_outline_point(TAU * i / count, r, base, half_left, half_right))
	# Shadow, then the two halves, then the outline over both.
	var shadow := PackedVector2Array()
	for point in rim:
		shadow.append(point * 1.06 + Vector2(0, r * 0.28))
	pimple.draw_colored_polygon(shadow, SHADOW)
	var color := _body_color(pimple, shown)
	_draw_halves(pimple, rim, color, shown)
	var outline := Color(OUTLINE, 0.5) if shown == Pimple.State.UNRIPE else OUTLINE
	var closed := rim.duplicate()
	closed.append(rim[0])
	pimple.draw_polyline(closed, outline, 2.0 + magnify, true)
	if shown != Pimple.State.UNRIPE:
		if pull:
			_draw_pore(pimple, r, base, shown)
		else:
			_draw_head(pimple, r, shown)
	_draw_shine(pimple, r, base, half_left, shown)
	if pimple.kind == Pimple.Kind.BOSS:
		_draw_brows(pimple, r)
	_draw_anger(pimple, r, base)
	if shown == Pimple.State.OVERRIPE and pimple.kind != Pimple.Kind.BOSS:
		_draw_countdown(pimple, r, base)
	if shown != Pimple.State.UNRIPE:
		var edge_left := absf(_outline_point(PI, r, base, half_left, half_right).x)
		var edge_right := _outline_point(0.0, r, base, half_left, half_right).x
		_draw_arrows(pimple, edge_left, edge_right, pull)
	pimple.draw_set_transform(Vector2.ZERO)


## Wobble of a worked pimple, the tremble just before the pop, the overripe shake.
func _jiggle(pimple: Pimple, shown: Pimple.State) -> Vector2:
	var offset := Vector2.ZERO
	if shown == Pimple.State.OVERRIPE:
		offset += Vector2(sin(_anim_time * 28.0) * 3.0, cos(_anim_time * 23.0))
	if pimple.state == Pimple.State.PRESSING and pimple.last_section:
		var shiver := smoothstep(TREMBLE_FROM, 1.0, head) * TREMBLE * magnify * 0.6
		offset += (
			Vector2(sin(_anim_time * 61.0) + sin(_anim_time * 37.0), cos(_anim_time * 53.0))
			* shiver
		)
	return offset


## Body colour: by type and stage, toward the angry red with the irritation.
func _body_color(pimple: Pimple, shown: Pimple.State) -> Color:
	var color := RIPE_COLOR
	match pimple.kind:
		Pimple.Kind.PULL:
			color = PULL_COLOR
			if shown == Pimple.State.UNRIPE:
				color = PULL_UNRIPE_COLOR
			elif shown == Pimple.State.OVERRIPE:
				color = PULL_OVERRIPE_COLOR
		Pimple.Kind.DEEP:
			color = DEEP_COLOR
			if shown == Pimple.State.UNRIPE:
				color = DEEP_UNRIPE_COLOR
			elif shown == Pimple.State.OVERRIPE:
				color = DEEP_OVERRIPE_COLOR
		Pimple.Kind.BOSS:
			color = BOSS_COLOR
		_:
			if shown == Pimple.State.UNRIPE:
				color = UNRIPE_COLOR
			elif shown == Pimple.State.OVERRIPE:
				color = OVERRIPE_COLOR
	return color.lerp(INFLAMED, 0.5 * pimple.irritation)


## The two halves as fans from the middle; each rim point is reddened by its
## side's redness, strongest at that side's end, so the red runs in from there.
func _draw_halves(
	pimple: Pimple, rim: PackedVector2Array, color: Color, shown: Pimple.State
) -> void:
	var count := rim.size()
	var dome := color.lightened(0.18 + 0.12 * head) if shown != Pimple.State.UNRIPE else color
	var middle_red := (red_left + red_right) * 0.25
	var center_color := dome.lerp(INFLAMED, middle_red)
	for half in 2:
		var points := PackedVector2Array([Vector2.ZERO])
		var colors := PackedColorArray([center_color])
		# Right half: from the bottom (a quarter turn) over 0 to the top; left: the rest.
		var first := -count / 4 if half == 1 else count / 4
		for k in count / 2 + 1:
			var i := posmod(first + k, count)
			var theta := TAU * i / count
			var c := cos(theta)
			var toward_right := pow((1.0 + c) / 2.0, 2.0)
			var toward_left := pow((1.0 - c) / 2.0, 2.0)
			var red := clampf(red_left * toward_left + red_right * toward_right, 0.0, 1.0)
			points.append(rim[i])
			colors.append(color.darkened(0.06).lerp(INFLAMED, red))
		var indices := PackedInt32Array()
		for k in points.size() - 2:
			indices.append_array([0, k + 1, k + 2])
		RenderingServer.canvas_item_add_triangle_array(
			pimple.get_canvas_item(), indices, points, colors
		)


## Soft radial blob: `color` in the middle fading out to the rim (scaled outline).
static func _soft(
	pimple: Pimple, center: Vector2, radii: Vector2, color: Color, count: int = 24
) -> void:
	var points := PackedVector2Array([center])
	var colors := PackedColorArray([color])
	for i in count + 1:
		points.append(center + Vector2.from_angle(TAU * i / count) * radii)
		colors.append(Color(color, 0.0))
	var indices := PackedInt32Array()
	for k in count:
		indices.append_array([0, k + 1, k + 2])
	RenderingServer.canvas_item_add_triangle_array(
		pimple.get_canvas_item(), indices, points, colors
	)


## Pale skin where the thumbs press, between the pimple and each thumb.
func _draw_pale(
	pimple: Pimple, r: float, base: Vector2, half_left: Vector2, half_right: Vector2
) -> void:
	for side in 2:
		var pale := pale_left if side == 0 else pale_right
		if pale < 0.02:
			continue
		var half := half_left if side == 0 else half_right
		var sign := -1.0 if side == 0 else 1.0
		var x := sign * (half.x * base.x * r + r * 0.5)
		var radii := Vector2(r * (0.55 + 0.35 * pale), r * half.y * base.y * 1.1)
		_soft(pimple, Vector2(x, 0), radii, Color(PALE, minf(0.85 * pale, 0.85)))


## The inflamed halo: bigger and stronger with the irritation.
func _draw_halo(
	pimple: Pimple, r: float, base: Vector2, half_left: Vector2, half_right: Vector2
) -> void:
	var level := pimple.irritation
	if level < 0.02:
		return
	var reach := 1.45 + 0.75 * level
	var size := Vector2(
		(half_left.x + half_right.x) / 2.0 * base.x, (half_left.y + half_right.y) / 2.0 * base.y
	)
	_soft(pimple, Vector2.ZERO, size * r * reach, Color(HALO, 0.25 + 0.5 * level))
	if level >= pimple.balancing.clean_irritation:
		var pulse := 0.5 + 0.5 * sin(_anim_time * 6.0)
		var ring := size * r * (1.25 + 0.2 * level)
		_ellipse_line(pimple, ring, Color(HALO, (0.25 + 0.25 * pulse) * level), 4.0)


static func _ellipse_line(pimple: Pimple, radii: Vector2, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 41:
		points.append(Vector2.from_angle(TAU * i / 40.0) * radii)
	pimple.draw_polyline(points, color, width, true)


## Squeeze: the white head grows with the progress and rises; near the pop a
## droplet shows on top.
func _draw_head(pimple: Pimple, r: float, shown: Pimple.State) -> void:
	var deep := pimple.kind == Pimple.Kind.DEEP or pimple.kind == Pimple.Kind.BOSS
	var size := (0.16 if deep else 0.2) + 0.4 * head
	var head_r := r * size
	var lift := -r * (0.04 + 0.16 * head)
	var color := OVERRIPE_HEAD if shown == Pimple.State.OVERRIPE else RIPE_HEAD
	pimple.draw_circle(Vector2(0, lift), head_r * (1.2 + 0.15 * head), Color(PUS, 0.6 + 0.3 * head))
	pimple.draw_circle(Vector2(0, lift), head_r + 1.5, Color(OUTLINE, 0.18 + 0.2 * head))
	pimple.draw_circle(Vector2(0, lift), head_r, color)
	pimple.draw_circle(Vector2(-head_r * 0.35, lift - head_r * 0.35), head_r * 0.28, Color.WHITE)
	if pimple.last_section:
		_draw_drop(pimple, Vector2(0, lift - head_r * 0.85), r)


## Pull: the pore opens along the axis and the core rises out of it; in the pull
## section of the deep one and the boss the loosened head sits in the pore.
func _draw_pore(pimple: Pimple, r: float, base: Vector2, shown: Pimple.State) -> void:
	var loose := pimple.kind != Pimple.Kind.PULL
	var length := r * base.x * (0.4 + 0.2 * head) * (0.8 if loose else 1.0)
	var open := r * base.y * ((0.24 if loose else 0.1) + 0.48 * head)
	var pore := Vector2(length, open)
	_filled_ellipse(pimple, Vector2.ZERO, pore, PULL_CORE)
	var core := RIPE_HEAD if loose else CORE
	if shown == Pimple.State.OVERRIPE:
		core = OVERRIPE_HEAD
	# Bigger, higher and rounder with the progress.
	var core_size := Vector2(pore.x * (0.42 + 0.38 * head), pore.y * (0.45 + 0.75 * head))
	var core_at := Vector2(0, -open * 0.45 * head)
	_filled_ellipse(pimple, core_at, core_size + Vector2(2.0, 2.0), Color(OUTLINE, 0.45))
	_filled_ellipse(pimple, core_at, core_size, core)
	var shine := core_at - core_size * 0.35
	_filled_ellipse(pimple, shine, core_size * 0.3, Color(1, 1, 1, 0.8))
	if pimple.last_section:
		_draw_drop(pimple, core_at + Vector2(core_size.x * 0.25, -core_size.y * 0.95), r)


static func _filled_ellipse(pimple: Pimple, center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 32:
		points.append(center + Vector2.from_angle(TAU * i / 32.0) * radii)
	pimple.draw_colored_polygon(points, color)


## A yellowish droplet that grows over the last bit before the pop.
func _draw_drop(pimple: Pimple, at: Vector2, r: float) -> void:
	var grown := smoothstep(DROP_FROM, 1.0, head)
	if grown <= 0.0:
		return
	var size := r * 0.22 * grown
	pimple.draw_circle(at, size + 1.5, Color(OUTLINE, 0.45))
	pimple.draw_circle(at, size, DROP)
	pimple.draw_circle(at - Vector2(size, size) * 0.3, size * 0.35, Color.WHITE)


## The tight, shiny skin: the highlight grows and brightens with the progress.
func _draw_shine(
	pimple: Pimple, r: float, base: Vector2, half_left: Vector2, shown: Pimple.State
) -> void:
	var tight := head if shown != Pimple.State.UNRIPE else 0.0
	var at := Vector2(-r * 0.42 * half_left.x * base.x, -r * 0.45 * half_left.y * base.y)
	var size := Vector2(r * (0.16 + 0.08 * tight) * base.x, r * (0.11 + 0.05 * tight) * base.y)
	_filled_ellipse(pimple, at, size, Color(1, 1, 1, 0.4 + 0.45 * tight))
	if tight > 0.4:
		var arc_alpha := smoothstep(0.4, 1.0, tight) * 0.7
		var points := PackedVector2Array()
		for i in 9:
			var theta := lerpf(-2.6, -1.9, i / 8.0)
			points.append(Vector2(cos(theta) * base.x, sin(theta) * base.y) * r * 0.78)
		pimple.draw_polyline(points, Color(1, 1, 1, arc_alpha), 2.0 + magnify, true)


## Angry brows make it the boss; they draw together with the irritation.
func _draw_brows(pimple: Pimple, r: float) -> void:
	var tilt := 10.0 + 10.0 * pimple.irritation
	var brow_y := -r * 0.66
	var width := maxf(r * 0.12, 4.0)
	pimple.draw_line(
		Vector2(-r * 0.64, brow_y - tilt), Vector2(-r * 0.14, brow_y), OUTLINE, width, true
	)
	pimple.draw_line(
		Vector2(r * 0.64, brow_y - tilt), Vector2(r * 0.14, brow_y), OUTLINE, width, true
	)


## A comic anger mark next to it once it is well irritated.
func _draw_anger(pimple: Pimple, r: float, base: Vector2) -> void:
	var level := smoothstep(0.35, 0.6, pimple.irritation)
	if level <= 0.0:
		return
	var at := Vector2(r * base.x * 0.85, -r * base.y * 0.95) + Vector2(10, -10)
	var size := 9.0 + 3.0 * magnify
	var color := Color(INFLAMED, level)
	for corner in 4:
		var turn := Vector2.from_angle(PI / 4.0 + corner * PI / 2.0)
		var tip := at + turn * size
		var side := turn.orthogonal() * size * 0.55
		pimple.draw_line(tip + side, at + turn * size * 0.35, color, 3.5, true)
		pimple.draw_line(tip - side, at + turn * size * 0.35, color, 3.5, true)


## The ring around an overripe pimple runs out as it is about to burst.
func _draw_countdown(pimple: Pimple, r: float, base: Vector2) -> void:
	var share := pimple.stage_time_share()
	var reach := r * base.x + 12.0
	pimple.draw_circle(Vector2.ZERO, reach, Color(OUTLINE, 0.25), false, 7.0, true)
	if share > 0.0:
		pimple.draw_arc(
			Vector2.ZERO, reach, -PI / 2.0, -PI / 2.0 + TAU * share, 48, COUNTDOWN, 7.0, true
		)


## Two pale circles left and right of it: where the thumbs belong for a squeeze.
func _draw_targets(pimple: Pimple) -> void:
	if pimple.targets_left <= 0.0:
		return
	var alpha := clampf(pimple.targets_left / 0.3, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_anim_time * 6.0)
	var x := pimple.target_offset
	for side: float in [-1.0, 1.0]:
		var center := Vector2(side * x, 0)
		pimple.draw_circle(center, TARGET_RADIUS, Color(1, 1, 1, (0.3 + 0.15 * pulse) * alpha))
		pimple.draw_circle(center, TARGET_RADIUS, Color(1, 1, 1, 0.9 * alpha), false, 5.0, true)


## What the arrow of each side shows: the side behind a big pulsing one, the side
## ahead a small one pointing back; balanced, both calm.
func arrows(pimple: Pimple) -> Array[Arrow]:
	var result: Array[Arrow] = [Arrow.CALM, Arrow.CALM]
	var pushes := [pimple.push_left, pimple.push_right]
	var pressures := [pimple.pressure_left, pimple.pressure_right]
	var diff: float = pressures[0] - pressures[1]
	if absf(diff) > pimple.balance_limit * 0.5:
		var behind := 1 if diff > 0.0 else 0
		result[behind] = Arrow.BIG
		result[1 - behind] = Arrow.BACK if pushes[1 - behind] >= Pimple.PUSHING else Arrow.FAINT
	if pimple.state == Pimple.State.PRESSING:
		var margin := pimple.balancing.too_hard_margin
		for side in 2:
			var ahead: float = pressures[side] - pimple.progress
			if pushes[side] >= Pimple.PUSHING and ahead > margin - 0.05:
				result[side] = Arrow.BACK
	return result


func _draw_arrows(pimple: Pimple, edge_left: float, edge_right: float, pull: bool) -> void:
	var squeeze := not pull
	var color := Style.PULL if pull else Style.SQUEEZE
	var modes := arrows(pimple)
	# While gripped the thumbs sit on the axis: the arrows rise above it.
	var rise := clampf((magnify - 1.0) / 0.5, 0.0, 1.0) * ARROW_RISE
	for side in 2:
		var sign := -1.0 if side == 0 else 1.0
		var edge := edge_left if side == 0 else edge_right
		var mode := modes[side]
		var size := 1.0
		var alpha := 1.0
		var wiggle := 0.0
		var inward := squeeze
		match mode:
			Arrow.BIG:
				size = 1.45 + 0.12 * sin(_anim_time * 9.0)
				wiggle = 5.0 * sin(_anim_time * 9.0)
			Arrow.BACK:
				size = 0.62
				inward = not squeeze
			Arrow.FAINT:
				size = 0.62
				alpha = 0.55
		var length := ARROW_LENGTH * size
		var reach := edge + ARROW_GAP + length / 2.0
		var center := Vector2(sign * reach * cos(rise), -reach * sin(rise) * 0.9)
		center.x += sign * (wiggle if inward else -wiggle)
		var toward := Vector2(-sign, 0) if inward else Vector2(sign, 0)
		var from := center - toward * length / 2.0
		var to := center + toward * length / 2.0
		_draw_arrow(pimple, from, to, Color(color, alpha), size)


## One arrow from `from` to its tip at `to`, with a dark outline.
static func _draw_arrow(
	pimple: Pimple, from: Vector2, to: Vector2, color: Color, size: float
) -> void:
	var direction := (to - from).normalized()
	var head_size := ARROW_HEAD * sqrt(size)
	var side := direction.orthogonal() * head_size * 0.7
	var head_base := to - direction * head_size
	var head := PackedVector2Array([to, head_base + side, head_base - side, to])
	var width := ARROW_WIDTH * sqrt(size)
	var outline := Color(OUTLINE, color.a)
	if from.distance_to(head_base) > 1.0:
		pimple.draw_line(from, head_base, outline, width + 6.0)
	pimple.draw_polyline(head, outline, 6.0, true)
	if from.distance_to(head_base) > 1.0:
		pimple.draw_line(from, head_base + direction, color, width)
	pimple.draw_colored_polygon(head.slice(0, 3), color)


func _draw_blackhead(pimple: Pimple) -> void:
	pimple.draw_circle(Vector2.ZERO, 17.0, BLACKHEAD_SKIN)
	pimple.draw_circle(Vector2.ZERO, 17.0, Color(OUTLINE, 0.35), false, 2.0, true)
	if pimple.state == Pimple.State.PRESSING:
		# Target distance for the swipe, and the plug following the finger.
		var reach := pimple.balancing.blackhead_swipe_distance
		pimple.draw_circle(Vector2.ZERO, reach, Color(1, 1, 1, 0.7), false, 4.0, true)
		var plug := pimple.swipe_drag().limit_length(reach)
		pimple.draw_line(Vector2.ZERO, plug, Color(BLACKHEAD_DOT, 0.5), 8.0, true)
		pimple.draw_circle(plug, 10.0, BLACKHEAD_DOT)
	else:
		pimple.draw_circle(Vector2.ZERO, 9.0, BLACKHEAD_DOT)
		pimple.draw_circle(Vector2(-3, -3), 2.5, Color(1, 1, 1, 0.45))


## After a clean pop: the body falls in on itself, a small crater stays and fades.
func _draw_crater(pimple: Pimple, size: float) -> void:
	var t := pimple.mark_time()
	var r := base_radius(pimple, Pimple.State.RIPE) * size
	if t < SQUIRT_TIME and pimple.kind != Pimple.Kind.BLACKHEAD:
		_draw_squirt(pimple, t / SQUIRT_TIME, r)
	if t < COLLAPSE_TIME and pimple.kind != Pimple.Kind.BLACKHEAD:
		var left_size := 1.0 - t / COLLAPSE_TIME
		var body := r * magnify * (0.4 + 0.6 * left_size)
		pimple.draw_circle(Vector2.ZERO, body + 2.0, Color(OUTLINE, left_size))
		pimple.draw_circle(Vector2.ZERO, body, Color(_pop_color, left_size))
	var fade := clampf(1.0 - t / CLEAN_MARK_TIME, 0.0, 1.0)
	pimple.draw_circle(Vector2.ZERO, r * 0.75, Color(CRATER, 0.35 * fade))
	pimple.draw_circle(Vector2.ZERO, r * 0.5, Color(CRATER, 0.55 * fade), false, 3.0, true)
	pimple.draw_circle(Vector2(0, r * 0.06), r * 0.2, Color(CRATER.darkened(0.3), 0.7 * fade))


## The squirt: a thick creamy stream along a parabola that shoots out and thins.
func _draw_squirt(pimple: Pimple, t: float, r: float) -> void:
	var big := 1.6 if pimple.kind == Pimple.Kind.BOSS else 1.0
	var speed := _squirt * 900.0 * big
	var gravity := Vector2(0, 2600.0)
	var points := PackedVector2Array()
	var tail := clampf(t - 0.35, 0.0, 1.0)
	for i in 13:
		var s := lerpf(tail, t, i / 12.0) * SQUIRT_TIME
		points.append(speed * s + gravity * s * s * 0.5)
	var width := r * 0.7 * (1.0 - t) + 3.0
	pimple.draw_polyline(points, Color(OUTLINE, 0.5 * (1.0 - t)), width + 4.0, true)
	pimple.draw_polyline(points, Color(PUS, 1.0 - t * 0.6), width, true)
	pimple.draw_polyline(points, Color(RIPE_HEAD, 1.0 - t * 0.6), width * 0.5, true)
	pimple.draw_circle(points[-1], width * 0.8, Color(RIPE_HEAD, 1.0 - t * 0.5))


## After an irritated pop: a smeared red spot that fades.
func _draw_smear(pimple: Pimple) -> void:
	var balancing := pimple.balancing
	var fading := pimple.mark_time() - balancing.spot_time
	var alpha := 1.0
	if fading > 0.0:
		alpha = clampf(1.0 - fading / maxf(balancing.spot_fade_time, 0.001), 0.0, 1.0)
	var color := Color(SPOT_COLOR, SPOT_COLOR.a * alpha)
	_filled_ellipse(pimple, Vector2.ZERO, Vector2(20, 15), color)
	_filled_ellipse(pimple, Vector2(17, 7), Vector2(14, 8), Color(color, color.a * 0.7))
	_filled_ellipse(pimple, Vector2(30, 12), Vector2(8, 5), Color(color, color.a * 0.5))
	_filled_ellipse(pimple, Vector2(-11, 9), Vector2(9, 7), color)
	pimple.draw_circle(Vector2(-2, -1), 6.0, Color(SORE_CORE, 0.6 * alpha))


## A sore spot: raw, pulsing red, with a warning ring as wide as its touch area.
## It fades during its last seconds as it heals.
func _draw_sore(pimple: Pimple) -> void:
	var balancing := pimple.balancing
	var left_time := balancing.sore_spot_time - pimple.mark_time()
	var alpha := clampf(left_time / SORE_FADE, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_anim_time * 7.0)
	var reach := balancing.sore_spot_radius
	pimple.draw_circle(Vector2.ZERO, reach, Color(SORE_COLOR, (0.14 + 0.12 * pulse) * alpha))
	pimple.draw_circle(
		Vector2.ZERO, reach, Color(SORE_COLOR, (0.5 + 0.4 * pulse) * alpha), false, 4.0, true
	)
	var raw := Color(SORE_COLOR, 0.95 * alpha)
	pimple.draw_circle(Vector2.ZERO, 22.0, raw)
	pimple.draw_circle(Vector2(14, 7), 12.0, raw)
	pimple.draw_circle(Vector2(-12, 9), 10.0, raw)
	pimple.draw_circle(Vector2(2, 2), 11.0, Color(SORE_CORE, 0.9 * alpha))
	if pimple.state == Pimple.State.BURST:
		pimple.draw_circle(Vector2(8, -6), 7.0, Color(0.9, 0.75, 0.2, 0.8 * alpha))
	pimple.draw_circle(Vector2(-7, -8), 4.0, Color(1, 1, 1, 0.55 * alpha))
