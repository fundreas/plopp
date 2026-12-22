class_name ThumbBar
extends Node2D
## The thumb bar (PLAN.md phase 4): shown above the gripped pimple, out of reach of
## the thumbs. The pimple sits in the middle, the left half belongs to the left
## thumb, the right half to the right one. Each half has a marker for how far its
## thumb has moved: toward the middle for a squeeze step, away from it for a pull.
## The half that is due lights up with its green and red zone; the other one is
## grey and says "STILL". Between steps both halves turn blue and say "Zurück!"
## until both thumbs are back in their rest range. Dots below count the steps.
##
## It only draws: the game hands it the gripped pimple and the thumb travel.

## Widest the bar gets, its height parts (word row, track, step dots) and the
## space kept to the screen edges (px).
const MAX_WIDTH := 680.0
const WORD_HEIGHT := 56.0
const TRACK_HEIGHT := 76.0
const DOTS_HEIGHT := 40.0
const EDGE := 10.0
## Room in the middle for the pimple icon.
const CENTER_GAP := 40.0
## Space between the bar and the thumbs' touch points, and between the bar and the
## pimple's touch area.
const THUMB_CLEARANCE := 90.0
const PIMPLE_CLEARANCE := 12.0
## The track shows travel up to this factor of the green zone's end, and a little
## the wrong way (this part of the span) at the rest end.
const TRAVEL_SPAN := 1.4
const BACK_SPAN := 0.12
const WORD_SIZE := 44
const STILL_SIZE := 34
const MARKER_WIDTH := 22.0

const OUTLINE := Color("3b2417")
const PANEL := Color(1, 1, 1, 0.94)
const ACTIVE_BACK := Color("fff4d6")
const ACTIVE_GLOW := Color("ffbf1f")
const REST_BAND := Color("d8d2c4")
const GREEN := Color("2fb24c")
const RED := Color("e03a3a")
const IDLE_BACK := Color("8f8f8f")
const IDLE_HATCH := Color(1, 1, 1, 0.22)
const IDLE_BAND := Color("b9b9b9")
const RETURN_BACK := Color("cfe6ff")
const RETURN_BAND := Color("2a7de1")
const RETURN_TEXT := Color("1f5fb0")
const CHEVRON := Color(0.23, 0.14, 0.09, 0.35)
const MARKER := Color("ffffff")
const DOT_DONE := Color("2fb24c")
const DOT_OPEN := Color("ffffff")
const DOT_NOW := Color("ffbf1f")
const STRIKE := Color("e03a3a")
const STRIKE_OPEN := Color(0.23, 0.14, 0.09, 0.25)
const WORDS: Dictionary[Pimple.Thumb, String] = {
	Pimple.Thumb.LEFT: "Links!",
	Pimple.Thumb.RIGHT: "Rechts!",
	Pimple.Thumb.BOTH: "Beide!",
}
const RETURN_WORD := "Zurück!"

## The gripped pimple (null while hidden).
var pimple: Pimple = null
## Travel of the left (x) and the right (y) thumb, px in the step's direction.
var travel: Vector2 = Vector2.ZERO
## Spell the step out in the word row.
var cue: bool = false

var _center_x: float = 0.0
var _top: float = INF
var _width: float = MAX_WIDTH


func _ready() -> void:
	visible = false


## Shows the bar for `p_pimple` with the thumbs at `thumbs` (left, right; canvas
## coordinates) inside `view`. The bar keeps its place during a grip, except that
## it moves up when a thumb comes close.
func show_grip(
	p_pimple: Pimple, p_travel: Vector2, thumbs: Array, view: Rect2, p_cue: bool
) -> void:
	if p_pimple != pimple:
		_top = INF
		_center_x = p_pimple.global_position.x
	pimple = p_pimple
	travel = p_travel
	cue = p_cue
	_width = minf(MAX_WIDTH, view.size.x - 2.0 * EDGE)
	var highest := p_pimple.global_position.y - p_pimple.touch_radius() - PIMPLE_CLEARANCE
	for thumb: Vector2 in thumbs:
		highest = minf(highest, thumb.y - THUMB_CLEARANCE)
	_top = minf(_top, highest - height())
	_top = clampf(_top, view.position.y + EDGE, view.end.y - height() - EDGE)
	_center_x = clampf(
		_center_x, view.position.x + EDGE + _width / 2.0, view.end.x - EDGE - _width / 2.0
	)
	visible = true
	queue_redraw()


func hide_bar() -> void:
	pimple = null
	visible = false
	_top = INF


func height() -> float:
	return WORD_HEIGHT + TRACK_HEIGHT + DOTS_HEIGHT


## The whole bar (word row, track and dots) in canvas coordinates.
func rect() -> Rect2:
	return Rect2(_center_x - _width / 2.0, _top, _width, height())


## Track part only.
func track_rect() -> Rect2:
	return Rect2(_center_x - _width / 2.0, _top + WORD_HEIGHT, _width, TRACK_HEIGHT)


## Where floating texts about the gripped pimple start (above the bar).
func text_anchor() -> Vector2:
	return Vector2(_center_x, _top)


## The word the bar shows right now ("" for none).
func word() -> String:
	if pimple == null:
		return ""
	if pimple.phase == Pimple.Phase.RETURN:
		return RETURN_WORD
	return WORDS[pimple.current_thumb()] if cue else ""


## Screen x of travel `value` on the half of `side` (LEFT or RIGHT).
func travel_x(side: Pimple.Thumb, value: float) -> float:
	var track := track_rect()
	var span := pimple.green_max * TRAVEL_SPAN
	var t := inverse_lerp(-BACK_SPAN * span, span, clampf(value, -BACK_SPAN * span, span))
	var outward := 1.0 if side == Pimple.Thumb.RIGHT else -1.0
	var outer := _center_x + outward * (track.size.x / 2.0)
	var inner := _center_x + outward * CENTER_GAP
	if pimple.current_motion() == Balancing.Motion.SQUEEZE:
		return lerpf(outer, inner, t)
	return lerpf(inner, outer, t)


func _draw() -> void:
	if pimple == null:
		return
	var track := track_rect()
	draw_rect(track.grow(6.0), PANEL)
	for side: Pimple.Thumb in [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]:
		_draw_half(side)
	draw_rect(track.grow(6.0), OUTLINE, false, 4.0)
	_draw_icon(Vector2(_center_x, track.get_center().y))
	for side: Pimple.Thumb in [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]:
		_draw_marker(side)
	_draw_word()
	_draw_dots()


## The part of the track between travel `from` and `to` on `side`.
func _band(side: Pimple.Thumb, from: float, to: float, inset: float = 0.0) -> Rect2:
	var a := travel_x(side, from)
	var b := travel_x(side, to)
	var track := track_rect()
	return Rect2(minf(a, b), track.position.y + inset, absf(b - a), track.size.y - 2.0 * inset)


## Whole half of `side`.
func _half_rect(side: Pimple.Thumb) -> Rect2:
	var track := track_rect()
	var half := track.size.x / 2.0 - CENTER_GAP
	if side == Pimple.Thumb.LEFT:
		return Rect2(track.position.x, track.position.y, half, track.size.y)
	return Rect2(_center_x + CENTER_GAP, track.position.y, half, track.size.y)


func _draw_half(side: Pimple.Thumb) -> void:
	var half := _half_rect(side)
	var span := pimple.green_max * TRAVEL_SPAN
	var balancing := pimple.balancing
	if pimple.phase == Pimple.Phase.RETURN:
		draw_rect(half, RETURN_BACK)
		var back := absf(_travel(side)) < balancing.rest_travel
		var band := _band(side, -BACK_SPAN * span, balancing.rest_travel)
		draw_rect(band, GREEN if back else RETURN_BAND)
		_draw_chevrons(side, half, -1.0, RETURN_BAND)
	elif pimple.is_active(side):
		draw_rect(half, ACTIVE_BACK)
		draw_rect(_band(side, -BACK_SPAN * span, balancing.rest_travel), REST_BAND)
		_draw_chevrons(side, half, 1.0, CHEVRON)
		draw_rect(_band(side, pimple.green_min, pimple.green_max), GREEN)
		draw_rect(_band(side, pimple.green_max, span), RED)
		draw_rect(half.grow(-3.0), ACTIVE_GLOW, false, 6.0)
	else:
		draw_rect(half, IDLE_BACK)
		draw_rect(_band(side, -BACK_SPAN * span, balancing.still_travel), IDLE_BAND)
		_draw_hatching(half)
		_draw_text(half.get_center(), "STILL", STILL_SIZE, Color.WHITE, OUTLINE)


## Thumb travel on `side`.
func _travel(side: Pimple.Thumb) -> float:
	return travel.x if side == Pimple.Thumb.LEFT else travel.y


## Faint arrows inside a half pointing the way the thumb has to go: `way` 1 is the
## step's direction, -1 back to rest.
func _draw_chevrons(side: Pimple.Thumb, half: Rect2, way: float, color: Color) -> void:
	var forward := signf(travel_x(side, 10.0) - travel_x(side, 0.0)) * way
	var y := half.get_center().y
	var size := 14.0
	for i in 3:
		var x := half.position.x + half.size.x * (0.3 + 0.13 * i)
		var tip := Vector2(x + forward * size * 0.6, y)
		draw_polyline(
			PackedVector2Array(
				[
					Vector2(x - forward * size * 0.6, y - size),
					tip,
					Vector2(x - forward * size * 0.6, y + size),
				]
			),
			color,
			5.0,
			true
		)


func _draw_hatching(half: Rect2) -> void:
	var step := 18.0
	var x := half.position.x - half.size.y
	while x < half.end.x:
		var from := Vector2(maxf(x, half.position.x), half.end.y - maxf(half.position.x - x, 0.0))
		var to_x := minf(x + half.size.y, half.end.x)
		var to := Vector2(to_x, half.end.y - (to_x - x))
		draw_line(from, to, IDLE_HATCH, 3.0)
		x += step


func _draw_marker(side: Pimple.Thumb) -> void:
	var value := _travel(side)
	var x := travel_x(side, value)
	var track := track_rect()
	var color := MARKER
	if pimple.phase == Pimple.Phase.STEP:
		if not pimple.is_active(side):
			color = Color("e8e8e8")
		elif value >= pimple.green_max:
			color = RED
		elif value >= pimple.green_min:
			color = GREEN
	var body := Rect2(
		x - MARKER_WIDTH / 2.0, track.position.y - 8.0, MARKER_WIDTH, track.size.y + 16.0
	)
	draw_rect(body.grow(3.0), OUTLINE)
	draw_rect(body, color)


## The pimple in the middle, drawn small in the look of its type.
func _draw_icon(center: Vector2) -> void:
	var radius := 24.0
	draw_circle(center, CENTER_GAP - 4.0, PANEL)
	match pimple.kind:
		Pimple.Kind.PULL:
			draw_set_transform(center, 0.0, Vector2(1.5, 0.6))
			draw_circle(Vector2.ZERO, radius + 3.0, OUTLINE)
			draw_circle(Vector2.ZERO, radius, Pimple.PULL_COLOR)
			draw_set_transform(Vector2.ZERO)
			draw_line(center - Vector2(14, 0), center + Vector2(14, 0), Pimple.PULL_CORE, 6.0)
		_:
			var color := Pimple.RIPE_COLOR
			if pimple.kind == Pimple.Kind.DEEP:
				color = Pimple.DEEP_COLOR
			elif pimple.kind == Pimple.Kind.BOSS:
				color = Pimple.BOSS_COLOR
			draw_circle(center, radius + 3.0, OUTLINE)
			draw_circle(center, radius, color)
			draw_circle(center + Vector2(0, -4), radius * 0.45, Pimple.RIPE_HEAD)


func _draw_word() -> void:
	var text := word()
	if text.is_empty():
		return
	var y := _top + WORD_HEIGHT / 2.0
	var x := _center_x
	var color := RETURN_TEXT
	if text != RETURN_WORD:
		color = OUTLINE
		match pimple.current_thumb():
			Pimple.Thumb.LEFT:
				x = _half_rect(Pimple.Thumb.LEFT).get_center().x
			Pimple.Thumb.RIGHT:
				x = _half_rect(Pimple.Thumb.RIGHT).get_center().x
	_draw_text(Vector2(x, y), text, WORD_SIZE, color)


## One dot per step (green: done, yellow ring: now) and, beside them, one cross per
## mistake that a pimple can take before it is crushed (not for the boss).
func _draw_dots() -> void:
	var count := pimple.steps_total()
	var gap := 34.0
	var y := _top + WORD_HEIGHT + TRACK_HEIGHT + DOTS_HEIGHT / 2.0 + 4.0
	for i in count:
		var center := Vector2(_center_x + (i - (count - 1) / 2.0) * gap, y)
		var now := i == pimple.steps_done
		draw_circle(center, 13.0 if now else 11.0, OUTLINE)
		var fill := DOT_DONE if i < pimple.steps_done else DOT_OPEN
		draw_circle(center, 9.0 if now else 7.5, fill)
		if now:
			draw_circle(center, 15.0, DOT_NOW, false, 4.0, true)
	if pimple.kind == Pimple.Kind.BOSS:
		return
	var strikes := pimple.balancing.mistakes_to_crush
	var start := _center_x + ((count - 1) / 2.0) * gap + 40.0
	for i in strikes:
		var c := Vector2(start + i * 26.0, y)
		var color := STRIKE if i < pimple.mistakes else STRIKE_OPEN
		draw_line(c + Vector2(-8, -8), c + Vector2(8, 8), color, 5.0, true)
		draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), color, 5.0, true)


func _draw_text(
	center: Vector2, text: String, font_size: int, color: Color, outline: Color = PANEL
) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := center + Vector2(-text_size.x / 2.0, font.get_ascent(font_size) - text_size.y / 2.0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, outline)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
