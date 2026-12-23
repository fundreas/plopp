extends IntroCard
## Card 5: he stands there in a Santa hat in front of a decorated Christmas tree, a
## fireplace beside it. The fire sways slowly, the tree's lights twinkle gently and snow
## falls outside the window.

const FIGURE_SCALE := 0.27
const FLOOR_Y := 1010.0
const FEET_Y := 1110.0
const TREE := Vector2(165, 1000)
const FIREPLACE := Rect2(462, 640, 290, 380)
const FIRE_BASE := Vector2(607, 975)
## The tree's three tiers from the bottom up: bottom edge, half width, height.
const TIERS: Array = [[900.0, 165.0, 330.0], [680.0, 132.0, 290.0], [460.0, 98.0, 260.0]]
## Lights on the tree (tier, across -1 to 1, down 0 to 1, colour); each twinkles at
## its own pace.
const LIGHTS: Array = [
	[2, 0.0, 0.25, Color("ffd84a")],
	[2, -0.55, 0.65, Color("ff6b5e")],
	[2, 0.5, 0.8, Color("7fd0ff")],
	[1, -0.6, 0.45, Color("ffd84a")],
	[1, 0.15, 0.55, Color("9cf07a")],
	[1, 0.7, 0.8, Color("ff6b5e")],
	[1, -0.25, 0.85, Color("7fd0ff")],
	[0, -0.7, 0.5, Color("9cf07a")],
	[0, 0.1, 0.45, Color("ffd84a")],
	[0, 0.65, 0.6, Color("ff6b5e")],
	[0, -0.35, 0.85, Color("7fd0ff")],
	[0, 0.35, 0.88, Color("ffd84a")],
	[0, -0.8, 0.92, Color("ff6b5e")],
]
const BAUBLES: Array = [
	[2, -0.2, 0.55, Color("e2403c")],
	[2, 0.35, 0.95, Color("3a82dc")],
	[1, -0.55, 0.75, Color("f2c53d")],
	[1, 0.45, 0.5, Color("e2403c")],
	[1, 0.05, 0.95, Color("ab5fd6")],
	[0, -0.45, 0.68, Color("e2403c")],
	[0, 0.4, 0.75, Color("f2c53d")],
	[0, -0.1, 0.6, Color("3a82dc")],
]
const SNOWFLAKES := 26

var _figure := IntroFigure.new()


func _init() -> void:
	super._init()
	_figure.santa_hat = true
	_figure.pimple = true


## How bright light `index` is right now (0.35 to 1).
func light(index: int) -> float:
	return 0.675 + 0.325 * sin(time * (1.1 + 0.37 * (index % 5)) + index * 2.1)


## How far the fire leans sideways right now (-1 to 1): a slow sway.
func fire_sway() -> float:
	return IntroPaint.wobble(time, 2.6)


func _draw_background(rect: Rect2) -> void:
	# Wallpaper with stripes, a wooden floor.
	draw_rect(rect, Color("7d2f32"))
	var x := floorf(rect.position.x / 60.0) * 60.0
	while x < rect.end.x:
		draw_rect(Rect2(x, rect.position.y, 22, FLOOR_Y - rect.position.y), Color("85373a"))
		x += 60.0
	draw_rect(Rect2(rect.position.x, FLOOR_Y - 26, rect.size.x, 26), Color("e8d8bf"))
	draw_rect(Rect2(rect.position.x, FLOOR_Y, rect.size.x, rect.end.y - FLOOR_Y), Color("8b5a33"))
	var plank := FLOOR_Y + 40.0
	while plank < rect.end.y:
		draw_line(Vector2(rect.position.x, plank), Vector2(rect.end.x, plank), Color("74482a"), 4.0)
		plank += 44.0 + (plank - FLOOR_Y) * 0.2
	_draw_window(Rect2(470, 150, 230, 290))
	# The fire's warm light on the floor and wall.
	var glow := 0.85 + 0.15 * sin(time * 3.1)
	IntroPaint.radial(
		self,
		FIRE_BASE + Vector2(0, 30),
		IntroPaint.ellipse(FIRE_BASE + Vector2(fire_sway() * 6.0, 40), 360.0, 230.0),
		Color(1.0, 0.62, 0.25, 0.4 * glow),
		Color(1.0, 0.5, 0.2, 0.0)
	)


func _draw_window(window: Rect2) -> void:
	draw_rect(window.grow(16.0), Color("e8d8bf"))
	draw_rect(window.grow(16.0), IntroPaint.INK, false, 6.0)
	IntroPaint.gradient(self, window, Color("1b2a52"), Color("3a5590"))
	# Snow falling, looping from the top.
	for i in SNOWFLAKES:
		var speed := 30.0 + (i % 4) * 9.0
		var y := fposmod(i * 47.0 + time * speed, window.size.y)
		var x := fposmod(i * 83.0 + sin(time * 0.8 + i) * 10.0, window.size.x)
		draw_circle(window.position + Vector2(x, y), 2.5 + (i % 3), Color(1, 1, 1, 0.85))
	draw_rect(Rect2(window.position.x, window.end.y - 30, window.size.x, 30), Color("eef4ff"))
	draw_line(
		Vector2(window.get_center().x, window.position.y),
		Vector2(window.get_center().x, window.end.y),
		Color("e8d8bf"),
		12.0
	)
	draw_line(
		Vector2(window.position.x, window.get_center().y),
		Vector2(window.end.x, window.get_center().y),
		Color("e8d8bf"),
		12.0
	)
	draw_rect(
		Rect2(window.position.x - 30, window.end.y + 14, window.size.x + 60, 20), Color("e8d8bf")
	)
	draw_rect(
		Rect2(window.position.x - 30, window.end.y + 14, window.size.x + 60, 20),
		IntroPaint.INK,
		false,
		5.0
	)


func _draw_picture() -> void:
	_draw_fireplace()
	_draw_tree()
	var scale := FIGURE_SCALE
	var top_left := Vector2(
		372.0 - IntroPaint.FACE_CENTER_X * scale, FEET_Y - IntroFigure.FOOT_Y * scale
	)
	draw_colored_polygon(
		IntroPaint.ellipse(Vector2(372, FEET_Y), 130.0, 20.0), Color(0, 0, 0, 0.25)
	)
	_figure.set_arm(0, 0.2, -0.15, 0.0, IntroFigure.Hand.RELAXED)
	_figure.set_arm(1, 0.2, -0.15, 0.0, IntroFigure.Hand.RELAXED)
	_figure.blink = blink_at(time + 0.8)
	_figure.pimple_time = time
	_figure.breath = sin(TAU * time / 3.3) * 6.0
	_figure.draw(self, area_transform() * Transform2D(0.0, Vector2(scale, scale), 0.0, top_left))
	draw_set_transform(area_offset())


func _draw_tree() -> void:
	var green := Color("2f8a4a")
	var dark := Color("1f6a37")
	# Pot and trunk.
	IntroPaint.shape(
		self,
		PackedVector2Array(
			[
				TREE + Vector2(-34, -40),
				TREE + Vector2(34, -40),
				TREE + Vector2(34, 10),
				TREE + Vector2(-34, 10)
			]
		),
		Color("6b4024"),
		5.0
	)
	IntroPaint.shape(
		self,
		PackedVector2Array(
			[
				TREE + Vector2(-80, -10),
				TREE + Vector2(80, -10),
				TREE + Vector2(62, 70),
				TREE + Vector2(-62, 70)
			]
		),
		Color("c0392b"),
		5.0
	)
	draw_rect(Rect2(TREE + Vector2(-72, 8), Vector2(144, 14)), Color("f2c53d"))
	# Three tiers from the bottom up, each with a scalloped lower edge.
	for tier: Array in TIERS:
		var bottom: float = tier[0]
		var half: float = tier[1]
		var height: float = tier[2]
		var shape := PackedVector2Array([Vector2(TREE.x, bottom - height)])
		var scallops := 5
		var width := 2.0 * half / scallops
		for i in scallops:
			var right := TREE.x + half - i * width
			for step in range(0 if i == 0 else 1, 7):
				var t := step / 6.0
				shape.append(Vector2(right - t * width, bottom + sin(PI * t) * 16.0))
		IntroPaint.shape(self, shape, green, 6.0)
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(TREE.x, bottom - height + 30),
					Vector2(TREE.x + half * 0.85, bottom - 8),
					Vector2(TREE.x + half * 0.35, bottom - 8)
				]
			),
			dark
		)
	# A garland in gold across each tier.
	for tier: Array in TIERS:
		var bottom: float = tier[0]
		var half: float = tier[1]
		draw_polyline(
			IntroPaint.bezier(
				Vector2(TREE.x - half * 0.8, bottom - 90),
				Vector2(TREE.x - half * 0.2, bottom - 30),
				Vector2(TREE.x + half * 0.3, bottom - 40),
				Vector2(TREE.x + half * 0.75, bottom - 110),
				14
			),
			Color("f2c53d"),
			6.0,
			true
		)
	# Baubles and lights.
	for bauble: Array in BAUBLES:
		var at := _on_tree(bauble)
		IntroPaint.disc(self, at, 17.0, bauble[3], 4.0)
		draw_circle(at + Vector2(-5, -6), 5.0, Color(1, 1, 1, 0.8))
	for i in LIGHTS.size():
		var at := _on_tree(LIGHTS[i])
		var color: Color = LIGHTS[i][3]
		var bright := light(i)
		draw_circle(at, 16.0, Color(color, 0.35 * bright))
		draw_circle(at, 7.0, color.lerp(Color.WHITE, 0.45 * bright))
	# The star on top.
	var star := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + TAU * i / 10.0
		star.append(Vector2(TREE.x, 145) + Vector2(cos(a), sin(a)) * (44.0 if i % 2 == 0 else 20.0))
	for i in 8:
		var a := TAU * i / 8.0 + time * 0.2
		var ray := Vector2(cos(a), sin(a))
		var from := Vector2(TREE.x, 145) + ray * 54.0
		draw_line(from, from + ray * (16.0 + 8.0 * light(i)), Color("ffe680"), 5.0, true)
	IntroPaint.shape(self, star, Color("ffd84a"), 5.0)
	# Presents under the tree.
	for gift: Array in [
		[Rect2(-30, 940, 110, 85), Color("3a82dc")], [Rect2(250, 960, 80, 62), Color("f2c53d")]
	]:
		var box: Rect2 = gift[0]
		IntroPaint.shape(
			self,
			PackedVector2Array(
				[
					box.position,
					Vector2(box.end.x, box.position.y),
					box.end,
					Vector2(box.position.x, box.end.y)
				]
			),
			gift[1],
			5.0
		)
		draw_rect(Rect2(box.get_center().x - 8, box.position.y, 16, box.size.y), Color("e2403c"))
		draw_rect(Rect2(box.position.x, box.get_center().y - 8, box.size.x, 16), Color("e2403c"))
		draw_arc(
			box.get_center() + Vector2(-14, -box.size.y / 2.0 - 8),
			14.0,
			0.0,
			TAU,
			12,
			Color("e2403c"),
			6.0,
			true
		)
		draw_arc(
			box.get_center() + Vector2(14, -box.size.y / 2.0 - 8),
			14.0,
			0.0,
			TAU,
			12,
			Color("e2403c"),
			6.0,
			true
		)


## A point on the tree from [tier, across, down, ...].
func _on_tree(spot: Array) -> Vector2:
	var tier: Array = TIERS[spot[0]]
	var bottom: float = tier[0]
	var half: float = tier[1]
	var height: float = tier[2]
	var down: float = spot[2]
	var across: float = spot[1]
	return Vector2(TREE.x + across * half * down * 0.85, bottom - height + down * height * 0.92)


func _draw_fireplace() -> void:
	var frame := FIREPLACE
	var stone := Color("b9aa98")
	IntroPaint.shape(
		self,
		PackedVector2Array(
			[
				frame.position,
				Vector2(frame.end.x, frame.position.y),
				frame.end,
				Vector2(frame.position.x, frame.end.y)
			]
		),
		stone,
		6.0
	)
	# Stones.
	for row in 7:
		var y := frame.position.y + 30.0 + row * 52.0
		var shift := 0.0 if row % 2 == 0 else 36.0
		var x := frame.position.x + 8.0 + shift
		while x < frame.end.x - 40.0:
			draw_rect(Rect2(x, y, 62, 40), Color("a59684"))
			x += 72.0
	# The opening with its arch.
	var opening := PackedVector2Array([Vector2(527, FLOOR_Y)])
	for i in 13:
		var a := PI + PI * i / 12.0
		opening.append(Vector2(607, 840) + Vector2(cos(a) * 80.0, sin(a) * 60.0))
	opening.append(Vector2(687, FLOOR_Y))
	IntroPaint.shape(self, opening, Color("2a1712"), 6.0)
	_draw_fire()
	# The mantel shelf with a garland and two stockings.
	var mantel := Rect2(frame.position.x - 20, frame.position.y - 24, frame.size.x + 40, 34)
	IntroPaint.shape(
		self,
		PackedVector2Array(
			[
				mantel.position,
				Vector2(mantel.end.x, mantel.position.y),
				mantel.end,
				Vector2(mantel.position.x, mantel.end.y)
			]
		),
		Color("6b4024"),
		6.0
	)
	draw_polyline(
		IntroPaint.bezier(
			mantel.position + Vector2(10, 34),
			Vector2(560, 700),
			Vector2(660, 700),
			Vector2(mantel.end.x - 10, mantel.position.y + 34),
			16
		),
		Color("2f8a4a"),
		16.0,
		true
	)
	for i in 4:
		draw_circle(
			Vector2(500 + i * 70, 688 + (i % 2) * 6),
			7.0,
			Color("ff6b5e").lerp(Color.WHITE, 0.3 * light(i))
		)
	for stocking: Array in [
		[Vector2(560, 684), Color("e2403c")], [Vector2(680, 684), Color("3fa05a")]
	]:
		var at: Vector2 = stocking[0]
		var sock := PackedVector2Array(
			[
				at,
				at + Vector2(46, 0),
				at + Vector2(46, 86),
				at + Vector2(66, 104),
				at + Vector2(58, 128),
				at + Vector2(12, 124),
				at + Vector2(0, 100)
			]
		)
		IntroPaint.shape(self, sock, stocking[1], 5.0)
		IntroPaint.shape(
			self,
			PackedVector2Array(
				[
					at + Vector2(-6, -6),
					at + Vector2(52, -6),
					at + Vector2(52, 24),
					at + Vector2(-6, 24)
				]
			),
			IntroPaint.WHITE,
			5.0
		)
	# Logs.
	for wood: Array in [
		[Vector2(565, 988), Vector2(650, 980)], [Vector2(575, 970), Vector2(640, 992)]
	]:
		IntroPaint.tube(self, PackedVector2Array(wood), 22.0, Color("6b4024"), 4.0)


## Flames in three layers, each tongue swaying slowly with its own timing.
func _draw_fire() -> void:
	var layers: Array = [[Color("e2402c"), 1.0], [Color("ff9a2e"), 0.72], [Color("ffe066"), 0.42]]
	for layer: Array in layers:
		var size: float = layer[1]
		for i in 5:
			var spread := (i - 2) * 22.0 * size
			var height := (130.0 - absf(i - 2) * 26.0) * size
			var sway := (
				IntroPaint.wobble(time + i * 0.7, 2.6 + i * 0.3, i) * 14.0 + fire_sway() * 8.0
			)
			height *= 1.0 + 0.12 * IntroPaint.wobble(time, 1.7 + i * 0.2, i * 1.7)
			var base := FIRE_BASE + Vector2(spread, 0)
			var tongue := IntroPaint.bezier(
				base + Vector2(-26 * size, 0),
				base + Vector2(-34 * size, -height * 0.5),
				base + Vector2(sway * 0.5 - 6, -height * 0.8),
				base + Vector2(sway, -height),
				10
			)
			tongue.append_array(
				IntroPaint.bezier(
					base + Vector2(sway, -height),
					base + Vector2(sway * 0.5 + 10, -height * 0.75),
					base + Vector2(34 * size, -height * 0.45),
					base + Vector2(26 * size, 0),
					10
				)
			)
			draw_colored_polygon(tongue, layer[0])
