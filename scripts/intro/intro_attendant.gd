class_name IntroAttendant
extends RefCounted
## His girlfriend on card 2 (INTRO_PLAN.md section 2): blond hair in a bun, a flight
## attendant in the all red uniform (dress, scarf, tights, shoes), one hand on the handle
## of her trolley suitcase. Drawn in the same units and style as IntroFigure (a head
## about 600 units wide, outlines of 9); `draw()` paints her with the given transform.
## The trolley stands to her right; `HANDLE` is where her hand holds it.

const LINE := 9.0
const CENTER_X := 450.0
const SKIN := Color("f9d5be")
const BLOND := Color("f2cf6e")
const BLOND_DARK := Color("d6a543")
const BLOND_LIGHT := Color("fbe6a6")
const RED := Color("d71f2b")
const RED_DARK := Color("a8141f")
const RED_LIGHT := Color("ee5560")
const TIGHTS := Color("b8222c")
const LIPSTICK := Color("cf2335")
const IRIS := Color("6f8db0")
const TROLLEY := Color("3b404c")
const TROLLEY_LIGHT := Color("596071")
## Where her hand holds the trolley's handle, and where her feet stand.
const HANDLE := Vector2(1000, 1800)
const FOOT_Y := 2880.0
const SHOULDER_Y := 1230.0
## Her head is drawn this much larger than its units, its chin at CHIN (like his big
## comic head), on a short neck.
const HEAD_SCALE := 1.32
const CHIN := Vector2(450, 1080)

## 0 open eyes, 1 closed.
var blink: float = 0.0
var breath: float = 0.0


func draw(canvas: CanvasItem, place: Transform2D) -> void:
	canvas.draw_set_transform_matrix(place)
	_draw_trolley(canvas)
	_draw_legs(canvas)
	_draw_arm(canvas, -1.0, Vector2(CENTER_X - 330, 2000), false)
	canvas.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(0.0, -breath * 0.5)))
	_draw_dress(canvas)
	var head := Transform2D(
		0.0, Vector2(HEAD_SCALE, HEAD_SCALE), 0.0, CHIN - Vector2(450, 960) * HEAD_SCALE
	)
	canvas.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(0.0, -breath)) * head)
	_draw_head(canvas)
	canvas.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(0.0, -breath * 0.5)))
	_draw_scarf(canvas)
	canvas.draw_set_transform_matrix(place)
	_draw_arm(canvas, 1.0, HANDLE, true)


func _draw_trolley(canvas: CanvasItem) -> void:
	var left := HANDLE.x - 170.0
	var right := HANDLE.x + 170.0
	var top := 2020.0
	var bottom := 2760.0
	# The telescopic handle.
	for x: float in [left + 50.0, right - 50.0]:
		var rail := Rect2(Vector2(x - 14, HANDLE.y), Vector2(28, top - HANDLE.y + 20))
		canvas.draw_rect(rail.grow(LINE / 2.0), IntroPaint.INK)
		canvas.draw_rect(rail, Color("a9aeb8"))
	var grip := PackedVector2Array([Vector2(left + 30, HANDLE.y), Vector2(right - 30, HANDLE.y)])
	IntroPaint.tube(canvas, grip, 46.0, Color("2a2d35"), LINE)
	var case := StyleBoxFlat.new()
	case.bg_color = TROLLEY
	case.border_color = IntroPaint.INK
	case.set_border_width_all(int(LINE))
	case.set_corner_radius_all(50)
	case.anti_aliasing = true
	canvas.draw_style_box(case, Rect2(left, top, right - left, bottom - top))
	for i in 3:
		var x := left + 85.0 + i * 85.0
		canvas.draw_line(Vector2(x, top + 50), Vector2(x, bottom - 50), TROLLEY_LIGHT, 14.0, true)
	var corner := Rect2(Vector2(left + 110, top - 26), Vector2(120, 34))
	canvas.draw_rect(corner.grow(LINE / 2.0), IntroPaint.INK)
	canvas.draw_rect(corner, Color("2a2d35"))
	for x: float in [left + 60.0, right - 60.0]:
		IntroPaint.disc(canvas, Vector2(x, bottom + 40), 42.0, Color("2a2d35"), LINE)
		canvas.draw_circle(Vector2(x, bottom + 40), 12.0, Color("a9aeb8"))
	# A luggage tag in red and white.
	var tag := Rect2(Vector2(right - 120, top + 120), Vector2(70, 110))
	canvas.draw_rect(tag.grow(LINE / 2.0), IntroPaint.INK)
	canvas.draw_rect(tag, IntroPaint.WHITE)
	canvas.draw_rect(Rect2(tag.position, Vector2(tag.size.x, 32)), RED)
	canvas.draw_line(
		Vector2(right - 85, top + 120), Vector2(right - 85, top + 60), IntroPaint.INK, 6.0
	)


func _draw_legs(canvas: CanvasItem) -> void:
	for side: float in [-1.0, 1.0]:
		var hip := Vector2(CENTER_X + side * 110, 2300)
		var ankle := Vector2(CENTER_X + side * 120, FOOT_Y - 70)
		var leg := PackedVector2Array(
			[
				hip + Vector2(-80, 0),
				hip + Vector2(80, 0),
				ankle + Vector2(42, -300),
				ankle + Vector2(32, 0),
				ankle + Vector2(-32, 0),
				ankle + Vector2(-46, -300),
			]
		)
		IntroPaint.shape(canvas, IntroPaint.smooth(leg, true, 4), TIGHTS, LINE)
		# The pump: a pointed toe and a heel.
		var shoe := PackedVector2Array(
			[
				ankle + Vector2(-side * 60, 10),
				ankle + Vector2(-side * 40, -30),
				ankle + Vector2(side * 40, -30),
				ankle + Vector2(side * 140, 40),
				ankle + Vector2(side * 150, 75),
				ankle + Vector2(-side * 20, 75),
				ankle + Vector2(-side * 50, 110),
				ankle + Vector2(-side * 70, 110),
			]
		)
		IntroPaint.shape(canvas, shoe, RED, LINE)
		canvas.draw_line(
			ankle + Vector2(-side * 30, -10), ankle + Vector2(side * 60, 10), RED_LIGHT, 8.0, true
		)


func _draw_dress(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var dress := PackedVector2Array(
		[
			Vector2(cx - 300, 1300),
			Vector2(cx - 220, 1190),
			Vector2(cx - 90, 1160),
			Vector2(cx, 1230),
			Vector2(cx + 90, 1160),
			Vector2(cx + 220, 1190),
			Vector2(cx + 300, 1300),
			Vector2(cx + 255, 1600),
			Vector2(cx + 205, 1820),
			Vector2(cx + 275, 2100),
			Vector2(cx + 320, 2420),
			Vector2(cx, 2440),
			Vector2(cx - 320, 2420),
			Vector2(cx - 275, 2100),
			Vector2(cx - 205, 1820),
			Vector2(cx - 255, 1600),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(dress, true, 5), RED, LINE)
	# A thin belt, the seams and a row of buttons.
	var belt := IntroPaint.bezier(
		Vector2(cx - 210, 1815),
		Vector2(cx - 80, 1830),
		Vector2(cx + 80, 1830),
		Vector2(cx + 210, 1815),
		10
	)
	canvas.draw_polyline(belt, IntroPaint.INK, 46.0, true)
	canvas.draw_polyline(belt, RED_DARK, 30.0, true)
	for side: float in [-1.0, 1.0]:
		canvas.draw_polyline(
			IntroPaint.bezier(
				Vector2(cx + side * 140, 1300),
				Vector2(cx + side * 120, 1500),
				Vector2(cx + side * 110, 1700),
				Vector2(cx + side * 115, 1800),
				8
			),
			RED_DARK,
			7.0,
			true
		)
		canvas.draw_polyline(
			IntroPaint.bezier(
				Vector2(cx + side * 120, 1850),
				Vector2(cx + side * 140, 2050),
				Vector2(cx + side * 160, 2250),
				Vector2(cx + side * 175, 2420),
				8
			),
			RED_DARK,
			7.0,
			true
		)
	for i in 3:
		IntroPaint.disc(canvas, Vector2(cx, 1430 + i * 130), 16.0, RED_DARK, 6.0)


func _draw_arm(canvas: CanvasItem, side: float, hand_at: Vector2, grip: bool) -> void:
	var shoulder := Vector2(CENTER_X + side * 250, SHOULDER_Y + 70)
	var elbow := shoulder.lerp(hand_at, 0.5) + Vector2(side * 70, 20)
	IntroPaint.tube(canvas, PackedVector2Array([shoulder, elbow, hand_at]), 105.0, RED, LINE)
	var forearm := (hand_at - elbow).normalized()
	var across := forearm.orthogonal() * 50.0
	var cuff := hand_at - forearm * 40.0
	canvas.draw_line(cuff - across, cuff + across, RED_DARK, 12.0, true)
	var palm := hand_at + forearm * 30.0
	if grip:
		# Fingers wrapped round the handle bar.
		palm = hand_at + Vector2(0, -6)
	IntroPaint.disc(canvas, palm, 50.0, SKIN, LINE)
	if grip:
		for i in 3:
			var x := palm.x - 30.0 + i * 30.0
			canvas.draw_line(
				Vector2(x, palm.y + 8), Vector2(x + 4, palm.y + 40), IntroPaint.INK, 6.0, true
			)
	else:
		canvas.draw_line(
			palm + forearm.orthogonal() * -side * 24.0,
			palm + forearm * 36.0 + forearm.orthogonal() * -side * 30.0,
			IntroPaint.INK,
			6.0,
			true
		)


func _draw_head(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	# The bun at the back of the head, then the hair round the face.
	IntroPaint.disc(canvas, Vector2(cx + 40, 170), 150.0, BLOND, LINE)
	canvas.draw_arc(Vector2(cx + 40, 170), 90.0, PI * 1.1, PI * 1.9, 12, BLOND_DARK, 9.0, true)
	canvas.draw_arc(Vector2(cx + 40, 170), 40.0, PI * 0.1, PI * 0.9, 10, BLOND_DARK, 9.0, true)
	var back := PackedVector2Array(
		[
			Vector2(cx - 330, 720),
			Vector2(cx - 340, 470),
			Vector2(cx - 240, 280),
			Vector2(cx, 220),
			Vector2(cx + 240, 280),
			Vector2(cx + 340, 470),
			Vector2(cx + 330, 720),
			Vector2(cx + 250, 800),
			Vector2(cx - 250, 800),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(back, true, 6), BLOND_DARK, LINE)
	# Neck and face.
	var neck := Rect2(Vector2(cx - 62, 880), Vector2(124, 200))
	canvas.draw_rect(neck.grow(LINE / 2.0), IntroPaint.INK)
	canvas.draw_rect(neck, SKIN.darkened(0.06))
	var face := PackedVector2Array(
		[
			Vector2(cx - 285, 560),
			Vector2(cx - 270, 410),
			Vector2(cx - 170, 310),
			Vector2(cx, 280),
			Vector2(cx + 170, 310),
			Vector2(cx + 270, 410),
			Vector2(cx + 285, 560),
			Vector2(cx + 250, 760),
			Vector2(cx + 150, 900),
			Vector2(cx, 960),
			Vector2(cx - 150, 900),
			Vector2(cx - 250, 760),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(face, true, 6), SKIN, LINE)
	# Pearl earrings.
	for side: float in [-1.0, 1.0]:
		IntroPaint.disc(canvas, Vector2(cx + side * 285, 690), 20.0, IntroPaint.WHITE, 6.0)
	_draw_features(canvas)
	# The swept fringe from a side parting, over the forehead.
	var fringe := PackedVector2Array(
		[
			Vector2(cx + 110, 255),
			Vector2(cx + 260, 300),
			Vector2(cx + 320, 430),
			Vector2(cx + 300, 560),
			Vector2(cx + 250, 420),
			Vector2(cx + 120, 350),
			Vector2(cx - 60, 380),
			Vector2(cx - 220, 470),
			Vector2(cx - 300, 560),
			Vector2(cx - 320, 420),
			Vector2(cx - 230, 290),
			Vector2(cx - 60, 240),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(fringe, true, 6), BLOND, LINE)
	for strand: Array in [
		[
			Vector2(cx + 100, 270),
			Vector2(cx - 40, 300),
			Vector2(cx - 180, 360),
			Vector2(cx - 270, 450)
		],
		[
			Vector2(cx + 140, 290),
			Vector2(cx + 230, 330),
			Vector2(cx + 270, 380),
			Vector2(cx + 290, 470)
		],
	]:
		canvas.draw_polyline(
			IntroPaint.bezier(strand[0], strand[1], strand[2], strand[3], 10), BLOND_DARK, 7.0, true
		)
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx + 60, 260),
			Vector2(cx - 60, 280),
			Vector2(cx - 170, 320),
			Vector2(cx - 240, 380),
			10
		),
		BLOND_LIGHT,
		9.0,
		true
	)


func _draw_features(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(cx + side * 120, 590)
		# Brows, a little arched.
		canvas.draw_polyline(
			IntroPaint.bezier(
				eye + Vector2(-side * 70, -60),
				eye + Vector2(-side * 30, -92),
				eye + Vector2(side * 30, -92),
				eye + Vector2(side * 75, -66),
				8
			),
			BLOND_DARK.darkened(0.15),
			12.0,
			true
		)
		canvas.draw_colored_polygon(
			IntroPaint.ellipse(eye + Vector2(side * 40, 125), 60.0, 34.0),
			Color(1.0, 0.55, 0.6, 0.35)
		)
		if blink > 0.5:
			canvas.draw_polyline(
				IntroPaint.bezier(
					eye + Vector2(-58, 0),
					eye + Vector2(-25, 22),
					eye + Vector2(25, 22),
					eye + Vector2(58, 0),
					8
				),
				IntroPaint.INK,
				9.0,
				true
			)
			continue
		var white := IntroPaint.ellipse(eye, 60.0, 40.0)
		IntroPaint.shape(canvas, white, IntroPaint.WHITE, 0.0)
		canvas.draw_circle(eye + Vector2(0, 2), 30.0, IRIS)
		canvas.draw_circle(eye + Vector2(0, 2), 14.0, Color("1d2832"))
		canvas.draw_circle(eye + Vector2(11, -9), 8.0, Color.WHITE)
		# The upper lid with lashes at the outer corner.
		var lid := IntroPaint.bezier(
			eye + Vector2(-62, 6),
			eye + Vector2(-30, -48),
			eye + Vector2(30, -48),
			eye + Vector2(62, 6),
			10
		)
		canvas.draw_polyline(lid, IntroPaint.INK, 11.0, true)
		var corner := eye + Vector2(side * 60, 0)
		for i in 2:
			canvas.draw_line(
				corner + Vector2(-side * 8, -10 - i * 16),
				corner + Vector2(side * (26 - i * 4), -26 - i * 22),
				IntroPaint.INK,
				7.0,
				true
			)
	# Nose and the red lips with a smile.
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx + 8, 640),
			Vector2(cx + 30, 700),
			Vector2(cx + 30, 735),
			Vector2(cx - 10, 745),
			8
		),
		IntroPaint.INK,
		7.0,
		true
	)
	var upper := IntroPaint.bezier(
		Vector2(cx - 95, 820),
		Vector2(cx - 40, 790),
		Vector2(cx + 40, 790),
		Vector2(cx + 95, 820),
		10
	)
	var lower := IntroPaint.bezier(
		Vector2(cx + 95, 820),
		Vector2(cx + 60, 880),
		Vector2(cx - 60, 880),
		Vector2(cx - 95, 820),
		10
	)
	var lips := upper.duplicate()
	lips.append_array(lower)
	IntroPaint.shape(canvas, lips, LIPSTICK, 7.0)
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx - 95, 820),
			Vector2(cx - 40, 836),
			Vector2(cx + 40, 836),
			Vector2(cx + 95, 820),
			10
		),
		IntroPaint.INK,
		7.0,
		true
	)
	canvas.draw_line(Vector2(cx - 30, 852), Vector2(cx + 20, 852), Color(1, 1, 1, 0.45), 8.0, true)


## The red scarf, knotted at the side of the neck.
func _draw_scarf(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var band := IntroPaint.bezier(
		Vector2(cx - 150, 1170),
		Vector2(cx - 80, 1240),
		Vector2(cx + 80, 1240),
		Vector2(cx + 150, 1170),
		12
	)
	IntroPaint.tube(canvas, band, 70.0, RED_LIGHT.lerp(RED, 0.5), LINE)
	var knot := Vector2(cx + 120, 1235)
	for tail: PackedVector2Array in [
		PackedVector2Array(
			[knot, knot + Vector2(40, 80), knot + Vector2(110, 200), knot + Vector2(40, 210)]
		),
		PackedVector2Array(
			[knot, knot + Vector2(-10, 90), knot + Vector2(-40, 210), knot + Vector2(-90, 190)]
		),
	]:
		IntroPaint.shape(canvas, tail, RED_LIGHT.lerp(RED, 0.3), LINE)
	IntroPaint.disc(canvas, knot, 42.0, RED_LIGHT.lerp(RED, 0.5), LINE)
	canvas.draw_line(knot + Vector2(-18, -10), knot + Vector2(14, 18), RED_DARK, 7.0, true)
