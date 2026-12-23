class_name IconButton
extends Button
## A button with a drawn icon instead of text: a speaker (music), a screaming face
## (effects: pops, ouches, screams), two bars (pause), a house (to the menu), an
## arrow to the right (on to the next step), a circular arrow (once more) or a
## triangle (play). `crossed` strikes the icon
## through, for a switch that is off. Drawn by code like the rest of the UI.

enum Kind { MUSIC, EFFECTS, PAUSE, HOME, NEXT, REPLAY, PLAY }

## The icon's share of the button's shorter side.
const ICON_SHARE := 0.53
## The button's face sits above its thick bottom border.
const FACE_SHIFT := Vector2(0.0, -4.0)

@export var kind: Kind = Kind.MUSIC

var crossed: bool = false:
	set(value):
		crossed = value
		queue_redraw()

## One unit of the 64 x 64 icon grid in pixels, and the grid's top left corner.
var _unit := 1.0
var _origin := Vector2.ZERO


func _draw() -> void:
	var icon_size := minf(size.x, size.y) * ICON_SHARE
	_unit = icon_size / 64.0
	_origin = size / 2.0 + FACE_SHIFT - Vector2(icon_size, icon_size) / 2.0
	match kind:
		Kind.MUSIC:
			_draw_speaker()
		Kind.EFFECTS:
			_draw_shout()
		Kind.PAUSE:
			_draw_bars()
		Kind.HOME:
			_draw_house()
		Kind.NEXT:
			_draw_arrow()
		Kind.REPLAY:
			_draw_replay()
		Kind.PLAY:
			_draw_play()
	if crossed:
		var from := _at(2, 4)
		var to := _at(62, 60)
		draw_line(from, to, Style.OUTLINE, 13.0 * _unit, true)
		draw_line(from, to, Style.RED, 6.5 * _unit, true)


## A point of the 64 x 64 icon grid on the button.
func _at(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _unit


func _draw_bars() -> void:
	for x: float in [12.0, 38.0]:
		var bar := Rect2(_at(x, 8), Vector2(14, 48) * _unit)
		draw_rect(bar.grow(3.0 * _unit), Style.OUTLINE)
		draw_rect(bar, Style.CREAM)


func _draw_house() -> void:
	_draw_shape(
		[_at(32, 4), _at(62, 31), _at(52, 31), _at(52, 58), _at(12, 58), _at(12, 31), _at(2, 31)]
	)
	draw_rect(Rect2(_at(26, 38), Vector2(12, 20) * _unit), Style.OUTLINE)


func _draw_arrow() -> void:
	_draw_shape(
		[_at(3, 23), _at(33, 23), _at(33, 7), _at(61, 32), _at(33, 57), _at(33, 41), _at(3, 41)]
	)


## Most of a ring, open on top, its arrow head pointing counterclockwise into the gap.
func _draw_replay() -> void:
	var center := _at(32, 34)
	var radius := 21.0 * _unit
	var from := -PI / 2.0 + 0.55
	var to := -PI / 2.0 + TAU - 0.75
	draw_arc(center, radius, from, to, 40, Style.OUTLINE, 15.0 * _unit, true)
	draw_arc(center, radius, from + 0.05, to, 40, Style.CREAM, 7.5 * _unit, true)
	# The head sits on the arc's start (right of the gap) and points back against the arc.
	var tip := center + Vector2(cos(from), sin(from)) * radius
	var along := Vector2(-sin(from), cos(from)) * -1.0
	var across := Vector2(cos(from), sin(from))
	_draw_shape(
		[
			tip - along * 13.0 * _unit - across * 12.0 * _unit,
			tip + along * 9.0 * _unit,
			tip - along * 13.0 * _unit + across * 12.0 * _unit,
		]
	)


## A triangle pointing right, its outline a larger triangle behind it (a polyline
## would spike at the sharp corners).
func _draw_play() -> void:
	draw_colored_polygon([_at(10, -1), _at(64, 32), _at(10, 65)], Style.OUTLINE)
	draw_colored_polygon([_at(16, 10), _at(52, 32), _at(16, 54)], Style.CREAM)


## A cream shape with the dark outline around it.
func _draw_shape(points: PackedVector2Array) -> void:
	draw_colored_polygon(points, Style.CREAM)
	points.append(points[0])
	points.append(points[1])
	draw_polyline(points, Style.OUTLINE, 4.0 * _unit, true)


func _draw_speaker() -> void:
	var speaker := PackedVector2Array(
		[_at(4, 22), _at(18, 22), _at(36, 6), _at(36, 58), _at(18, 42), _at(4, 42)]
	)
	draw_colored_polygon(speaker, Style.CREAM)
	speaker.append(speaker[0])
	draw_polyline(speaker, Style.OUTLINE, 4.0 * _unit, true)
	for radius: float in [11.0, 22.0]:
		draw_arc(_at(36, 32), radius * _unit, -0.9, 0.9, 12, Style.OUTLINE, 9.0 * _unit, true)
		draw_arc(_at(36, 32), radius * _unit, -0.86, 0.86, 12, Style.CREAM, 4.5 * _unit, true)


## A screaming face: pained brows, squeezed eyes and the mouth wide open.
func _draw_shout() -> void:
	draw_circle(_at(32, 32), 27.0 * _unit, Style.OUTLINE)
	draw_circle(_at(32, 32), 23.5 * _unit, Style.CREAM)
	var eye_width := 4.5 * _unit
	draw_polyline([_at(15, 19), _at(26, 25), _at(16, 29)], Style.OUTLINE, eye_width, true)
	draw_polyline([_at(49, 19), _at(38, 25), _at(48, 29)], Style.OUTLINE, eye_width, true)
	var mouth := PackedVector2Array()
	for i in 20:
		var angle := TAU * i / 20.0
		mouth.append(_at(32.0 + cos(angle) * 9.5, 42.0 + sin(angle) * 10.5))
	draw_colored_polygon(mouth, Style.OUTLINE)
	draw_circle(_at(32, 47), 4.5 * _unit, Style.RED_LIGHT)
