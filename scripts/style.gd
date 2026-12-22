class_name Style
extends RefCounted
## The shared look (PLAN.md phase 5): colours, rounded panels with a soft shadow in
## the style of the buttons, outlined text and the thumb symbol. Bar, HUD, hints,
## pimples and the tutorial draw with these, so they look like one game.

## Dark brown outline of everything (the buttons' border).
const OUTLINE := Color("4a2b1c")
## Panel fill (cream) and the muted text on it.
const CREAM := Color("fff6e4")
const MUTED := Color("9c8a7a")
## Yellow glow of whatever is due right now.
const GLOW := Color("ffcf33")
const GREEN := Color("34b04e")
const GREEN_LIGHT := Color("bfeac6")
const RED := Color("e2403c")
const RED_LIGHT := Color("f6c3bd")
## "Go back" (between steps).
const BLUE := Color("3a82dc")
const BLUE_LIGHT := Color("d3e6fb")
## Arrow colours: squeeze (inward) and pull (outward).
const SQUEEZE := Color("ffaa1f")
const PULL := Color("3fbfe8")
const SKIN := Color("f2c09a")
const NAIL := Color("fde6d6")
const GREY := Color("c9c1b8")
const SHADOW := Color(0.25, 0.12, 0.05, 0.28)


## A rounded panel like the buttons: `fill`, a dark border (thicker at the bottom)
## and a soft shadow.
static func panel(fill: Color = CREAM, radius: int = 30, shadow: bool = true) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = OUTLINE
	box.set_border_width_all(5)
	box.border_width_bottom = 9
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	if shadow:
		box.shadow_color = SHADOW
		box.shadow_size = 10
		box.shadow_offset = Vector2(0, 5)
	return box


## A rounded bar without border (tracks, zones).
static func pill(fill: Color, radius: int = 18) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box


## Draws `text` centered on `center` with an outline.
static func draw_text(
	canvas: CanvasItem,
	center: Vector2,
	text: String,
	font_size: int,
	color: Color,
	outline: Color = Color.WHITE,
	outline_size: int = 10
) -> void:
	var font := ThemeDB.fallback_font
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := center + Vector2(-size.x / 2.0, font.get_ascent(font_size) - size.y / 2.0)
	if outline_size > 0:
		canvas.draw_string_outline(
			font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline_size, outline
		)
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Width of `text` in the default font at `font_size`.
static func text_width(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## A thumb seen from the front, pointing up, centered on `center`, `height` px
## tall: skin, nail, outline and an optional letter ("L", "R"). `alpha` fades it
## (ghost thumbs), `fill` replaces the skin colour (a greyed-out thumb).
static func draw_thumb(
	canvas: CanvasItem,
	center: Vector2,
	height: float,
	letter: String = "",
	alpha: float = 1.0,
	fill: Color = SKIN
) -> void:
	var width := height * 0.68
	var body := Rect2(center - Vector2(width, height) / 2.0, Vector2(width, height))
	var outline := pill(Color(OUTLINE, alpha), int(width / 2.0) + 4)
	canvas.draw_style_box(outline, body.grow(4.0))
	canvas.draw_style_box(pill(Color(fill, alpha), int(width / 2.0)), body)
	var nail_size := Vector2(width * 0.62, height * 0.36)
	var nail := Rect2(
		Vector2(center.x - nail_size.x / 2.0, body.position.y + width * 0.14), nail_size
	)
	var nail_fill := NAIL if fill == SKIN else fill.lightened(0.35)
	canvas.draw_style_box(pill(Color(nail_fill, alpha), int(nail_size.x / 2.0)), nail)
	canvas.draw_style_box(
		_ring(Color(OUTLINE, 0.35 * alpha), int(nail_size.x / 2.0), 2), nail.grow(1.0)
	)
	if not letter.is_empty():
		var letter_center := Vector2(center.x, body.end.y - height * 0.27)
		draw_text(
			canvas,
			letter_center,
			letter,
			int(height * 0.34),
			Color(OUTLINE, alpha),
			Color(1, 1, 1, 0.0),
			0
		)


static func _ring(color: Color, radius: int, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box
