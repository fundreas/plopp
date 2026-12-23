class_name IntroPaint
extends RefCounted
## Drawing helpers and colours of the intro's cards (INTRO_PLAN.md section 2): outlined
## shapes, smooth curves, round limbs and the face image with mipmaps. The colours of the
## man are those of tools/make_face.py, so the drawn body matches the face image.

const INK := Color("4a2c1d")
const SKIN := Color("f8d0b8")
const SKIN_SHADE := Color("efb99f")
const HAIR := Color("ea873b")
const HAIR_DARK := Color("b05a1e")
const HAIR_LIGHT := Color("f8b06a")
## The stubble round the mouth and the moustache, as the face image shows them.
const BEARD := Color("f3b68b")
const MOUSTACHE := Color("f0a36b")
const LIP := Color("dd9a90")
const LIP_EDGE := Color("c98078")
const MOUTH := Color("6e1a26")
const TONGUE := Color("e0707e")
const TEETH := Color("fbf7ea")
const HOOD := Color("6f6c4b")
const HOOD_DARK := Color("45432d")
const HOOD_LIGHT := Color("858260")
const JEANS := Color("4f6d96")
const JEANS_DARK := Color("3b5478")
const WHITE := Color("fdfbf6")

const FACE_PATH := "res://assets/character/face_neutral.svg"
## Size of the face image: the man's head is drawn in these units on every card.
const FACE_SIZE := Vector2(900, 1200)
## Centre line and pupils of the face image.
const FACE_CENTER_X := 453.0
const EYES: Array[Vector2] = [Vector2(304, 576), Vector2(602, 576)]
const MOUTH_CENTER := Vector2(453, 918)

static var _face: Texture2D = null


## The face image, with mipmaps so it stays smooth when drawn small (the imported one
## has none). Falls back to the imported texture where there is no image (headless).
static func face() -> Texture2D:
	if _face == null:
		var imported: Texture2D = load(FACE_PATH)
		_face = imported
		var image := imported.get_image()
		if image != null and not image.is_empty():
			image = image.duplicate()
			if image.is_compressed():
				image.decompress()
			image.generate_mipmaps()
			_face = ImageTexture.create_from_image(image)
	return _face


## Points of an ellipse (rotated by `angle`).
static func ellipse(
	center: Vector2, radius_x: float, radius_y: float, angle: float = 0.0, count: int = 40
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		var a := TAU * i / count
		points.append(center + Vector2(cos(a) * radius_x, sin(a) * radius_y).rotated(angle))
	return points


## A smooth closed (or open) curve through `points` (Catmull-Rom), `steps` points per span.
static func smooth(
	points: PackedVector2Array, closed: bool = true, steps: int = 6
) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := points.size()
	var spans := count if closed else count - 1
	for i in spans:
		var p0 := points[(i - 1 + count) % count] if closed or i > 0 else points[0]
		var p1 := points[i]
		var p2 := points[(i + 1) % count]
		var p3 := points[(i + 2) % count] if closed or i + 2 < count else points[count - 1]
		for step in steps:
			var t := float(step) / steps
			out.append(_catmull(p0, p1, p2, p3, t))
	if not closed:
		out.append(points[count - 1])
	return out


static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return (
		0.5
		* (
			2.0 * p1
			+ (p2 - p0) * t
			+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
			+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3
		)
	)


## Points of a cubic Bezier curve.
static func bezier(
	from: Vector2, control_a: Vector2, control_b: Vector2, to: Vector2, count: int = 16
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count + 1:
		var t := float(i) / count
		var u := 1.0 - t
		points.append(
			(
				u * u * u * from
				+ 3.0 * u * u * t * control_a
				+ 3.0 * u * t * t * control_b
				+ t * t * t * to
			)
		)
	return points


## A filled shape with the dark outline round it.
static func shape(
	canvas: CanvasItem, points: PackedVector2Array, fill: Color, width: float = 8.0
) -> void:
	canvas.draw_colored_polygon(points, fill)
	if width > 0.0:
		outline(canvas, points, width)


## The dark outline of a closed shape.
static func outline(
	canvas: CanvasItem, points: PackedVector2Array, width: float = 8.0, color: Color = INK
) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	closed.append(points[1])
	canvas.draw_polyline(closed, color, width, true)


## A round tube along `points` (arm, leg, cord): `fill` inside, outlined.
static func tube(
	canvas: CanvasItem,
	points: PackedVector2Array,
	thickness: float,
	fill: Color,
	width: float = 8.0
) -> void:
	var outer := thickness + 2.0 * width
	canvas.draw_polyline(points, INK, outer, true)
	for point in points:
		canvas.draw_circle(point, outer / 2.0, INK)
	canvas.draw_polyline(points, fill, thickness, true)
	for point in points:
		canvas.draw_circle(point, thickness / 2.0, fill)


## A band along `points` that is `thickness` wide in the middle and narrows to
## `ends` of that at both ends: a stroke drawn with a brush, outlined.
static func taper(
	canvas: CanvasItem,
	points: PackedVector2Array,
	thickness: float,
	ends: float,
	fill: Color,
	width: float = 8.0
) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var last := points.size() - 1
	for i in points.size():
		var along := points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		var across := along.normalized().orthogonal()
		var half := thickness / 2.0 * lerpf(ends, 1.0, sin(PI * i / last))
		left.append(points[i] + across * half)
		right.append(points[i] - across * half)
	right.reverse()
	left.append_array(right)
	shape(canvas, left, fill, width)


## A filled circle with the dark outline.
static func disc(
	canvas: CanvasItem, center: Vector2, radius: float, fill: Color, width: float = 8.0
) -> void:
	canvas.draw_circle(center, radius + width / 2.0, INK)
	canvas.draw_circle(center, radius - width / 2.0, fill)


## A filled shape shaded from `inner` at `center` to `outer` at its edge (one triangle fan).
static func radial(
	canvas: CanvasItem, center: Vector2, edge: PackedVector2Array, inner: Color, outer: Color
) -> void:
	var points := PackedVector2Array([center])
	var colors := PackedColorArray([inner])
	var indices := PackedInt32Array()
	for i in edge.size():
		points.append(edge[i])
		colors.append(outer)
		indices.append_array([0, i + 1, (i + 1) % edge.size() + 1])
	RenderingServer.canvas_item_add_triangle_array(
		canvas.get_canvas_item(), indices, points, colors
	)


## A band between two outlines of the same length, shaded from `inner` to `outer`.
static func band(
	canvas: CanvasItem,
	inside: PackedVector2Array,
	outside: PackedVector2Array,
	inner: Color,
	outer: Color
) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var count := inside.size()
	for i in count:
		points.append(inside[i])
		colors.append(inner)
		points.append(outside[i])
		colors.append(outer)
	for i in count:
		var a := i * 2
		var b := ((i + 1) % count) * 2
		indices.append_array([a, a + 1, b, b, a + 1, b + 1])
	RenderingServer.canvas_item_add_triangle_array(
		canvas.get_canvas_item(), indices, points, colors
	)


## A smoothly repeating wobble between -1 and 1 at `time` (two sines, so it looks less
## mechanical); `period` in seconds, `seed` shifts it.
static func wobble(time: float, period: float, seed: float = 0.0) -> float:
	var a := sin(TAU * time / period + seed)
	var b := sin(TAU * time / (period * 0.618) + seed * 2.3)
	return a * 0.7 + b * 0.3


## A light gradient from `top` to `bottom` over `rect` (a background).
static func gradient(canvas: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	var points := PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y)
		]
	)
	canvas.draw_polygon(points, PackedColorArray([top, top, bottom, bottom]))
