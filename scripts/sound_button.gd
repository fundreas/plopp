class_name SoundButton
extends Button
## The sound switch: a speaker with sound waves, struck through while the sound is off.
## Drawn by code like the rest of the UI; the owner sets `muted`.

const ICON_SIZE := 64.0
## The button's face sits above its thick bottom border.
const FACE_SHIFT := Vector2(0.0, -4.0)

var muted: bool = false:
	set(value):
		muted = value
		queue_redraw()


func _draw() -> void:
	var unit := ICON_SIZE / 64.0
	var origin := size / 2.0 + FACE_SHIFT - Vector2(ICON_SIZE, ICON_SIZE) / 2.0
	var speaker := PackedVector2Array()
	for point: Vector2 in [
		Vector2(4, 22),
		Vector2(18, 22),
		Vector2(36, 6),
		Vector2(36, 58),
		Vector2(18, 42),
		Vector2(4, 42)
	]:
		speaker.append(origin + point * unit)
	draw_colored_polygon(speaker, Style.CREAM)
	speaker.append(speaker[0])
	draw_polyline(speaker, Style.OUTLINE, 4.0 * unit, true)
	var center := origin + Vector2(36, 32) * unit
	for radius: float in [11.0, 22.0]:
		draw_arc(center, radius * unit, -0.9, 0.9, 12, Style.OUTLINE, 9.0 * unit, true)
		draw_arc(center, radius * unit, -0.86, 0.86, 12, Style.CREAM, 4.5 * unit, true)
	if muted:
		var from := origin + Vector2(2, 4) * unit
		var to := origin + Vector2(62, 60) * unit
		draw_line(from, to, Style.OUTLINE, 13.0 * unit, true)
		draw_line(from, to, Style.RED, 6.5 * unit, true)
