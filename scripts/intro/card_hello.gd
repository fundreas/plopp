extends IntroCard
## Card 1: he stands there, facing the viewer, and waves with one arm up high: the
## upper arm stays raised and only sways a little, the forearm swings from the elbow
## like a wiper, the open hand follows a moment later, and his head tilts along.

const FIGURE_SCALE := 0.29
## Where his soles stand (above the buttons).
const FEET_Y := 1090.0
## One swing to the side and back (seconds).
const WAVE_PERIOD := 0.95
## The raised upper arm (radians from straight down, outwards) and how far it sways.
const UPPER_ARM := 2.2
const UPPER_SWAY := 0.06
## The forearm points up and a little outwards, and swings this far to each side.
const FOREARM := 3.08
const FOREARM_SWING := 0.4
## The hand swings a bit further and this much later (radians of the wave).
const HAND_SWING := 0.3
const HAND_LAG := 0.7

var _figure := IntroFigure.new()


## The waving forearm's angle from straight down (outwards positive; PI is straight up).
func arm_angle() -> float:
	return FOREARM + _swing(0.0) * FOREARM_SWING


## The wave at `time`, `lag` radians behind: -1 (hand outwards) to 1 (inwards), eased
## at both ends like a real wrist.
func _swing(lag: float) -> float:
	var s := sin(TAU * time / WAVE_PERIOD - lag)
	return s * (1.5 - 0.5 * s * s)


func _draw_background(rect: Rect2) -> void:
	IntroPaint.gradient(self, rect, Color("bfe3f5"), Color("fdf1d8"))
	# Soft rays behind him.
	var center := Vector2(360, 520)
	for i in 12:
		var a := TAU * i / 12.0 + time * 0.05
		var ray := PackedVector2Array(
			[
				center,
				center + Vector2(cos(a - 0.12), sin(a - 0.12)) * 1400.0,
				center + Vector2(cos(a + 0.12), sin(a + 0.12)) * 1400.0,
			]
		)
		draw_colored_polygon(ray, Color(1, 1, 1, 0.22))
	var floor_top := FEET_Y - 70.0
	draw_rect(
		Rect2(rect.position.x, floor_top, rect.size.x, rect.end.y - floor_top), Color("e6d3b0")
	)
	draw_line(
		Vector2(rect.position.x, floor_top), Vector2(rect.end.x, floor_top), Color("cdb48c"), 6.0
	)


func _draw_picture() -> void:
	var scale := FIGURE_SCALE
	var top_left := Vector2(
		360.0 - IntroPaint.FACE_CENTER_X * scale, FEET_Y - IntroFigure.FOOT_Y * scale
	)
	draw_colored_polygon(
		IntroPaint.ellipse(Vector2(360, FEET_Y), 180.0, 24.0), Color(0.3, 0.2, 0.1, 0.18)
	)
	var swing := _swing(0.0)
	var upper := UPPER_ARM + swing * UPPER_SWAY
	_figure.set_arm(
		1, upper, arm_angle() - upper, _swing(HAND_LAG) * HAND_SWING, IntroFigure.Hand.OPEN
	)
	_figure.set_arm(0, 0.16, -0.1, 0.0, IntroFigure.Hand.RELAXED)
	_figure.blink = blink_at(time)
	_figure.breath = sin(TAU * time / 3.2) * 6.0
	_figure.draw(self, area_transform() * Transform2D(0.0, Vector2(scale, scale), 0.0, top_left))
	draw_set_transform(area_offset())
	# Wave marks over the hand, on the side it swings to.
	var hand := top_left + _figure.wrist(1) * scale + Vector2(0, -34)
	for side: float in [-1.0, 1.0]:
		# Two small bows on the side the hand just left.
		var strength := clampf(-side * swing, 0.0, 1.0)
		for i in 2:
			var radius := 70.0 + i * 20.0
			var middle := -PI / 2.0 + side * 0.95
			draw_arc(
				hand,
				radius,
				middle - 0.28,
				middle + 0.28,
				8,
				Color(IntroPaint.INK, strength * 0.8),
				5.0,
				true
			)
