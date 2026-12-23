class_name IntroPimple
extends RefCounted
## The one pimple of the intro's story: a glossy rosy bump with a creamy head. It stays
## where it is and only breathes: it swells and shrinks a little, its cream grows and
## shrinks a moment later, and it blushes while swollen. Card 3 shows it huge, cards 4
## and 5 on his forehead. Its own drawing, not a `Pimple` of the game.

## Where it sits on his forehead and how big it is, in face image units.
const FACE_SPOT := Vector2(490, 392)
const FACE_RADIUS := 60.0
## One breath (seconds), how much the bump swells and how much the cream does.
const BREATH_PERIOD := 2.4
const SWELL := 0.07
const CREAM_SWELL := 0.2
## The cream follows the bump this much later (radians of the breath).
const CREAM_LAG := 0.9
const CALM_LIGHT := Color("fcc9bd")
const CALM := Color("f08a84")
const FLUSHED_LIGHT := Color("f9ab9c")
const FLUSHED := Color("e2575a")
const SHADE := Color("c23c48")
const RIM := Color("a8323f")
const CREAM_LIGHT := Color("fffef4")
const CREAM := Color("f9eab4")
const CREAM_RIM := Color("dcbb62")
const SEGMENTS := 48


## How swollen it is at `time`: -1 (small) to 1 (big).
static func swell_at(time: float) -> float:
	return sin(TAU * time / BREATH_PERIOD)


## The bump's radius at `time` for a pimple of `radius`.
static func radius_at(radius: float, time: float) -> float:
	return radius * (1.0 + SWELL * swell_at(time))


## The cream's radius at `time`.
static func cream_radius_at(radius: float, time: float) -> float:
	var breath := sin(TAU * time / BREATH_PERIOD - CREAM_LAG)
	return radius * 0.36 * (1.0 + CREAM_SWELL * breath)


## Paints it round `center`.
static func draw(canvas: CanvasItem, center: Vector2, radius: float, time: float) -> void:
	var flush := swell_at(time) * 0.5 + 0.5
	var r := radius_at(radius, time)
	# Warm, slightly reddened skin round it.
	IntroPaint.radial(
		canvas,
		center,
		IntroPaint.ellipse(center, r * 2.0, r * 1.85, 0.0, SEGMENTS),
		Color(0.93, 0.4, 0.4, lerpf(0.3, 0.5, flush)),
		Color(0.95, 0.5, 0.45, 0.0)
	)
	# It stands out of the skin: a soft shadow below.
	var shadow := center + Vector2(r * 0.06, r * 0.26)
	IntroPaint.radial(
		canvas,
		shadow,
		IntroPaint.ellipse(shadow, r * 1.12, r * 1.02, 0.0, SEGMENTS),
		Color(0.55, 0.15, 0.15, 0.4),
		Color(0.55, 0.15, 0.15, 0.0)
	)
	var dome := IntroPaint.ellipse(center, r, r * 0.94, 0.0, SEGMENTS)
	IntroPaint.radial(
		canvas,
		center + Vector2(-r * 0.22, -r * 0.3),
		dome,
		CALM_LIGHT.lerp(FLUSHED_LIGHT, flush),
		CALM.lerp(FLUSHED, flush)
	)
	# The underside in shade.
	var inside := PackedVector2Array()
	for point in dome:
		inside.append(center + (point - center) * 0.72 + Vector2(0, -r * 0.14))
	IntroPaint.band(canvas, inside, dome, Color(SHADE, 0.0), Color(SHADE, 0.6))
	IntroPaint.outline(canvas, dome, maxf(r * 0.035, 1.5), RIM)
	_draw_cream(canvas, center + Vector2(-r * 0.04, -r * 0.14), cream_radius_at(radius, time))
	# The gloss: a soft bow on the upper left and a small dot.
	var gloss := center + Vector2(-r * 0.5, -r * 0.48)
	canvas.draw_colored_polygon(
		IntroPaint.ellipse(gloss, r * 0.2, r * 0.085, -0.75, 16), Color(1, 1, 1, 0.8)
	)
	canvas.draw_circle(center + Vector2(-r * 0.68, -r * 0.2), r * 0.04, Color(1, 1, 1, 0.85))


## The creamy head with a warm glow round it.
static func _draw_cream(canvas: CanvasItem, at: Vector2, size: float) -> void:
	IntroPaint.radial(
		canvas,
		at,
		IntroPaint.ellipse(at, size * 1.7, size * 1.6, 0.0, 32),
		Color(1.0, 0.9, 0.7, 0.75),
		Color(1.0, 0.8, 0.6, 0.0)
	)
	var cream := IntroPaint.ellipse(at, size, size * 0.92, 0.0, 32)
	IntroPaint.radial(canvas, at + Vector2(-size * 0.25, -size * 0.3), cream, CREAM_LIGHT, CREAM)
	IntroPaint.outline(canvas, cream, maxf(size * 0.07, 1.0), CREAM_RIM)
	canvas.draw_circle(at + Vector2(-size * 0.3, -size * 0.34), size * 0.16, Color.WHITE)
