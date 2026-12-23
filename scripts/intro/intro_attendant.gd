class_name IntroAttendant
extends RefCounted
## His girlfriend on card 2 (INTRO_PLAN.md section 2): straight blond hair down to the
## shoulders with a side parting, a round friendly face with a big smile, and the all red
## uniform of a flight attendant (open blazer with lapels over a waistcoat with a golden
## zip, pencil skirt, tights, pumps, a scarf knotted at the side of the neck, a name
## tag), one hand on the handle of her trolley suitcase. Drawn in the same units and
## style as IntroFigure (outlines of 9); `draw()` paints her with the given transform.
## The trolley stands to her right; `HANDLE` is where her hand holds it.

const LINE := 9.0
const CENTER_X := 450.0
const SKIN := Color("fad9c6")
const BLOND := Color("efd595")
const BLOND_DARK := Color("c9a763")
const BLOND_ROOT := Color("b39258")
const BLOND_LIGHT := Color("fbedc2")
const RED := Color("d81e2c")
const RED_DARK := Color("a5131f")
const RED_LIGHT := Color("ea4753")
const SKIRT := Color("cf1b29")
const TIGHTS := Color("c4202c")
const GOLD := Color("e8c25a")
const LIPS := Color("e2858a")
const IRIS := Color("7f9db8")
const TROLLEY := Color("3b404c")
const TROLLEY_LIGHT := Color("596071")
## Where her hand holds the trolley's handle, and where her feet stand.
const HANDLE := Vector2(1000, 1800)
const FOOT_Y := 2880.0
const SHOULDER_Y := 1230.0
## Her head is drawn this much larger than its units, its chin at CHIN (like his big
## comic head), on a short neck.
const HEAD_SCALE := 1.2
const CHIN := Vector2(450, 1090)

## 0 open eyes, 1 closed.
var blink: float = 0.0
var breath: float = 0.0


func draw(canvas: CanvasItem, place: Transform2D) -> void:
	var body := place * Transform2D(0.0, Vector2(0.0, -breath * 0.5))
	canvas.draw_set_transform_matrix(place)
	_draw_trolley(canvas)
	_draw_legs(canvas)
	canvas.draw_set_transform_matrix(body)
	_draw_skirt(canvas)
	_draw_arm(canvas, -1.0, Vector2(CENTER_X - 345, 1990), false)
	canvas.draw_set_transform_matrix(place)
	_draw_arm(canvas, 1.0, HANDLE, true)
	canvas.draw_set_transform_matrix(body)
	_draw_jacket(canvas)
	var head := Transform2D(
		0.0, Vector2(HEAD_SCALE, HEAD_SCALE), 0.0, CHIN - Vector2(450, 960) * HEAD_SCALE
	)
	var head_place := place * Transform2D(0.0, Vector2(0.0, -breath)) * head
	canvas.draw_set_transform_matrix(head_place)
	_draw_back_hair(canvas)
	_draw_neck(canvas)
	canvas.draw_set_transform_matrix(body)
	_draw_scarf(canvas)
	canvas.draw_set_transform_matrix(head_place)
	_draw_head(canvas)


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
		var hip := Vector2(CENTER_X + side * 105, 2300)
		var ankle := Vector2(CENTER_X + side * 95, FOOT_Y - 70)
		var leg := PackedVector2Array(
			[
				hip + Vector2(-80, 0),
				hip + Vector2(80, 0),
				ankle + Vector2(46, -300),
				ankle + Vector2(32, 0),
				ankle + Vector2(-32, 0),
				ankle + Vector2(-50, -300),
			]
		)
		IntroPaint.shape(canvas, IntroPaint.smooth(leg, true, 4), TIGHTS, LINE)
		# The pump seen from the front: a round toe, turned out a little, a low heel.
		var shoe := PackedVector2Array(
			[
				ankle + Vector2(-side * 52, -6),
				ankle + Vector2(-side * 30, -34),
				ankle + Vector2(side * 44, -34),
				ankle + Vector2(side * 96, 30),
				ankle + Vector2(side * 104, 84),
				ankle + Vector2(side * 40, 104),
				ankle + Vector2(-side * 40, 98),
				ankle + Vector2(-side * 62, 50),
			]
		)
		IntroPaint.shape(canvas, IntroPaint.smooth(shoe, true, 5), RED_DARK.lerp(RED, 0.5), LINE)
		# The foot in tights shows in the pump's low cut.
		canvas.draw_colored_polygon(
			IntroPaint.ellipse(ankle + Vector2(side * 10, -6), 44.0, 34.0), TIGHTS
		)
		canvas.draw_arc(
			ankle + Vector2(side * 10, -6), 44.0, 0.15, PI - 0.15, 10, IntroPaint.INK, 7.0, true
		)
		canvas.draw_line(
			ankle + Vector2(side * 50, 56), ankle + Vector2(side * 84, 62), RED_LIGHT, 9.0, true
		)


## The pencil skirt down to the knees.
func _draw_skirt(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var skirt := PackedVector2Array(
		[
			Vector2(cx - 225, 1800),
			Vector2(cx + 225, 1800),
			Vector2(cx + 255, 2050),
			Vector2(cx + 225, 2440),
			Vector2(cx - 225, 2440),
			Vector2(cx - 255, 2050),
		]
	)
	IntroPaint.shape(canvas, skirt, SKIRT, LINE)
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx + 60, 2060),
			Vector2(cx + 66, 2200),
			Vector2(cx + 62, 2330),
			Vector2(cx + 58, 2440),
			8
		),
		RED_DARK,
		7.0,
		true
	)


## Waistcoat with the golden zip, the top under it, and the open blazer with lapels.
func _draw_jacket(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var vest := PackedVector2Array(
		[
			Vector2(cx - 215, 1240),
			Vector2(cx + 215, 1240),
			Vector2(cx + 235, 1600),
			Vector2(cx + 215, 1905),
			Vector2(cx, 1925),
			Vector2(cx - 215, 1905),
			Vector2(cx - 235, 1600),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(vest, true, 4), RED, LINE)
	# The round neckline of the top and the bare neck above it.
	var top := IntroPaint.bezier(
		Vector2(cx - 150, 1200),
		Vector2(cx - 110, 1420),
		Vector2(cx + 110, 1420),
		Vector2(cx + 150, 1200),
		14
	)
	canvas.draw_colored_polygon(top, RED_LIGHT.lerp(RED, 0.55))
	var skin := IntroPaint.bezier(
		Vector2(cx - 115, 1190),
		Vector2(cx - 85, 1335),
		Vector2(cx + 85, 1335),
		Vector2(cx + 115, 1190),
		14
	)
	canvas.draw_colored_polygon(skin, SKIN.darkened(0.05))
	canvas.draw_polyline(skin, IntroPaint.INK, 7.0, true)
	# The waistcoat's V and its zip.
	canvas.draw_polyline(
		PackedVector2Array([Vector2(cx - 150, 1250), Vector2(cx, 1470), Vector2(cx + 150, 1250)]),
		IntroPaint.INK,
		7.0,
		true
	)
	canvas.draw_line(Vector2(cx, 1470), Vector2(cx, 1915), IntroPaint.INK, 22.0, true)
	canvas.draw_line(Vector2(cx, 1474), Vector2(cx, 1911), GOLD, 11.0, true)
	IntroPaint.disc(canvas, Vector2(cx, 1478), 15.0, GOLD, 6.0)
	for side: float in [-1.0, 1.0]:
		# One front of the open blazer, from the shoulder down over the hip.
		var front := PackedVector2Array(
			[
				Vector2(cx + side * 150, 1195),
				Vector2(cx + side * 285, 1235),
				Vector2(cx + side * 335, 1330),
				Vector2(cx + side * 300, 1640),
				Vector2(cx + side * 318, 2030),
				Vector2(cx + side * 150, 2050),
				Vector2(cx + side * 132, 1700),
				Vector2(cx + side * 120, 1480),
			]
		)
		IntroPaint.shape(canvas, front, RED, LINE)
		var lapel := PackedVector2Array(
			[
				Vector2(cx + side * 150, 1195),
				Vector2(cx + side * 250, 1290),
				Vector2(cx + side * 222, 1345),
				Vector2(cx + side * 258, 1372),
				Vector2(cx + side * 122, 1640),
				Vector2(cx + side * 118, 1470),
			]
		)
		IntroPaint.shape(canvas, lapel, RED_LIGHT.lerp(RED, 0.45), 7.0)
		for i in 2:
			IntroPaint.disc(canvas, Vector2(cx + side * 165, 1760 + i * 120), 13.0, RED_DARK, 5.0)
	# The name tag on her left.
	var tag := Rect2(Vector2(cx + 178, 1440), Vector2(96, 40))
	canvas.draw_rect(tag.grow(5.0), IntroPaint.INK)
	canvas.draw_rect(tag, Color("e9edf1"))
	canvas.draw_line(
		tag.position + Vector2(14, 20), tag.position + Vector2(64, 20), Color("8d97a3"), 7.0
	)


func _draw_arm(canvas: CanvasItem, side: float, hand_at: Vector2, grip: bool) -> void:
	var shoulder := Vector2(CENTER_X + side * 275, SHOULDER_Y + 80)
	var elbow := shoulder.lerp(hand_at, 0.5) + Vector2(side * 60, 20)
	IntroPaint.tube(canvas, PackedVector2Array([shoulder, elbow, hand_at]), 112.0, RED, LINE)
	var forearm := (hand_at - elbow).normalized()
	var across := forearm.orthogonal() * 54.0
	var cuff := hand_at - forearm * 40.0
	canvas.draw_line(cuff - across, cuff + across, RED_DARK, 12.0, true)
	var palm := hand_at + forearm * 34.0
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


## The hair behind head and neck: straight, down to the shoulders, cut blunt.
func _draw_back_hair(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var back := PackedVector2Array(
		[
			Vector2(cx - 300, 1118),
			Vector2(cx - 352, 820),
			Vector2(cx - 348, 500),
			Vector2(cx - 250, 285),
			Vector2(cx, 205),
			Vector2(cx + 250, 285),
			Vector2(cx + 348, 500),
			Vector2(cx + 352, 820),
			Vector2(cx + 300, 1118),
		]
	)
	var shape := IntroPaint.smooth(back, false, 6)
	IntroPaint.shape(canvas, shape, BLOND_DARK.darkened(0.12), LINE)


func _draw_neck(canvas: CanvasItem) -> void:
	var neck := Rect2(Vector2(CENTER_X - 62, 880), Vector2(124, 190))
	canvas.draw_rect(neck.grow(LINE / 2.0), IntroPaint.INK)
	canvas.draw_rect(neck, SKIN.darkened(0.07))


func _draw_head(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var face := PackedVector2Array(
		[
			Vector2(cx - 288, 580),
			Vector2(cx - 268, 420),
			Vector2(cx - 170, 310),
			Vector2(cx, 280),
			Vector2(cx + 170, 310),
			Vector2(cx + 268, 420),
			Vector2(cx + 288, 580),
			Vector2(cx + 268, 760),
			Vector2(cx + 170, 905),
			Vector2(cx, 958),
			Vector2(cx - 170, 905),
			Vector2(cx - 268, 760),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(face, true, 6), SKIN, LINE)
	_draw_features(canvas)
	# The hair falls from a side parting: a long sweep over the forehead to her right
	# (left on the screen), a shorter one to the other side, both down to the shoulders.
	var part := Vector2(cx + 95, 232)
	var sweep := PackedVector2Array(
		[
			part,
			Vector2(cx - 60, 330),
			Vector2(cx - 205, 470),
			Vector2(cx - 262, 660),
			Vector2(cx - 252, 900),
			Vector2(cx - 232, 1125),
			Vector2(cx - 322, 1128),
			Vector2(cx - 368, 830),
			Vector2(cx - 360, 490),
			Vector2(cx - 255, 275),
			Vector2(cx - 60, 198),
		]
	)
	var side_hair := PackedVector2Array(
		[
			part,
			Vector2(cx + 205, 350),
			Vector2(cx + 268, 520),
			Vector2(cx + 262, 720),
			Vector2(cx + 248, 920),
			Vector2(cx + 232, 1125),
			Vector2(cx + 322, 1128),
			Vector2(cx + 368, 830),
			Vector2(cx + 360, 490),
			Vector2(cx + 262, 275),
			Vector2(cx + 140, 202),
		]
	)
	for lock: PackedVector2Array in [side_hair, sweep]:
		IntroPaint.shape(canvas, IntroPaint.smooth(lock, true, 6), BLOND, LINE)
	# Darker roots at the parting, strands and a light streak.
	canvas.draw_polyline(
		IntroPaint.bezier(
			part + Vector2(-6, 6),
			Vector2(cx + 60, 215),
			Vector2(cx + 10, 205),
			Vector2(cx - 50, 212),
			8
		),
		BLOND_ROOT,
		16.0,
		true
	)
	for strand: Array in [
		[
			Vector2(cx + 60, 250),
			Vector2(cx - 120, 300),
			Vector2(cx - 270, 420),
			Vector2(cx - 310, 640)
		],
		[
			Vector2(cx - 300, 700),
			Vector2(cx - 312, 850),
			Vector2(cx - 300, 980),
			Vector2(cx - 282, 1100)
		],
		[
			Vector2(cx + 150, 262),
			Vector2(cx + 270, 330),
			Vector2(cx + 318, 470),
			Vector2(cx + 318, 640)
		],
		[
			Vector2(cx + 310, 700),
			Vector2(cx + 318, 850),
			Vector2(cx + 304, 980),
			Vector2(cx + 284, 1100)
		],
	]:
		canvas.draw_polyline(
			IntroPaint.bezier(strand[0], strand[1], strand[2], strand[3], 10), BLOND_DARK, 7.0, true
		)
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx + 20, 240),
			Vector2(cx - 130, 270),
			Vector2(cx - 250, 360),
			Vector2(cx - 300, 500),
			10
		),
		BLOND_LIGHT,
		11.0,
		true
	)


func _draw_features(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(cx + side * 118, 600)
		# Soft, straight brows.
		canvas.draw_polyline(
			IntroPaint.bezier(
				eye + Vector2(-side * 66, -66),
				eye + Vector2(-side * 30, -86),
				eye + Vector2(side * 30, -88),
				eye + Vector2(side * 76, -70),
				8
			),
			BLOND_ROOT.darkened(0.12),
			13.0,
			true
		)
		# Rosy, round cheeks pushed up by the smile.
		canvas.draw_colored_polygon(
			IntroPaint.ellipse(eye + Vector2(side * 46, 135), 78.0, 50.0),
			Color(1.0, 0.55, 0.58, 0.2)
		)
		if blink > 0.5:
			canvas.draw_polyline(
				IntroPaint.bezier(
					eye + Vector2(-56, 0),
					eye + Vector2(-25, 22),
					eye + Vector2(25, 22),
					eye + Vector2(56, 0),
					8
				),
				IntroPaint.INK,
				9.0,
				true
			)
			continue
		var white := IntroPaint.ellipse(eye, 56.0, 36.0)
		IntroPaint.shape(canvas, white, IntroPaint.WHITE, 0.0)
		canvas.draw_circle(eye + Vector2(0, 2), 29.0, IRIS)
		canvas.draw_circle(eye + Vector2(0, 2), 13.0, Color("1d2832"))
		canvas.draw_circle(eye + Vector2(10, -9), 8.0, Color.WHITE)
		# The upper lid with a small lash, and the smiling lower lid.
		var lid := IntroPaint.bezier(
			eye + Vector2(-60, 6),
			eye + Vector2(-30, -44),
			eye + Vector2(30, -44),
			eye + Vector2(60, 6),
			10
		)
		canvas.draw_polyline(lid, IntroPaint.INK, 10.0, true)
		var corner := eye + Vector2(side * 58, 2)
		canvas.draw_line(corner, corner + Vector2(side * 22, -16), IntroPaint.INK, 7.0, true)
		canvas.draw_polyline(
			IntroPaint.bezier(
				eye + Vector2(-46, 30),
				eye + Vector2(-20, 40),
				eye + Vector2(20, 40),
				eye + Vector2(46, 30),
				6
			),
			Color(IntroPaint.INK, 0.35),
			5.0,
			true
		)
	# A small nose.
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx - 26, 722),
			Vector2(cx - 12, 744),
			Vector2(cx + 12, 744),
			Vector2(cx + 26, 722),
			8
		),
		IntroPaint.INK,
		7.0,
		true
	)
	# The big open smile: lips, a row of teeth, dimples.
	var left := Vector2(cx - 128, 800)
	var right := Vector2(cx + 128, 800)
	var upper := IntroPaint.bezier(left, Vector2(cx - 60, 812), Vector2(cx + 60, 812), right, 12)
	var lower := IntroPaint.bezier(right, Vector2(cx + 84, 908), Vector2(cx - 84, 908), left, 12)
	var mouth := upper.duplicate()
	mouth.append_array(lower)
	canvas.draw_colored_polygon(mouth, Color("8a2a36"))
	var teeth := upper.duplicate()
	teeth.append_array(
		IntroPaint.bezier(
			right + Vector2(-16, 8),
			Vector2(cx + 66, 862),
			Vector2(cx - 66, 862),
			left + Vector2(16, 8),
			12
		)
	)
	canvas.draw_colored_polygon(teeth, IntroPaint.WHITE)
	canvas.draw_polyline(lower, LIPS, 16.0, true)
	canvas.draw_polyline(upper, LIPS, 12.0, true)
	IntroPaint.outline(canvas, mouth, 7.0)
	for side: float in [-1.0, 1.0]:
		canvas.draw_arc(
			Vector2(cx + side * 150, 800),
			22.0,
			PI / 2.0 - side * 1.2,
			PI / 2.0 + side * 0.6,
			6,
			IntroPaint.INK,
			6.0,
			true
		)


## The red scarf round the neck, knotted at her right, one end hanging down, a grey
## corner showing behind.
func _draw_scarf(canvas: CanvasItem) -> void:
	var cx := CENTER_X
	var corner := PackedVector2Array(
		[Vector2(cx - 120, 1190), Vector2(cx - 250, 1150), Vector2(cx - 215, 1235)]
	)
	IntroPaint.shape(canvas, corner, Color("a9a5a6"), 7.0)
	var band := IntroPaint.bezier(
		Vector2(cx - 135, 1160),
		Vector2(cx - 80, 1262),
		Vector2(cx + 80, 1262),
		Vector2(cx + 135, 1160),
		12
	)
	IntroPaint.tube(canvas, band, 62.0, RED_DARK.lerp(RED, 0.45), LINE)
	var knot := Vector2(cx - 92, 1262)
	var tail := PackedVector2Array(
		[
			knot + Vector2(-34, 0),
			knot + Vector2(34, 6),
			knot + Vector2(58, 150),
			knot + Vector2(8, 300),
			knot + Vector2(-48, 140),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(tail, true, 4), RED_LIGHT.lerp(RED, 0.5), LINE)
	IntroPaint.disc(canvas, knot, 38.0, RED_DARK.lerp(RED, 0.45), LINE)
