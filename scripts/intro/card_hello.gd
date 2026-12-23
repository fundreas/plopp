extends IntroCard
## Card 1: he stands there, facing the viewer, and waves with one arm stretched up high
## (the arm swings from the shoulder, the hand a little more).

const FIGURE_SCALE := 0.29
## Where his soles stand (above the buttons).
const FEET_Y := 1090.0
## One swing to the side and back (seconds), and how far arm and hand swing (radians).
const WAVE_PERIOD := 1.1
const ARM_SWING := 0.2
const HAND_SWING := 0.38

var _figure := IntroFigure.new()


## The waving arm's angle from straight down (outwards positive), for the tests.
func arm_angle() -> float:
	return PI * 0.88 + sin(TAU * time / WAVE_PERIOD) * ARM_SWING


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
	var swing := sin(TAU * time / WAVE_PERIOD)
	_figure.set_arm(
		1, arm_angle(), -0.08 - swing * 0.08, -swing * HAND_SWING, IntroFigure.Hand.OPEN
	)
	_figure.set_arm(0, 0.16, -0.1, 0.0, IntroFigure.Hand.RELAXED)
	_figure.blink = blink_at(time)
	_figure.breath = sin(TAU * time / 3.2) * 6.0
	_figure.draw(self, area_transform() * Transform2D(0.0, Vector2(scale, scale), 0.0, top_left))
	draw_set_transform(area_offset())
	# Wave marks over the hand, on the side it swings to.
	var hand := top_left + _figure.wrist(1) * scale + Vector2(0, -30)
	for i in 3:
		var a := -2.3 + i * 0.42 + swing * 0.2
		var mark := Vector2(cos(a), sin(a))
		draw_line(hand + mark * 75.0, hand + mark * 102.0, IntroPaint.INK, 6.0, true)
