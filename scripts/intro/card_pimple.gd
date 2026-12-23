extends IntroCard
## Card 3: his face, zoomed in so far that not all of it fits, with one huge, badly
## swollen pimple on the cheek. The pimple lives: it breathes (swells and shrinks),
## wobbles and dances a little, and its shine moves along. Its own drawing, not a Pimple.

## The face image's scale and where its point FOCUS sits in the base area.
const FACE_SCALE := 1.32
const FOCUS := Vector2(453, 650)
const FOCUS_AT := Vector2(300, 600)
## The pimple on his left cheek (right on the screen), in face image units.
const SPOT := Vector2(650, 750)
const RADIUS := 90.0
const BREATH_PERIOD := 1.7
const BREATH := 0.1
const DANCE_PERIOD := 1.15
const DOME_LIGHT := Color("f7a08c")
const DOME := Color("dc4a43")
const DOME_DARK := Color("b8262e")
const DOME_RIM := Color("8e2228")
const PUS_LIGHT := Color("fffbe2")
const PUS := Color("f5df8a")
const PUS_EDGE := Color("c9a23c")
const SEGMENTS := 48


## The pimple's centre in base area coordinates (it dances round its spot).
func pimple_center() -> Vector2:
	var dance := Vector2(
		sin(TAU * time / DANCE_PERIOD) * 7.0, sin(TAU * time / (DANCE_PERIOD * 0.5) + 0.7) * 3.5
	)
	return _to_area(SPOT) + dance


## The pimple's radius in base area pixels: it breathes.
func pimple_radius() -> float:
	return RADIUS * FACE_SCALE * (1.0 + BREATH * sin(TAU * time / BREATH_PERIOD))


func _to_area(point: Vector2) -> Vector2:
	return FOCUS_AT + (point - FOCUS) * FACE_SCALE


func _draw_background(rect: Rect2) -> void:
	draw_rect(rect, Color("f6e2c8"))


func _draw_picture() -> void:
	var face := IntroPaint.face()
	var top_left := _to_area(Vector2.ZERO)
	draw_texture_rect(face, Rect2(top_left, IntroPaint.FACE_SIZE * FACE_SCALE), false)
	var center := pimple_center()
	var radius := pimple_radius()
	_draw_redness(center, radius)
	# It stands out of the skin: a soft shadow under it.
	IntroPaint.radial(
		self,
		center + Vector2(radius * 0.1, radius * 0.3),
		IntroPaint.ellipse(
			center + Vector2(radius * 0.1, radius * 0.32), radius * 1.15, radius * 1.0
		),
		Color(0.45, 0.08, 0.08, 0.45),
		Color(0.45, 0.08, 0.08, 0.0)
	)
	var outline := _outline(center, radius)
	_draw_dome(center, radius, outline)
	_draw_head(center, radius)
	_draw_shine(center, radius)
	_draw_throbs(center, radius)


## Points round the pimple: a circle that bulges and wobbles in time.
func _outline(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var lean := sin(TAU * time / DANCE_PERIOD) * 0.08
	for i in SEGMENTS:
		var a := TAU * i / SEGMENTS
		var r := (
			radius
			* (
				1.0
				+ 0.05 * sin(2.0 * a + TAU * time / 1.3)
				+ 0.035 * sin(3.0 * a - TAU * time / 0.9)
			)
		)
		# Squashed a little, it leans with the dance.
		points.append(center + Vector2(cos(a) * r, sin(a) * r * 0.9).rotated(lean))
	return points


## Inflamed, angry skin round it: a red glow, swollen veins and a few smaller spots.
func _draw_redness(center: Vector2, radius: float) -> void:
	var glow := IntroPaint.ellipse(
		center + Vector2(0, radius * 0.08), radius * 1.9, radius * 1.65, 0.0, SEGMENTS
	)
	IntroPaint.radial(
		self, center, glow, Color(0.86, 0.24, 0.2, 0.55), Color(0.92, 0.45, 0.38, 0.0)
	)
	for i in 7:
		var a := -0.2 + i * 0.93
		var points := PackedVector2Array()
		for step in 16:
			var along := 0.97 + 0.035 * step
			var curl := 0.07 * sin(step * 0.3 + i * 1.7)
			points.append(center + Vector2(cos(a + curl), sin(a + curl) * 0.9) * radius * along)
		draw_polyline(points, Color(0.72, 0.16, 0.2, 0.4), 3.0, true)
	for spot: Vector3 in [Vector3(-1.5, -0.95, 0.1), Vector3(0.35, 1.55, 0.08)]:
		var at := center + Vector2(spot.x, spot.y) * radius
		draw_circle(at, radius * spot.z * 1.8, Color(0.86, 0.26, 0.22, 0.3))
		draw_circle(at, radius * spot.z, Color("d4524a"))
		draw_circle(at + Vector2(-1.5, -1.5), radius * spot.z * 0.42, Color("fdeeb0"))


## The swollen dome: lit on top, dark red underneath, a thin dark rim.
func _draw_dome(center: Vector2, radius: float, outline: PackedVector2Array) -> void:
	IntroPaint.radial(
		self, center + Vector2(-radius * 0.2, -radius * 0.25), outline, DOME_LIGHT, DOME
	)
	# The lower half in shadow: a crescent along the bottom edge.
	var inside := PackedVector2Array()
	for point in outline:
		var offset := point - center
		inside.append(center + offset * 0.78 + Vector2(0, -radius * 0.12))
	IntroPaint.band(self, inside, outline, Color(DOME_DARK, 0.0), Color(DOME_DARK, 0.85))
	IntroPaint.outline(self, outline, 4.0, DOME_RIM)
	# Stretched pores on the tight skin.
	for pore: Vector2 in [
		Vector2(-0.55, 0.3),
		Vector2(-0.3, 0.55),
		Vector2(0.5, 0.4),
		Vector2(0.62, -0.1),
		Vector2(0.1, 0.62)
	]:
		draw_circle(center + pore * radius, radius * 0.025, Color(DOME_DARK, 0.8))


## The creamy head of pus on top, under thin skin, with a bead oozing out.
func _draw_head(center: Vector2, radius: float) -> void:
	var head := center + Vector2(-radius * 0.06, -radius * 0.22)
	var size := radius * 0.48
	var wobble := 1.0 + 0.06 * sin(TAU * time / 0.7)
	var shape := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		var r := size * (1.0 + 0.06 * sin(3.0 * a + TAU * time / 1.1))
		shape.append(head + Vector2(cos(a) * r * wobble, sin(a) * r / wobble * 0.85))
	IntroPaint.radial(
		self,
		head,
		IntroPaint.ellipse(head + Vector2(0, size * 0.2), size * 1.45, size * 1.15),
		Color(0.99, 0.86, 0.55, 0.75),
		Color(0.99, 0.75, 0.5, 0.0)
	)
	IntroPaint.radial(self, head + Vector2(-size * 0.25, -size * 0.3), shape, PUS_LIGHT, PUS)
	var inside := PackedVector2Array()
	for point in shape:
		inside.append(head + (point - head) * 0.7 + Vector2(0, -size * 0.12))
	IntroPaint.band(self, inside, shape, Color(PUS_EDGE, 0.0), Color(PUS_EDGE, 0.8))
	IntroPaint.outline(self, shape, 2.5, Color("a07a2a"))
	# A bead of pus at the lower edge, slowly swelling and swinging.
	var drip := head + Vector2(size * 0.75, size * 0.62) + Vector2(0, 3.0 * sin(TAU * time / 1.9))
	var drop := IntroPaint.ellipse(drip, size * 0.2, size * 0.25, 0.0, 20)
	IntroPaint.radial(self, drip + Vector2(-size * 0.06, -size * 0.08), drop, PUS_LIGHT, PUS)
	IntroPaint.outline(self, drop, 2.0, Color("a07a2a"))
	draw_circle(drip + Vector2(-size * 0.06, -size * 0.1), size * 0.05, Color.WHITE)


## The shine wanders over the dome.
func _draw_shine(center: Vector2, radius: float) -> void:
	var a := -2.2 + 0.45 * sin(TAU * time / 2.3)
	var at := center + Vector2(cos(a), sin(a)) * radius * 0.62
	draw_colored_polygon(
		IntroPaint.ellipse(at, radius * 0.22, radius * 0.09, a + PI / 2.0), Color(1, 1, 1, 0.8)
	)
	draw_circle(
		at + Vector2(cos(a + 0.55), sin(a + 0.55)) * radius * 0.24,
		radius * 0.04,
		Color(1, 1, 1, 0.9)
	)
	var b := -1.4 + 0.6 * sin(TAU * time / 1.7 + 1.0)
	var head := center + Vector2(-radius * 0.06, -radius * 0.22)
	draw_circle(head + Vector2(cos(b), sin(b)) * radius * 0.22, radius * 0.06, Color(1, 1, 1, 0.95))


## Comic throb arcs above it that flash when it swells.
func _draw_throbs(center: Vector2, radius: float) -> void:
	var swell := sin(TAU * time / BREATH_PERIOD)
	if swell < 0.2:
		return
	var color := Color(IntroPaint.INK, (swell - 0.2) / 0.8)
	for i in 2:
		var arc_radius := radius * (1.32 + i * 0.22)
		draw_arc(center, arc_radius, -PI * 0.86, -PI * 0.62, 10, color, 6.0, true)
		draw_arc(center, arc_radius, -PI * 0.38, -PI * 0.14, 10, color, 6.0, true)
