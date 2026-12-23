extends IntroCard
## Card 4: he sits at a laptop in nerd glasses with a very wide grin, programming this
## game. He hammers on the keyboard: both hands hit the keys hard and fast, out of step
## with each other, and the laptop shakes a little with every hit.

const FIGURE_SCALE := 0.38
## Where the figure's units start in the base area (hair top near y 170).
const FIGURE_AT := Vector2(360.0 - IntroPaint.FACE_CENTER_X * 0.38, 120.0)
## Hits per second of each hand (not in step), and how high a hand lifts (figure units).
const HIT_RATES: Array[float] = [5.3, 6.9]
const LIFT := 260.0
## The keyboard's top edge and the lid's (figure units): the lid hides the deck's front.
const DECK_Y := 1780.0
const LID_TOP := 1910.0
const DESK_Y := 2370.0
## How far the laptop jumps at a hit (figure units).
const SHAKE := 14.0

var _figure := IntroFigure.new()


func _init() -> void:
	super._init()
	_figure.glasses = true
	_figure.grin = true
	_figure.pimple = true
	_figure.legs = false


## How high hand `arm` is lifted right now, 0 (on the keys) to 1. The fall is the fast
## part: |sin| has a sharp corner at the bottom, the hit.
func hand_lift(arm: int) -> float:
	return pow(absf(sin(PI * time * HIT_RATES[arm] + arm * 1.3)), 0.7)


## How much the laptop is jolted right now (0 to 1): strong right at a hit.
func jolt() -> float:
	return maxf(pow(1.0 - hand_lift(0), 6.0), pow(1.0 - hand_lift(1), 6.0))


func _draw_background(rect: Rect2) -> void:
	IntroPaint.gradient(self, rect, Color("2b3a5c"), Color("3d4f74"))
	# A window with the night outside, a shelf, the lamp's light.
	var window := Rect2(470, 110, 210, 260)
	draw_rect(window.grow(14.0), Color("6a5640"))
	draw_rect(window, Color("16213a"))
	for star: Vector2 in [
		Vector2(510, 150),
		Vector2(600, 190),
		Vector2(650, 140),
		Vector2(540, 290),
		Vector2(630, 320)
	]:
		var twinkle := 0.6 + 0.4 * sin(time * 2.0 + star.x)
		draw_circle(star, 3.0, Color(1, 1, 0.85, twinkle))
	draw_circle(Vector2(520, 230), 26.0, Color("f4efd2"))
	draw_line(Vector2(575, 110), Vector2(575, 370), Color("6a5640"), 10.0)
	draw_line(Vector2(470, 240), Vector2(680, 240), Color("6a5640"), 10.0)
	draw_rect(Rect2(30, 300, 200, 18), Color("6a5640"))
	var book_colors: Array[Color] = [
		Color("c94a3f"), Color("e0b23f"), Color("4f8a5b"), Color("5b6fc0"), Color("d07a3a")
	]
	for i in 5:
		draw_rect(
			Rect2(46 + i * 30, 300 - 90 + (i % 2) * 14, 24, 90 - (i % 2) * 14), book_colors[i]
		)
	var floor_y := FIGURE_AT.y + 2560.0 * FIGURE_SCALE
	draw_rect(Rect2(rect.position.x, floor_y, rect.size.x, rect.end.y - floor_y), Color("2a2230"))


func _draw_picture() -> void:
	var place := (
		area_transform() * Transform2D(0.0, Vector2(FIGURE_SCALE, FIGURE_SCALE), 0.0, FIGURE_AT)
	)
	var cx := IntroPaint.FACE_CENTER_X
	var shake := Vector2(sin(time * 53.0) * 0.4, 1.0) * jolt() * SHAKE
	for arm in 2:
		var side := IntroFigure.side_of(arm)
		var lift := hand_lift(arm)
		var target := Vector2(cx + side * 190.0, DECK_Y + 40.0 - lift * LIFT) + shake
		var elbow := Vector2(cx + side * 450.0, 1760.0 - lift * LIFT * 0.4)
		_figure.pose(
			arm, elbow, target, Vector2(-side * 0.2, 1.0).normalized(), IntroFigure.Hand.TYPING
		)
	_figure.blink = blink_at(time, 4.1)
	_figure.pimple_time = time
	_figure.breath = sin(TAU * time / 3.0) * 5.0
	# Body and head first, then the keyboard's visible part, the arms, the lid.
	_figure.draw_without_arms(self, place)
	draw_set_transform_matrix(place * Transform2D(0.0, shake))
	_draw_deck()
	_figure.draw_arms(self, place)
	draw_set_transform_matrix(place)
	_draw_desk()
	draw_set_transform_matrix(place * Transform2D(0.0, shake))
	_draw_lid()
	draw_set_transform_matrix(place)
	_draw_hits()
	draw_set_transform(area_offset())


## The far edge of the keyboard, seen over the lid.
func _draw_deck() -> void:
	var cx := IntroPaint.FACE_CENTER_X
	var deck := PackedVector2Array(
		[
			Vector2(cx - 470, DECK_Y),
			Vector2(cx + 470, DECK_Y),
			Vector2(cx + 520, LID_TOP + 60),
			Vector2(cx - 520, LID_TOP + 60)
		]
	)
	IntroPaint.shape(self, deck, Color("c9ced6"), IntroFigure.LINE)
	for row in 2:
		var y := DECK_Y + 30.0 + row * 50.0
		var half := 420.0 + row * 20.0
		var count := 12
		for i in count:
			var x := cx - half + i * (2.0 * half / count)
			draw_rect(
				Rect2(Vector2(x + 6, y), Vector2(2.0 * half / count - 14, 34)), Color("3b404c")
			)


func _draw_lid() -> void:
	var cx := IntroPaint.FACE_CENTER_X
	var lid := PackedVector2Array(
		[
			Vector2(cx - 560, LID_TOP),
			Vector2(cx + 560, LID_TOP),
			Vector2(cx + 590, DESK_Y),
			Vector2(cx - 590, DESK_Y)
		]
	)
	# The screen's light spilling over the top edge.
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(cx - 600, LID_TOP - 40),
				Vector2(cx + 600, LID_TOP - 40),
				Vector2(cx + 560, LID_TOP),
				Vector2(cx - 560, LID_TOP)
			]
		),
		Color(0.7, 0.9, 1.0, 0.35)
	)
	IntroPaint.shape(self, lid, Color("a9b0bc"), IntroFigure.LINE)
	draw_line(
		Vector2(cx - 530, LID_TOP + 30),
		Vector2(cx + 530, LID_TOP + 30),
		Color("c9ced6"),
		12.0,
		true
	)
	# Stickers: a ripe pimple and a round one.
	IntroPaint.disc(self, Vector2(cx - 220, 2150), 85.0, Color("f2c09a"), 8.0)
	IntroPaint.disc(self, Vector2(cx - 220, 2150), 44.0, Color("e2403c"), 6.0)
	draw_circle(Vector2(cx - 226, 2142), 18.0, Color("fff1a0"))
	IntroPaint.disc(self, Vector2(cx + 230, 2100), 62.0, Color("3a82dc"), 8.0)
	draw_arc(Vector2(cx + 230, 2100), 30.0, PI * 0.15, PI * 0.85, 10, Color.WHITE, 10.0, true)
	draw_circle(Vector2(cx + 214, 2086), 8.0, Color.WHITE)
	draw_circle(Vector2(cx + 246, 2086), 8.0, Color.WHITE)


func _draw_desk() -> void:
	var desk := Rect2(Vector2(-900, DESK_Y - 20), Vector2(2700, 140))
	draw_rect(desk, Color("b07a4a"))
	draw_rect(Rect2(Vector2(-900, DESK_Y + 120), Vector2(2700, 70)), Color("7e5532"))
	draw_line(
		Vector2(-900, DESK_Y + 120), Vector2(1800, DESK_Y + 120), IntroPaint.INK, IntroFigure.LINE
	)
	draw_line(
		Vector2(-900, DESK_Y + 190), Vector2(1800, DESK_Y + 190), IntroPaint.INK, IntroFigure.LINE
	)
	# A mug of coffee beside the laptop, steaming.
	var mug := Rect2(Vector2(1110, DESK_Y - 260), Vector2(170, 230))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("e9e1d3")
	box.border_color = IntroPaint.INK
	box.set_border_width_all(int(IntroFigure.LINE))
	box.set_corner_radius_all(26)
	box.anti_aliasing = true
	draw_arc(Vector2(1290, DESK_Y - 150), 52.0, -PI / 2.0, PI / 2.0, 12, IntroPaint.INK, 34.0, true)
	draw_arc(
		Vector2(1290, DESK_Y - 150), 52.0, -PI / 2.0, PI / 2.0, 12, Color("e9e1d3"), 16.0, true
	)
	draw_style_box(box, mug)
	draw_rect(Rect2(Vector2(1110, DESK_Y - 190), Vector2(170, 40)), Color("e2403c"))
	for i in 2:
		var x := 1160.0 + i * 70.0
		var sway := sin(time * 1.6 + i) * 18.0
		draw_polyline(
			IntroPaint.bezier(
				Vector2(x, DESK_Y - 290),
				Vector2(x + sway, DESK_Y - 360),
				Vector2(x - sway, DESK_Y - 420),
				Vector2(x + sway * 0.5, DESK_Y - 490),
				10
			),
			Color(1, 1, 1, 0.45),
			12.0,
			true
		)


## Short strokes round a hand that just hit the keys.
func _draw_hits() -> void:
	for arm in 2:
		var strength := pow(1.0 - hand_lift(arm), 3.0)
		if strength < 0.25:
			continue
		var side := IntroFigure.side_of(arm)
		var at := _figure.wrist(arm) + Vector2(side * 40.0, 90.0)
		for a: float in [0.35, 0.8, 1.25]:
			var direction := Vector2(side * cos(a), -sin(a))
			var from := at + direction * 120.0
			draw_line(from, from + direction * 70.0, Color(1, 1, 1, strength), 12.0, true)
