extends IntroCard
## Card 2: he stands close in front on the left, one index finger raised (so near that
## his legs are out of the picture); further back on the apron his girlfriend, a flight
## attendant in red, with her trolley; sky behind them. His mouth
## moves while the memo plays. A plane crosses the sky, stays away for a few seconds and
## comes again, over and over.

## He is close: big, his hair's top at HIS_TOP. She stands further back: smaller, her
## feet on the apron at HER_FEET.
const FIGURE_SCALE := 0.4
const HIS_X := 228.0
const HIS_TOP := 345.0
const HER_SCALE := 0.205
const HER_FEET := Vector2(535, 1052)
## Seconds the plane needs to cross, and the pause until it comes again.
const FLY_TIME := 6.5
const PAUSE_TIME := 3.5
## Where the plane flies: it climbs a little from left to right.
const PLANE_START_Y := 270.0
const PLANE_END_Y := 150.0
const PLANE_LENGTH := 300.0

var _figure := IntroFigure.new()
var _attendant := IntroAttendant.new()
## How far his mouth is open (0 when the memo does not play).
var _mouth: float = 0.0


func advance(delta: float) -> void:
	super.advance(delta)
	_mouth = mouth_at(talk_time)


## How far his mouth is open right now.
func mouth_open() -> float:
	return _mouth


## True while the plane is in the sky (crossing), false during its pause.
func plane_flying() -> bool:
	return fmod(time, FLY_TIME + PAUSE_TIME) < FLY_TIME


## The plane's centre in base area coordinates (it starts and ends out of sight).
func plane_position() -> Vector2:
	var t := fmod(time, FLY_TIME + PAUSE_TIME) / FLY_TIME
	var rect := visible_rect()
	var x := lerpf(rect.position.x - PLANE_LENGTH, rect.end.x + PLANE_LENGTH, t)
	return Vector2(x, lerpf(PLANE_START_Y, PLANE_END_Y, t))


func _draw_background(rect: Rect2) -> void:
	IntroPaint.gradient(
		self,
		Rect2(rect.position, Vector2(rect.size.x, 960.0 - rect.position.y)),
		Color("6fb8ec"),
		Color("d6efff")
	)
	for cloud: Vector3 in [
		Vector3(90, 300, 0.9), Vector3(520, 330, 0.8), Vector3(650, 560, 0.6), Vector3(330, 80, 0.6)
	]:
		_draw_cloud(Vector2(cloud.x, cloud.y), cloud.z)
	if plane_flying():
		_draw_plane(plane_position())
	# The horizon: the terminal and its tower far away, then the apron.
	var horizon := 960.0
	draw_rect(Rect2(60, horizon - 70, 330, 70), Color("b9c9d6"))
	for i in 8:
		draw_rect(Rect2(80 + i * 38, horizon - 52, 24, 16), Color("dfe9f1"))
	draw_rect(Rect2(653, horizon - 210, 34, 210), Color("b9c9d6"))
	draw_rect(Rect2(633, horizon - 250, 74, 50), Color("a7b9c8"))
	draw_rect(Rect2(639, horizon - 242, 62, 20), Color("e4f1fa"))
	draw_rect(Rect2(rect.position.x, horizon, rect.size.x, rect.end.y - horizon), Color("b4b6b4"))
	draw_line(Vector2(rect.position.x, horizon), Vector2(rect.end.x, horizon), Color("8e918f"), 4.0)
	# A yellow guide line on the apron.
	draw_line(Vector2(rect.position.x, 1180), Vector2(rect.end.x, 1160), Color("f2c53d"), 10.0)


func _draw_cloud(at: Vector2, size: float) -> void:
	for puff: Vector3 in [
		Vector3(-70, 10, 48),
		Vector3(-20, -18, 62),
		Vector3(45, -6, 54),
		Vector3(90, 14, 38),
		Vector3(10, 18, 50)
	]:
		draw_circle(at + Vector2(puff.x, puff.y) * size, puff.z * size, Color(1, 1, 1, 0.85))


## A plain white airliner seen from the side, flying right, with a red and white fin.
func _draw_plane(at: Vector2) -> void:
	draw_set_transform(area_offset() + at, -0.06)
	var half := PLANE_LENGTH / 2.0
	# A faint trail behind.
	draw_line(Vector2(-half - 10, 4), Vector2(-half - 260, 10), Color(1, 1, 1, 0.55), 6.0, true)
	var body := PackedVector2Array()
	for point: Vector2 in [
		Vector2(-half, -16),
		Vector2(-half + 40, -18),
		Vector2(half - 40, -20),
		Vector2(half - 6, -12),
		Vector2(half, 4),
		Vector2(half - 30, 18),
		Vector2(-half + 60, 18),
		Vector2(-half + 8, 2),
	]:
		body.append(point)
	body = IntroPaint.smooth(body, true, 5)
	# The fin: red, white, red.
	var fin := PackedVector2Array(
		[
			Vector2(-half + 4, -14),
			Vector2(-half + 60, -18),
			Vector2(-half + 20, -78),
			Vector2(-half - 4, -78)
		]
	)
	draw_colored_polygon(fin, Color.WHITE)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-half + 2, -14),
				Vector2(-half + 60, -18),
				Vector2(-half + 42, -40),
				Vector2(-half + 4, -38)
			]
		),
		Color("d71f2b")
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(-half + 13, -60),
				Vector2(-half + 31, -60),
				Vector2(-half + 20, -78),
				Vector2(-half - 4, -78)
			]
		),
		Color("d71f2b")
	)
	IntroPaint.outline(self, fin, 3.5)
	draw_colored_polygon(body, Color.WHITE)
	IntroPaint.outline(self, body, 3.5)
	draw_line(Vector2(-half + 40, 10), Vector2(half - 40, 10), Color("dfe3e8"), 6.0, true)
	for i in 14:
		draw_rect(Rect2(Vector2(-half + 70 + i * 13, -8), Vector2(6, 7)), Color("39506b"))
	draw_colored_polygon(
		PackedVector2Array(
			[
				Vector2(half - 34, -10),
				Vector2(half - 14, -10),
				Vector2(half - 8, -2),
				Vector2(half - 34, -2)
			]
		),
		Color("39506b")
	)
	# The near wing with its engine, and the tailplane.
	var wing := PackedVector2Array(
		[Vector2(-10, 8), Vector2(40, 8), Vector2(-40, 52), Vector2(-66, 52)]
	)
	IntroPaint.shape(self, wing, Color("e8ebef"), 3.5)
	var engine := IntroPaint.ellipse(Vector2(8, 30), 22.0, 9.0)
	IntroPaint.shape(self, engine, Color("c9ced6"), 3.0)
	IntroPaint.shape(
		self,
		PackedVector2Array(
			[
				Vector2(-half + 20, -2),
				Vector2(-half + 50, -2),
				Vector2(-half + 20, 14),
				Vector2(-half + 6, 14)
			]
		),
		Color("e8ebef"),
		3.0
	)
	draw_set_transform(area_offset())


func _draw_picture() -> void:
	draw_colored_polygon(
		IntroPaint.ellipse(HER_FEET + Vector2(30, 14), 150.0, 16.0), Color(0, 0, 0, 0.15)
	)
	var her := HER_FEET - Vector2(IntroAttendant.CENTER_X, IntroAttendant.FOOT_Y + 40.0) * HER_SCALE
	_attendant.blink = blink_at(time + 1.3, 4.3)
	_attendant.breath = sin(TAU * time / 3.6 + 1.0) * 6.0
	_attendant.draw(
		self, area_transform() * Transform2D(0.0, Vector2(HER_SCALE, HER_SCALE), 0.0, her)
	)
	var scale := FIGURE_SCALE
	var his := Vector2(HIS_X - IntroPaint.FACE_CENTER_X * scale, HIS_TOP - 30.0 * scale)
	# The raised finger wags a little while he talks.
	var wag := sin(TAU * talk_time * 1.6) * 0.07 if talking else 0.0
	var cx := IntroPaint.FACE_CENTER_X
	var up := Vector2(-0.1, -1.0).rotated(wag).normalized()
	_figure.pose(0, Vector2(cx - 470, 1790), Vector2(cx - 395, 1370), up, IntroFigure.Hand.POINT)
	_figure.set_arm(1, 0.12, -0.08, 0.0, IntroFigure.Hand.RELAXED)
	_figure.blink = blink_at(time)
	_figure.breath = sin(TAU * time / 3.2) * 6.0
	_figure.mouth_open = _mouth
	_figure.draw(self, area_transform() * Transform2D(0.0, Vector2(scale, scale), 0.0, his))
	draw_set_transform(area_offset())
