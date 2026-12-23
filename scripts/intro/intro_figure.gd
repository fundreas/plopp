class_name IntroFigure
extends RefCounted
## The man of the intro (INTRO_PLAN.md section 2): the game's face image as his head and
## a drawn body in the olive hoodie, jeans and sneakers, all in the units of the face
## image (900 x 1200, chin at y 1118), so the outlines match. Cards 1, 2 and 5 show him
## standing, card 4 sitting (no legs). The card sets the pose: arms by angles or by a
## point the wrist reaches for, the hand shapes, a talking mouth, a grin, nerd glasses,
## a Santa hat and blinking; draw() paints him with the given transform.

enum Hand { OPEN, FIST, POINT, RELAXED, TYPING }

## Outline width of everything drawn (the face image uses 8).
const LINE := 9.0
## The face image is drawn whole down to FACE_CROP, below that only the neck (down to
## NECK_CROP, between the NECK_X): the hoodie's hood rim covers both cuts.
const FACE_CROP := 1040.0
const NECK_CROP := 1205.0
const NECK_X := Vector2(262, 644)
const SHOULDER_Y := 1300.0
const SHOULDER_X := 360.0
const UPPER_ARM := 470.0
const FOREARM := 430.0
const SLEEVE := 170.0
const HAND_SIZE := 1.15
const HEM_Y := 2080.0
const FOOT_Y := 3080.0
## Height of the whole standing figure in these units (hair top to soles).
const HEIGHT := 3160.0

## How far the mouth is open while talking (0: the closed mouth of the face image).
var mouth_open: float = 0.0
var grin: bool = false
var glasses: bool = false
var santa_hat: bool = false
## The big pimple on his forehead (IntroPimple), breathing with `pimple_time`.
var pimple: bool = false
var pimple_time: float = 0.0
var legs: bool = true
## 0 open eyes, 1 closed.
var blink: float = 0.0
## Breathing: the head and shoulders rise a little (units).
var breath: float = 0.0

## Per arm (0: left on screen, his right; 1: right on screen): elbow and wrist points,
## the direction the hand points and its shape.
var _elbow: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _wrist: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _hand_angle: Array[float] = [0.0, 0.0]
var _hand: Array[Hand] = [Hand.RELAXED, Hand.RELAXED]
## Whether an arm is drawn in front of the body (reaching forward) or behind it.
var _front: Array[bool] = [false, false]


func _init() -> void:
	set_arm(0, 0.18, -0.12, 0.0, Hand.RELAXED)
	set_arm(1, 0.18, -0.12, 0.0, Hand.RELAXED)


## The side of an arm: -1 on the left of the screen, +1 on the right.
static func side_of(arm: int) -> float:
	return -1.0 if arm == 0 else 1.0


static func shoulder(arm: int) -> Vector2:
	return Vector2(IntroPaint.FACE_CENTER_X + side_of(arm) * SHOULDER_X, SHOULDER_Y)


## A direction by its angle from straight down, turned outwards (away from the body)
## for positive angles: PI points straight up.
static func direction(arm: int, angle: float) -> Vector2:
	return Vector2(side_of(arm) * sin(angle), cos(angle))


## Poses an arm by angles: the upper arm `upper` from straight down (outwards
## positive), the forearm bent by `bend` from there, the hand turned by `turn`.
func set_arm(arm: int, upper: float, bend: float, turn: float, hand: Hand) -> void:
	_front[arm] = false
	_elbow[arm] = shoulder(arm) + direction(arm, upper) * UPPER_ARM
	_wrist[arm] = _elbow[arm] + direction(arm, upper + bend) * FOREARM
	_hand_angle[arm] = _screen_angle(arm, upper + bend + turn)
	_hand[arm] = hand


## Poses an arm so the wrist reaches `target` (the elbow bends outwards), the hand
## pointing along `hand_direction`.
func reach(arm: int, target: Vector2, hand_direction: Vector2, hand: Hand) -> void:
	var from := shoulder(arm)
	var to_target := target - from
	var distance := clampf(to_target.length(), 1.0, UPPER_ARM + FOREARM - 1.0)
	var along := to_target.normalized()
	# The law of cosines gives the angle between the upper arm and the line to the wrist.
	var cos_angle := (
		(UPPER_ARM * UPPER_ARM + distance * distance - FOREARM * FOREARM)
		/ (2.0 * UPPER_ARM * distance)
	)
	var angle := acos(clampf(cos_angle, -1.0, 1.0)) * side_of(arm) * -1.0
	_elbow[arm] = from + along.rotated(angle) * UPPER_ARM
	_wrist[arm] = from + along * distance
	_hand_angle[arm] = atan2(-hand_direction.x, hand_direction.y)
	_hand[arm] = hand
	_front[arm] = true


## Poses an arm reaching forward by its elbow and wrist (the forearm looks shorter
## when it points at the viewer), the hand pointing along `hand_direction`.
func pose(arm: int, elbow: Vector2, target: Vector2, hand_direction: Vector2, hand: Hand) -> void:
	_elbow[arm] = elbow
	_wrist[arm] = target
	_hand_angle[arm] = atan2(-hand_direction.x, hand_direction.y)
	_hand[arm] = hand
	_front[arm] = true


func wrist(arm: int) -> Vector2:
	return _wrist[arm]


## The rotation that turns local "down" (+y) into the direction `angle` of `arm`.
static func _screen_angle(arm: int, angle: float) -> float:
	var towards := direction(arm, angle)
	return atan2(-towards.x, towards.y)


## Paints the figure; `place` maps figure units to the canvas.
func draw(canvas: CanvasItem, place: Transform2D) -> void:
	draw_without_arms(canvas, place)
	draw_arms(canvas, place)


## Paints all but the arms that reach forward (those come from draw_arms()), so
## something can go between the body and the hands.
func draw_without_arms(canvas: CanvasItem, place: Transform2D) -> void:
	var body := place * Transform2D(0.0, Vector2(0.0, -breath * 0.5))
	var head := place * Transform2D(0.0, Vector2(0.0, -breath))
	canvas.draw_set_transform_matrix(body)
	if legs:
		_draw_legs(canvas)
	for arm in 2:
		if not _front[arm]:
			_draw_arm(canvas, body, arm)
	_draw_torso(canvas)
	canvas.draw_set_transform_matrix(head)
	var face := IntroPaint.face()
	var crops := [
		Rect2(Vector2.ZERO, Vector2(IntroPaint.FACE_SIZE.x, FACE_CROP)),
		Rect2(NECK_X.x, FACE_CROP, NECK_X.y - NECK_X.x, NECK_CROP - FACE_CROP),
	]
	for crop: Rect2 in crops:
		canvas.draw_texture_rect_region(face, crop, _source_rect(face, crop))
	_draw_face_extras(canvas)
	canvas.draw_set_transform_matrix(body)
	_draw_collar(canvas)
	if santa_hat:
		canvas.draw_set_transform_matrix(head)
		_draw_santa_hat(canvas)


## Paints the arms that reach forward, in front of everything else.
func draw_arms(canvas: CanvasItem, place: Transform2D) -> void:
	var body := place * Transform2D(0.0, Vector2(0.0, -breath * 0.5))
	canvas.draw_set_transform_matrix(body)
	for arm in 2:
		if _front[arm]:
			_draw_arm(canvas, body, arm)


## The part of the texture that holds `crop` of the face image (the texture may be
## smaller or larger than the image's units).
static func _source_rect(texture: Texture2D, crop: Rect2) -> Rect2:
	var factor := Vector2(texture.get_size()) / IntroPaint.FACE_SIZE
	return Rect2(crop.position * factor, crop.size * factor)


func _draw_legs(canvas: CanvasItem) -> void:
	var cx := IntroPaint.FACE_CENTER_X
	var pants := PackedVector2Array(
		[
			Vector2(cx - 410, HEM_Y - 40),
			Vector2(cx + 410, HEM_Y - 40),
			Vector2(cx + 405, 2450),
			Vector2(cx + 375, FOOT_Y - 50),
			Vector2(cx + 90, FOOT_Y - 50),
			Vector2(cx + 45, 2420),
			Vector2(cx, 2300),
			Vector2(cx - 45, 2420),
			Vector2(cx - 90, FOOT_Y - 50),
			Vector2(cx - 375, FOOT_Y - 50),
			Vector2(cx - 405, 2450),
		]
	)
	IntroPaint.shape(canvas, pants, IntroPaint.JEANS, LINE)
	for side: float in [-1.0, 1.0]:
		# A seam down the leg and a crease at the knee.
		canvas.draw_polyline(
			IntroPaint.bezier(
				Vector2(cx + side * 240, 2120),
				Vector2(cx + side * 245, 2450),
				Vector2(cx + side * 238, 2750),
				Vector2(cx + side * 232, FOOT_Y - 60),
				10
			),
			IntroPaint.JEANS_DARK,
			7.0,
			true
		)
		canvas.draw_polyline(
			IntroPaint.bezier(
				Vector2(cx + side * 130, 2600),
				Vector2(cx + side * 170, 2625),
				Vector2(cx + side * 220, 2625),
				Vector2(cx + side * 260, 2605),
				6
			),
			IntroPaint.JEANS_DARK,
			7.0,
			true
		)
		_draw_shoe(canvas, Vector2(cx + side * 240, FOOT_Y), side)
	# The pockets' edges at the hips.
	for side: float in [-1.0, 1.0]:
		canvas.draw_polyline(
			IntroPaint.bezier(
				Vector2(cx + side * 300, HEM_Y - 30),
				Vector2(cx + side * 310, HEM_Y + 60),
				Vector2(cx + side * 360, HEM_Y + 90),
				Vector2(cx + side * 405, HEM_Y + 100),
				6
			),
			IntroPaint.JEANS_DARK,
			7.0,
			true
		)


## A sneaker seen from the front, the toe a little outwards.
func _draw_shoe(canvas: CanvasItem, at: Vector2, side: float) -> void:
	var outline := PackedVector2Array()
	for point: Vector2 in [
		Vector2(-150, 30),
		Vector2(-160, -25),
		Vector2(-100, -80),
		Vector2(20, -88),
		Vector2(140, -60),
		Vector2(205, -5),
		Vector2(200, 35),
		Vector2(20, 45),
	]:
		outline.append(at + Vector2(point.x * side, point.y))
	IntroPaint.shape(canvas, IntroPaint.smooth(outline, true, 5), Color("8a4b2a"), LINE)
	var sole := PackedVector2Array([at + Vector2(-150 * side, 32), at + Vector2(200 * side, 32)])
	canvas.draw_polyline(sole, IntroPaint.INK, 44.0, true)
	canvas.draw_polyline(sole, IntroPaint.WHITE, 26.0, true)
	canvas.draw_polyline(
		IntroPaint.bezier(
			at + Vector2(-60 * side, -78),
			at + Vector2(-10 * side, -50),
			at + Vector2(60 * side, -50),
			at + Vector2(110 * side, -62),
			6
		),
		Color("f2e6d0"),
		12.0,
		true
	)


func _draw_torso(canvas: CanvasItem) -> void:
	var cx := IntroPaint.FACE_CENTER_X
	# The hood lies on the shoulders behind the neck.
	var hood := PackedVector2Array(
		[
			Vector2(cx - 360, 1200),
			Vector2(cx - 300, 1060),
			Vector2(cx - 150, 1020),
			Vector2(cx + 150, 1020),
			Vector2(cx + 300, 1060),
			Vector2(cx + 360, 1200),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(hood, true, 6), IntroPaint.HOOD_DARK, LINE)
	var outline := PackedVector2Array(
		[
			Vector2(cx - 440, 1380),
			Vector2(cx - 370, 1205),
			Vector2(cx - 220, 1135),
			Vector2(cx, 1125),
			Vector2(cx + 220, 1135),
			Vector2(cx + 370, 1205),
			Vector2(cx + 440, 1380),
			Vector2(cx + 425, 1720),
			Vector2(cx + 440, HEM_Y - 30),
			Vector2(cx + 390, HEM_Y + 8),
			Vector2(cx, HEM_Y + 18),
			Vector2(cx - 390, HEM_Y + 8),
			Vector2(cx - 440, HEM_Y - 30),
			Vector2(cx - 425, 1720),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(outline, true, 6), IntroPaint.HOOD, LINE)
	# The ribbed band at the hem.
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(cx - 432, HEM_Y - 75),
			Vector2(cx - 200, HEM_Y - 62),
			Vector2(cx + 200, HEM_Y - 62),
			Vector2(cx + 432, HEM_Y - 75),
			12
		),
		IntroPaint.HOOD_DARK,
		7.0,
		true
	)
	# The kangaroo pocket.
	var pocket := PackedVector2Array(
		[
			Vector2(cx - 230, 1720),
			Vector2(cx + 230, 1720),
			Vector2(cx + 310, HEM_Y - 95),
			Vector2(cx - 310, HEM_Y - 95),
		]
	)
	canvas.draw_colored_polygon(pocket, IntroPaint.HOOD_LIGHT.lerp(IntroPaint.HOOD, 0.6))
	IntroPaint.outline(canvas, pocket, 7.0, IntroPaint.HOOD_DARK)
	for side: float in [-1.0, 1.0]:
		canvas.draw_line(
			Vector2(cx + side * 230, 1720),
			Vector2(cx + side * 300, HEM_Y - 105),
			IntroPaint.HOOD_DARK,
			12.0,
			true
		)


## The hood's rim round the neck, over the cuts of the face image, and the drawstrings.
func _draw_collar(canvas: CanvasItem) -> void:
	var cx := IntroPaint.FACE_CENTER_X
	var rim := IntroPaint.bezier(
		Vector2(cx - 330, 1075),
		Vector2(cx - 300, 1310),
		Vector2(cx + 300, 1310),
		Vector2(cx + 330, 1075),
		24
	)
	IntroPaint.taper(canvas, rim, 92.0, 0.45, IntroPaint.HOOD, LINE)
	var inner := IntroPaint.bezier(
		Vector2(cx - 300, 1080),
		Vector2(cx - 270, 1270),
		Vector2(cx + 270, 1270),
		Vector2(cx + 300, 1080),
		24
	)
	canvas.draw_polyline(inner, IntroPaint.HOOD_LIGHT, 8.0, true)
	for side: float in [-1.0, 1.0]:
		var cord := IntroPaint.bezier(
			Vector2(cx + side * 75, 1280),
			Vector2(cx + side * 85, 1370),
			Vector2(cx + side * 65, 1450),
			Vector2(cx + side * 80, 1540),
			10
		)
		canvas.draw_polyline(cord, IntroPaint.HOOD_DARK, 22.0, true)
		canvas.draw_polyline(cord, IntroPaint.HOOD_LIGHT, 10.0, true)
		var tip := Rect2(Vector2(cx + side * 80 - 14, 1530), Vector2(28, 60))
		canvas.draw_rect(tip.grow(5.0), IntroPaint.INK)
		canvas.draw_rect(tip, Color("d8d2c0"))
		canvas.draw_circle(Vector2(cx + side * 75, 1280), 16.0, IntroPaint.INK)


func _draw_arm(canvas: CanvasItem, body: Transform2D, arm: int) -> void:
	# Upper arm and forearm as two straight pieces with round joints: one bent line
	# would grow a spike at a sharply folded elbow.
	var points := PackedVector2Array([shoulder(arm), _elbow[arm], _wrist[arm]])
	for fill_pass in 2:
		var color := IntroPaint.HOOD if fill_pass == 1 else IntroPaint.INK
		var thickness := SLEEVE if fill_pass == 1 else SLEEVE + 2.0 * LINE
		for i in 2:
			canvas.draw_line(points[i], points[i + 1], color, thickness, true)
		for point in points:
			canvas.draw_circle(point, thickness / 2.0, color)
	# A fold at the elbow and the cuff.
	var forearm := (_wrist[arm] - _elbow[arm]).normalized()
	var across := forearm.orthogonal() * (SLEEVE / 2.0 - 4.0)
	var cuff := _wrist[arm] - forearm * 45.0
	canvas.draw_line(cuff - across, cuff + across, IntroPaint.HOOD_DARK, 10.0, true)
	canvas.draw_set_transform_matrix(
		(
			body
			* Transform2D(
				_hand_angle[arm], Vector2(side_of(arm), 1.0) * HAND_SIZE, 0.0, _wrist[arm]
			)
		)
	)
	_draw_hand(canvas, _hand[arm])
	canvas.draw_set_transform_matrix(body)


## A hand in its own frame: the wrist at the origin, the fingers towards +y, the
## thumb towards -x (the body side of a hanging arm on the left of the screen).
func _draw_hand(canvas: CanvasItem, hand: Hand) -> void:
	var parts: Array = []
	match hand:
		Hand.OPEN:
			parts = [
				[Vector2(0, 75), 62.0, 70.0],
				[[Vector2(-36, 110), Vector2(-56, 185)], 30.0],
				[[Vector2(-12, 115), Vector2(-16, 205)], 31.0],
				[[Vector2(13, 115), Vector2(22, 200)], 31.0],
				[[Vector2(36, 105), Vector2(58, 170)], 28.0],
				[[Vector2(-45, 55), Vector2(-100, 95)], 30.0],
			]
		Hand.FIST:
			parts = [
				[Vector2(0, 70), 66.0, 64.0],
				[[Vector2(-50, 60), Vector2(-20, 108)], 32.0],
			]
		Hand.POINT:
			parts = [
				[Vector2(0, 66), 62.0, 60.0],
				[[Vector2(-20, 100), Vector2(-24, 215)], 32.0],
				[[Vector2(-52, 52), Vector2(-28, 104)], 30.0],
			]
		Hand.RELAXED:
			parts = [
				[Vector2(0, 72), 58.0, 70.0],
				[[Vector2(-44, 50), Vector2(-62, 112)], 28.0],
			]
		Hand.TYPING:
			parts = [
				[Vector2(0, 60), 70.0, 58.0],
				[[Vector2(-44, 90), Vector2(-48, 140)], 28.0],
				[[Vector2(-15, 98), Vector2(-15, 152)], 29.0],
				[[Vector2(15, 98), Vector2(15, 152)], 29.0],
				[[Vector2(44, 90), Vector2(48, 136)], 27.0],
			]
	# All outlines first, then all fills, so the parts merge into one hand.
	for fill_pass in 2:
		var grow := 0.0 if fill_pass == 1 else LINE
		var color := IntroPaint.SKIN if fill_pass == 1 else IntroPaint.INK
		for part: Array in parts:
			if part.size() == 3:
				canvas.draw_colored_polygon(
					IntroPaint.ellipse(part[0], part[1] + grow, part[2] + grow), color
				)
			else:
				var line: Array = part[0]
				var thickness: float = part[1] + 2.0 * grow
				canvas.draw_line(line[0], line[1], color, thickness, true)
				canvas.draw_circle(line[0], thickness / 2.0, color)
				canvas.draw_circle(line[1], thickness / 2.0, color)
	match hand:
		Hand.FIST:
			for i in 3:
				var x := -24.0 + 24.0 * i
				canvas.draw_line(Vector2(x, 112), Vector2(x + 4, 132), IntroPaint.INK, 6.0, true)
		Hand.POINT:
			canvas.draw_line(Vector2(0, 112), Vector2(30, 116), IntroPaint.INK, 6.0, true)
			canvas.draw_line(Vector2(6, 92), Vector2(36, 96), IntroPaint.INK, 6.0, true)
		Hand.TYPING:
			canvas.draw_line(Vector2(-60, 40), Vector2(60, 40), IntroPaint.SKIN_SHADE, 6.0, true)


func _draw_face_extras(canvas: CanvasItem) -> void:
	if blink > 0.5:
		for eye in IntroPaint.EYES:
			canvas.draw_colored_polygon(
				IntroPaint.ellipse(eye + Vector2(0, 4), 82.0, 44.0), IntroPaint.SKIN
			)
			canvas.draw_polyline(
				IntroPaint.bezier(
					eye + Vector2(-68, 6),
					eye + Vector2(-30, 26),
					eye + Vector2(30, 26),
					eye + Vector2(70, 8),
					10
				),
				IntroPaint.INK,
				9.0,
				true
			)
	if pimple:
		IntroPimple.draw(canvas, IntroPimple.FACE_SPOT, IntroPimple.FACE_RADIUS, pimple_time)
	if grin:
		_draw_grin(canvas)
	elif mouth_open > 0.15:
		_draw_talking(canvas)
	if glasses:
		_draw_glasses(canvas)


## Paints over the closed mouth of the face image (stubble colour), for a new mouth.
func _cover_mouth(canvas: CanvasItem) -> void:
	var center := IntroPaint.MOUTH_CENTER
	canvas.draw_colored_polygon(
		IntroPaint.ellipse(center + Vector2(0, 8), 118.0, 52.0), IntroPaint.BEARD
	)
	canvas.draw_colored_polygon(
		IntroPaint.ellipse(center + Vector2(0, -24), 112.0, 22.0), IntroPaint.MOUSTACHE
	)


func _draw_talking(canvas: CanvasItem) -> void:
	_cover_mouth(canvas)
	var center := IntroPaint.MOUTH_CENTER
	var depth := lerpf(20.0, 90.0, clampf(mouth_open, 0.0, 1.0))
	var half := lerpf(95.0, 80.0, clampf(mouth_open, 0.0, 1.0))
	var left := center + Vector2(-half, -2)
	var right := center + Vector2(half, -2)
	var top := IntroPaint.bezier(
		left, center + Vector2(-40, -26), center + Vector2(40, -26), right, 12
	)
	var bottom := IntroPaint.bezier(
		right, center + Vector2(50, depth), center + Vector2(-50, depth), left, 12
	)
	var mouth := top.duplicate()
	mouth.append_array(bottom)
	canvas.draw_colored_polygon(mouth, IntroPaint.MOUTH)
	if depth > 40.0:
		canvas.draw_colored_polygon(
			IntroPaint.ellipse(center + Vector2(0, depth * 0.62), 46.0, depth * 0.22),
			IntroPaint.TONGUE
		)
	var teeth := IntroPaint.bezier(
		left + Vector2(22, 2),
		center + Vector2(-34, -18),
		center + Vector2(34, -18),
		right + Vector2(-22, 2),
		10
	)
	canvas.draw_polyline(teeth, IntroPaint.TEETH, 16.0, true)
	canvas.draw_polyline(top, IntroPaint.LIP, 18.0, true)
	canvas.draw_polyline(bottom, IntroPaint.LIP, 18.0, true)
	IntroPaint.outline(canvas, _grown(mouth, center, 12.0), 7.0)


## The wide grin of card 4, teeth showing, cheeks pushed up.
func _draw_grin(canvas: CanvasItem) -> void:
	_cover_mouth(canvas)
	canvas.draw_colored_polygon(
		IntroPaint.ellipse(IntroPaint.MOUTH_CENTER + Vector2(0, 14), 168.0, 76.0), IntroPaint.BEARD
	)
	var center := IntroPaint.MOUTH_CENTER + Vector2(0, 10)
	var left := center + Vector2(-172, -48)
	var right := center + Vector2(172, -48)
	var top := IntroPaint.bezier(
		left, center + Vector2(-90, -8), center + Vector2(90, -8), right, 14
	)
	var bottom := IntroPaint.bezier(
		right, center + Vector2(140, 110), center + Vector2(-140, 110), left, 14
	)
	var mouth := top.duplicate()
	mouth.append_array(bottom)
	canvas.draw_colored_polygon(mouth, IntroPaint.MOUTH)
	canvas.draw_colored_polygon(
		IntroPaint.ellipse(center + Vector2(0, 66), 92.0, 22.0), IntroPaint.TONGUE
	)
	# The upper teeth: a band under the upper lip, split into teeth.
	var teeth := top.duplicate()
	var lower_edge := IntroPaint.bezier(
		right + Vector2(-20, 18),
		center + Vector2(80, 40),
		center + Vector2(-80, 40),
		left + Vector2(20, 18),
		14
	)
	teeth.append_array(lower_edge)
	canvas.draw_colored_polygon(teeth, IntroPaint.TEETH)
	canvas.draw_polyline(top, IntroPaint.LIP_EDGE, 8.0, true)
	IntroPaint.outline(canvas, mouth, 8.0)
	# Dimples at the corners and laugh lines under the eyes.
	for side: float in [-1.0, 1.0]:
		canvas.draw_polyline(
			IntroPaint.bezier(
				center + Vector2(side * 178, -90),
				center + Vector2(side * 208, -62),
				center + Vector2(side * 206, -28),
				center + Vector2(side * 188, -8),
				8
			),
			IntroPaint.INK,
			7.0,
			true
		)
		var eye: Vector2 = IntroPaint.EYES[0 if side < 0.0 else 1]
		# The cheeks push the lower lids up: a happy squint.
		var lid := IntroPaint.bezier(
			eye + Vector2(-80, 30),
			eye + Vector2(-40, 2),
			eye + Vector2(40, 2),
			eye + Vector2(80, 30),
			10
		)
		var cheek := lid.duplicate()
		cheek.append(eye + Vector2(80, 60))
		cheek.append(eye + Vector2(-80, 60))
		canvas.draw_colored_polygon(cheek, IntroPaint.SKIN)
		canvas.draw_polyline(lid, IntroPaint.INK, 6.0, true)
		for i in 2:
			var crease := eye + Vector2(side * (100 + i * 10), -6 + i * 36)
			canvas.draw_line(
				crease,
				crease + Vector2(side * 40, -10 + i * 22),
				IntroPaint.SKIN_SHADE.darkened(0.15),
				6.0,
				true
			)


## His own glasses: a thin black metal frame with big round lenses, a little wider
## than high and flatter on top, a fine bridge high up and thin temples to the ears.
## The lenses are lit by the laptop.
func _draw_glasses(canvas: CanvasItem) -> void:
	var frame := Color("1f1c1e")
	var half := Vector2(134.0, 120.0)
	var centers: Array[Vector2] = []
	for eye in IntroPaint.EYES:
		# The eye sits in the upper half of its lens.
		var center := eye + Vector2(0, 24)
		centers.append(center)
		var rim := PackedVector2Array()
		for i in 56:
			var angle := TAU * i / 56.0
			var point := Vector2(cos(angle) * half.x, sin(angle) * half.y)
			if point.y < 0.0:
				point.y *= 0.86
			rim.append(center + point)
		canvas.draw_colored_polygon(rim, Color(0.8, 0.92, 1.0, 0.2))
		# The screen's light on the lens.
		for i in 2:
			var from := center + Vector2(-78 + i * 26, -22)
			canvas.draw_line(
				from, from + Vector2(34, -48), Color(1, 1, 1, 0.55 - i * 0.2), 9.0, true
			)
		IntroPaint.outline(canvas, rim, 10.0, frame)
	var top := -half.y * 0.86
	# The bridge between the lenses and the two small nose pads under it.
	canvas.draw_polyline(
		IntroPaint.bezier(
			centers[0] + Vector2(half.x * 0.86, top * 0.5),
			centers[0] + Vector2(half.x + 10, top * 0.78),
			centers[1] + Vector2(-half.x - 10, top * 0.78),
			centers[1] + Vector2(-half.x * 0.86, top * 0.5),
			8
		),
		frame,
		9.0,
		true
	)
	for side: float in [-1.0, 1.0]:
		var center: Vector2 = centers[0 if side < 0.0 else 1]
		var pad := center + Vector2(-side * (half.x - 4), 6)
		canvas.draw_line(pad, pad + Vector2(-side * 8, 30), Color(frame, 0.55), 7.0, true)
		# The temple from the lens's upper outer edge back to the ear.
		var hinge := center + Vector2(side * half.x * 0.9, top * 0.5)
		var ear := Vector2(IntroPaint.FACE_CENTER_X + side * 336, hinge.y + 14)
		canvas.draw_line(hinge, ear, frame, 9.0, true)


func _draw_santa_hat(canvas: CanvasItem) -> void:
	var red := Color("d7262e")
	var cone := PackedVector2Array(
		[
			Vector2(150, 300),
			Vector2(190, 110),
			Vector2(330, -40),
			Vector2(540, -90),
			Vector2(740, -40),
			Vector2(880, 90),
			Vector2(960, 300),
			Vector2(905, 330),
			Vector2(800, 190),
			Vector2(760, 300),
		]
	)
	IntroPaint.shape(canvas, IntroPaint.smooth(cone, true, 6), red, LINE)
	canvas.draw_polyline(
		IntroPaint.bezier(
			Vector2(380, 40), Vector2(480, -30), Vector2(620, -40), Vector2(720, 10), 10
		),
		red.darkened(0.25),
		12.0,
		true
	)
	var band := IntroPaint.bezier(
		Vector2(110, 330), Vector2(250, 210), Vector2(650, 210), Vector2(800, 330), 16
	)
	IntroPaint.tube(canvas, band, 110.0, IntroPaint.WHITE, LINE)
	for i in 9:
		var at := band[i * 2]
		canvas.draw_arc(at + Vector2(0, 8), 18.0, PI * 0.1, PI * 0.9, 6, Color("d9d4ca"), 6.0, true)
	IntroPaint.disc(canvas, Vector2(940, 340), 70.0, IntroPaint.WHITE, LINE)
	canvas.draw_arc(Vector2(930, 352), 34.0, PI * 0.2, PI * 0.9, 8, Color("d9d4ca"), 7.0, true)


static func _grown(points: PackedVector2Array, center: Vector2, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(point + (point - center).normalized() * by)
	return out
