class_name StarsView
extends Control
## A row of three stars, `filled` of them golden (result screen, level select).

const STAR_ON := Color("ffc93c")
const STAR_OFF := Color(0.29, 0.17, 0.11, 0.18)
const STAR_OUTLINE := Color("4a2c1d")

@export var filled: int = 0:
	set(value):
		filled = value
		queue_redraw()
## Outer radius of one star; the gap is the distance between star centers.
@export var star_radius: float = 58.0
@export var gap: float = 150.0


func _draw() -> void:
	var center := size / 2.0
	for i in 3:
		var points := _star_points(center + Vector2((i - 1) * gap, 0))
		draw_colored_polygon(points, STAR_ON if i < filled else STAR_OFF)
		points.append(points[0])
		draw_polyline(points, STAR_OUTLINE, maxf(star_radius * 0.1, 3.0), true)


func _star_points(center: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := star_radius if i % 2 == 0 else star_radius * 0.43
		points.append(center + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * radius)
	return points
