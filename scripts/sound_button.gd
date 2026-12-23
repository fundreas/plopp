class_name SoundButton
extends Button
## A sound switch of the menu, struck through while it is off: a speaker for the
## music, a screaming face for the effects (pops, ouches, screams). Drawn by code
## like the rest of the UI; the owner sets `muted`.

enum Kind { MUSIC, EFFECTS }

const ICON_SIZE := 64.0
## The button's face sits above its thick bottom border.
const FACE_SHIFT := Vector2(0.0, -4.0)

@export var kind: Kind = Kind.MUSIC

var muted: bool = false:
	set(value):
		muted = value
		queue_redraw()

var _unit := ICON_SIZE / 64.0
var _origin := Vector2.ZERO


func _draw() -> void:
	_origin = size / 2.0 + FACE_SHIFT - Vector2(ICON_SIZE, ICON_SIZE) / 2.0
	if kind == Kind.MUSIC:
		_draw_speaker()
	else:
		_draw_shout()
	if muted:
		var from := _at(2, 4)
		var to := _at(62, 60)
		draw_line(from, to, Style.OUTLINE, 13.0 * _unit, true)
		draw_line(from, to, Style.RED, 6.5 * _unit, true)


## A point of the 64 x 64 icon grid on the button.
func _at(x: float, y: float) -> Vector2:
	return _origin + Vector2(x, y) * _unit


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
