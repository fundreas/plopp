class_name ThumbBar
extends Node2D
## The thumb bar (PLAN.md phases 4 and 5): a rounded panel at a fixed place under
## the HUD, always visible. Without a grip it says, muted, what to do. With a grip
## the pimple's icon sits in the middle, the left half belongs to the left thumb,
## the right half to the right one, with a thumb symbol at each end. Each half has
## a marker for how far its thumb has moved: toward the middle for a squeeze step,
## away from it for a pull.
##
## The thumb that is due glows and bobs, its half shows a big moving arrow, the
## rest spot, a green zone (pulsing until the marker is in it, then filling while
## it stays) and red behind it. The other thumb is grey with a lock: hold still.
## Between steps both halves turn blue and say "Zurück!". The word for the step
## stands big in the middle; dots count the steps, plasters the mistakes.
##
## It only draws: the game hands it the gripped pimple and the thumb travel and
## moves its animations on with advance().

## Where it sits: its top (px below the top of the screen, under the HUD), widest
## width, height and the space kept to the screen edges.
const TOP := 166.0
const MAX_WIDTH := 696.0
const HEIGHT := 196.0
const EDGE := 12.0
## Inner padding, word row, track row and footer row (px).
const PAD := 14.0
const WORD_ROW := 54.0
const TRACK_ROW := 76.0
const TRACK_HEIGHT := 50.0
## Room at each end for the thumb symbol and in the middle for the pimple icon.
const THUMB_ZONE := 74.0
const THUMB_SIZE := 64.0
const CENTER_GAP := 40.0
## The track shows travel up to this factor of the green zone's end, and a little
## the wrong way (this part of the span) at the rest end.
const TRAVEL_SPAN := 1.3
const BACK_SPAN := 0.1
const WORD_SIZE := 50
const IDLE_SIZE := 32
const MARKER_RADIUS := 21.0
## How fast the drawn marker follows the real travel (per second, exponential).
const MARKER_FOLLOW := 22.0
## Seconds of the green flash after a step and the red flash with shake after a mistake.
const FLASH_TIME := 0.35
const SHAKE_TIME := 0.4
const SHAKE := 12.0

const WORDS: Dictionary[Pimple.Thumb, String] = {
	Pimple.Thumb.LEFT: "Links!",
	Pimple.Thumb.RIGHT: "Rechts!",
	Pimple.Thumb.BOTH: "Beide!",
}
const RETURN_WORD := "Zurück!"
## Written in the half of the thumb that has to hold still.
const STILL_WORD := "still"
const STILL_SIZE := 30
const IDLE_WORD := "Zwei Daumen an einen reifen Pickel"

## The gripped pimple (null: idle).
var pimple: Pimple = null
## Travel of the left (x) and the right (y) thumb, px in the step's direction.
var travel: Vector2 = Vector2.ZERO

var _rect := Rect2(EDGE, TOP, MAX_WIDTH, HEIGHT)
## The travel the markers show: follows `travel` smoothly.
var _shown := Vector2.ZERO
var _time: float = 0.0
var _flash_time: float = INF
var _flash_good: bool = true


## Puts the bar at its place in `view` (canvas coordinates): centered, under the HUD.
func place(view: Rect2) -> void:
	var width := minf(MAX_WIDTH, view.size.x - 2.0 * EDGE)
	var rect := Rect2(view.get_center().x - width / 2.0, view.position.y + TOP, width, HEIGHT)
	if rect != _rect:
		_rect = rect
		queue_redraw()


## Shows the step of the gripped `p_pimple` with the thumbs' travel.
func show_grip(p_pimple: Pimple, p_travel: Vector2) -> void:
	if p_pimple != pimple:
		_shown = p_travel
	pimple = p_pimple
	travel = p_travel
	queue_redraw()


## No grip: the muted "what to do".
func show_idle() -> void:
	if pimple != null:
		pimple = null
		travel = Vector2.ZERO
		queue_redraw()


func is_idle() -> bool:
	return pimple == null


## Flashes green (a step done) or red with a shake (a mistake).
func flash(good: bool) -> void:
	_flash_time = 0.0
	_flash_good = good
	queue_redraw()


## Moves the animations on (markers glide, thumbs bob, arrows move, flashes fade).
func advance(delta: float) -> void:
	_time += delta
	_flash_time += delta
	var follow := 1.0 - exp(-MARKER_FOLLOW * delta)
	_shown = _shown.lerp(travel, follow)
	queue_redraw()


## The whole panel in canvas coordinates.
func rect() -> Rect2:
	return _rect


func height() -> float:
	return HEIGHT


## The track row (both halves and the icon between them).
func track_rect() -> Rect2:
	var y := _rect.position.y + PAD + WORD_ROW + (TRACK_ROW - TRACK_HEIGHT) / 2.0
	var left := _rect.position.x + PAD + THUMB_ZONE
	return Rect2(left, y, _rect.size.x - 2.0 * (PAD + THUMB_ZONE), TRACK_HEIGHT)


## The word the bar shows right now.
func word() -> String:
	if pimple == null:
		return IDLE_WORD
	if pimple.phase == Pimple.Phase.RETURN:
		return RETURN_WORD
	return WORDS[pimple.current_thumb()]


## Screen x of travel `value` on the half of `side` (LEFT or RIGHT).
func travel_x(side: Pimple.Thumb, value: float) -> float:
	var half := _half_rect(side)
	var span := pimple.green_max * TRAVEL_SPAN
	var t := inverse_lerp(-BACK_SPAN * span, span, clampf(value, -BACK_SPAN * span, span))
	var outer := half.position.x if side == Pimple.Thumb.LEFT else half.end.x
	var inner := half.end.x if side == Pimple.Thumb.LEFT else half.position.x
	# The marker's center stays inside the track's rounded ends.
	var inset := TRACK_HEIGHT / 2.0
	outer += inset if side == Pimple.Thumb.LEFT else -inset
	inner -= inset if side == Pimple.Thumb.LEFT else -inset
	if pimple.current_motion() == Balancing.Motion.SQUEEZE:
		return lerpf(outer, inner, t)
	return lerpf(inner, outer, t)


## Track of one half (LEFT or RIGHT).
func _half_rect(side: Pimple.Thumb) -> Rect2:
	var track := track_rect()
	var center := _rect.get_center().x
	var width := center - CENTER_GAP - track.position.x
	if side == Pimple.Thumb.LEFT:
		return Rect2(track.position.x, track.position.y, width, track.size.y)
	return Rect2(center + CENTER_GAP, track.position.y, width, track.size.y)


func _draw() -> void:
	draw_set_transform(_shake_offset())
	_draw_panel()
	if pimple == null:
		_draw_idle()
	else:
		for side: Pimple.Thumb in [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]:
			_draw_half(side)
			_draw_thumb(side)
		_draw_icon(Vector2(_rect.get_center().x, track_rect().get_center().y))
		for side: Pimple.Thumb in [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]:
			_draw_marker(side)
		for side: Pimple.Thumb in [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]:
			_draw_way(side)
		_draw_word()
		_draw_footer()
	draw_set_transform(Vector2.ZERO)


func _draw_panel() -> void:
	var fill := Style.CREAM
	if pimple == null:
		fill = Style.CREAM.lerp(Style.GREY, 0.25)
	if _flash_time < FLASH_TIME:
		var light := Style.GREEN_LIGHT if _flash_good else Style.RED_LIGHT
		fill = fill.lerp(light, 1.0 - _flash_time / FLASH_TIME)
	draw_style_box(Style.panel(fill), _rect)


## Idle: both thumbs muted, an empty track, the hint in muted letters.
func _draw_idle() -> void:
	var track := track_rect()
	var center := _rect.get_center().x
	draw_style_box(Style.pill(Color(Style.GREY, 0.45), int(TRACK_HEIGHT / 2.0)), track)
	draw_circle(Vector2(center, track.get_center().y), CENTER_GAP - 4.0, Style.CREAM)
	_draw_round_icon(Vector2(center, track.get_center().y), Color(Pimple.RIPE_COLOR, 0.5), 0.5)
	for side: Pimple.Thumb in [Pimple.Thumb.LEFT, Pimple.Thumb.RIGHT]:
		Style.draw_thumb(self, _thumb_center(side), THUMB_SIZE, _letter(side), 0.45)
	var word_center := Vector2(center, _rect.position.y + PAD + WORD_ROW / 2.0)
	Style.draw_text(self, word_center, IDLE_WORD, IDLE_SIZE, Style.MUTED, Style.CREAM, 6)


func _letter(side: Pimple.Thumb) -> String:
	return "L" if side == Pimple.Thumb.LEFT else "R"


func _thumb_center(side: Pimple.Thumb) -> Vector2:
	var y := track_rect().get_center().y
	var x := _rect.position.x + PAD + THUMB_ZONE / 2.0
	if side == Pimple.Thumb.RIGHT:
		x = _rect.end.x - PAD - THUMB_ZONE / 2.0
	return Vector2(x, y)


## Thumb travel on `side`, as drawn (smoothed).
func _travel(side: Pimple.Thumb) -> float:
	return _shown.x if side == Pimple.Thumb.LEFT else _shown.y


## +1 if moving `side`'s thumb in the step's direction moves its marker right.
func _forward(side: Pimple.Thumb) -> float:
	return signf(travel_x(side, 10.0) - travel_x(side, 0.0))


## A zone of the track between travel `from` and `to` on `side`, rounded where it
## meets the track's ends.
func _zone(side: Pimple.Thumb, from: float, to: float, color: Color) -> void:
	var half := _half_rect(side)
	var a := travel_x(side, from)
	var b := travel_x(side, to)
	var x0 := minf(a, b)
	var x1 := maxf(a, b)
	var radius := int(TRACK_HEIGHT / 2.0)
	# Zones at the ends reach the track's end (the marker stops short of it).
	if x0 <= half.position.x + radius + 0.5:
		x0 = half.position.x
	if x1 >= half.end.x - radius - 0.5:
		x1 = half.end.x
	var box := Style.pill(color, 0)
	if x0 <= half.position.x:
		box.corner_radius_top_left = radius
		box.corner_radius_bottom_left = radius
	if x1 >= half.end.x:
		box.corner_radius_top_right = radius
		box.corner_radius_bottom_right = radius
	draw_style_box(box, Rect2(x0, half.position.y, x1 - x0, half.size.y))


func _draw_half(side: Pimple.Thumb) -> void:
	var half := _half_rect(side)
	var radius := int(TRACK_HEIGHT / 2.0)
	var span := pimple.green_max * TRAVEL_SPAN
	var back := -BACK_SPAN * span
	var balancing := pimple.balancing
	if pimple.phase == Pimple.Phase.RETURN:
		draw_style_box(Style.pill(Style.BLUE_LIGHT, radius), half)
		var home := absf(_side_travel(side)) < balancing.rest_travel
		var pulse := 0.6 + 0.4 * sin(_time * 7.0)
		var band := Style.GREEN if home else Color(Style.BLUE, pulse)
		_zone(side, back, balancing.rest_travel, band)
	elif pimple.is_active(side):
		draw_style_box(Style.pill(Color.WHITE, radius), half)
		_zone(side, back, balancing.rest_travel, Style.GREY)
		_zone(side, pimple.green_max, span, Style.RED)
		var green_in := _side_travel(side) >= pimple.green_min
		green_in = green_in and _side_travel(side) < pimple.green_max
		if green_in:
			_zone(side, pimple.green_min, pimple.green_max, Style.GREEN_LIGHT)
			var filled := lerpf(pimple.green_min, pimple.green_max, pimple.dwell_fraction)
			_zone(side, pimple.green_min, filled, Style.GREEN)
		else:
			var pulse := 0.5 + 0.5 * sin(_time * 6.0)
			_zone(
				side, pimple.green_min, pimple.green_max, Style.GREEN.lerp(Color.WHITE, 0.3 * pulse)
			)
		draw_style_box(_outline(Style.GLOW, radius + 4, 5), half.grow(4.0))
	else:
		draw_style_box(Style.pill(Style.GREY, radius), half)
		Style.draw_text(
			self, half.get_center(), STILL_WORD, STILL_SIZE, Style.MUTED, Color.WHITE, 0
		)


## The big moving arrow on top of `side`'s half: the way into green while that
## thumb is due and not there yet, the way back while going back.
func _draw_way(side: Pimple.Thumb) -> void:
	var balancing := pimple.balancing
	var travel_now := _side_travel(side)
	if pimple.phase == Pimple.Phase.RETURN:
		if absf(travel_now) >= balancing.rest_travel:
			var from := maxf(travel_now, balancing.rest_travel * 2.0)
			_draw_moving_arrow(side, from, 0.0, Style.BLUE)
	elif pimple.is_active(side) and travel_now < pimple.green_min:
		var color := Style.SQUEEZE if _is_squeeze() else Style.PULL
		var from := maxf(travel_now, 0.0)
		_draw_moving_arrow(side, from, (pimple.green_min + pimple.green_max) / 2.0, color)


func _is_squeeze() -> bool:
	return pimple.current_motion() == Balancing.Motion.SQUEEZE


## The real (not smoothed) travel on `side`, for what the zones say.
func _side_travel(side: Pimple.Thumb) -> float:
	return travel.x if side == Pimple.Thumb.LEFT else travel.y


static func _outline(color: Color, radius: int, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	return box


## A big arrow on `side` gliding from just past travel `from` (the marker) toward
## `to`, again and again.
func _draw_moving_arrow(side: Pimple.Thumb, from: float, to: float, color: Color) -> void:
	var t := fmod(_time * 1.2, 1.0)
	var b := travel_x(side, to)
	var a := travel_x(side, from)
	var direction := signf(b - a)
	a += direction * (MARKER_RADIUS + 30.0)
	# Close to the goal the start would pass it and the arrow would point back.
	if (b - a) * direction <= 0.0:
		return
	var x := lerpf(a, b, 0.2 + 0.8 * t)
	var alpha := sin(PI * t)
	var y := _half_rect(side).get_center().y
	_draw_arrow(Vector2(x, y), direction, Color(color, alpha), alpha)


## An arrow with its tip at `tip`, pointing right (`direction` 1) or left (-1).
func _draw_arrow(tip: Vector2, direction: float, color: Color, alpha: float) -> void:
	var length := 52.0
	var head := 26.0
	var tail := tip - Vector2(direction * length, 0)
	var base := tip - Vector2(direction * head, 0)
	var points := PackedVector2Array(
		[tip, base + Vector2(0, -head * 0.95), base + Vector2(0, head * 0.95)]
	)
	var outline := Color(Style.OUTLINE, alpha)
	draw_line(tail, base, outline, 18.0)
	draw_polyline(points + PackedVector2Array([tip]), outline, 6.0, true)
	draw_line(tail, base + Vector2(direction, 0), color, 11.0)
	draw_colored_polygon(points, color)


## The thumb symbol at the end of `side`: glowing and bobbing when due, grey with
## a lock when it has to hold still, blue while going back.
func _draw_thumb(side: Pimple.Thumb) -> void:
	var center := _thumb_center(side)
	var letter := _letter(side)
	if pimple.phase == Pimple.Phase.RETURN:
		var home := absf(_side_travel(side)) < pimple.balancing.rest_travel
		var ring := Style.GREEN if home else Style.BLUE
		draw_circle(center, THUMB_SIZE * 0.62, Color(ring, 0.35))
		Style.draw_thumb(self, center, THUMB_SIZE, letter)
	elif pimple.is_active(side):
		var bob := sin(_time * 9.0) * 7.0 * _forward(side)
		var glow := 0.75 + 0.25 * sin(_time * 9.0)
		draw_circle(center, THUMB_SIZE * 0.66, Color(Style.GLOW, 0.55 * glow))
		Style.draw_thumb(self, center + Vector2(bob, 0), THUMB_SIZE, letter)
	else:
		Style.draw_thumb(self, center, THUMB_SIZE, letter, 1.0, Style.GREY)
		_draw_lock(center + Vector2(THUMB_SIZE * 0.32, -THUMB_SIZE * 0.3))


## A small padlock: hold this thumb still.
func _draw_lock(center: Vector2) -> void:
	var body := Rect2(center - Vector2(13, 6), Vector2(26, 20))
	draw_arc(center + Vector2(0, -6), 8.0, PI, TAU, 12, Style.OUTLINE, 9.0, true)
	draw_arc(center + Vector2(0, -6), 8.0, PI, TAU, 12, Style.MUTED, 4.0, true)
	var box := Style.pill(Style.OUTLINE, 6)
	draw_style_box(box, body.grow(3.0))
	draw_style_box(Style.pill(Style.GLOW.darkened(0.1), 4), body)
	draw_circle(center + Vector2(0, 4), 3.0, Style.OUTLINE)


func _draw_marker(side: Pimple.Thumb) -> void:
	var value := _travel(side)
	var real := _side_travel(side)
	var center := Vector2(travel_x(side, value), _half_rect(side).get_center().y)
	var color := Color.WHITE
	if pimple.phase == Pimple.Phase.RETURN:
		color = Style.GREEN if absf(real) < pimple.balancing.rest_travel else Color.WHITE
	elif not pimple.is_active(side):
		color = Style.RED if absf(real) >= pimple.balancing.still_travel else Color("eeeae5")
	elif real >= pimple.green_max:
		color = Style.RED
	elif real >= pimple.green_min:
		color = Style.GREEN
	draw_circle(center + Vector2(0, 3), MARKER_RADIUS + 5.0, Style.SHADOW)
	draw_circle(center, MARKER_RADIUS + 4.0, Style.OUTLINE)
	draw_circle(center, MARKER_RADIUS, color)
	draw_circle(center + Vector2(-6, -7), 5.0, Color(1, 1, 1, 0.6))


## The pimple in the middle, drawn small in the look of its type.
func _draw_icon(center: Vector2) -> void:
	draw_circle(center, CENTER_GAP - 2.0, Style.OUTLINE)
	draw_circle(center, CENTER_GAP - 6.0, Style.CREAM)
	match pimple.kind:
		Pimple.Kind.PULL:
			draw_set_transform(center + _shake_offset(), 0.0, Vector2(1.45, 0.62))
			draw_circle(Vector2.ZERO, 22.0, Style.OUTLINE)
			draw_circle(Vector2.ZERO, 19.0, Pimple.PULL_COLOR)
			draw_set_transform(_shake_offset())
			draw_line(center - Vector2(14, 0), center + Vector2(14, 0), Pimple.PULL_CORE, 6.0)
		Pimple.Kind.DEEP:
			var loose := pimple.current_motion() == Balancing.Motion.PULL
			_draw_round_icon(center, Pimple.DEEP_LOOSE_COLOR if loose else Pimple.DEEP_COLOR)
		Pimple.Kind.BOSS:
			_draw_round_icon(center, Pimple.BOSS_COLOR)
		_:
			_draw_round_icon(center, Pimple.RIPE_COLOR)


func _draw_round_icon(center: Vector2, color: Color, alpha: float = 1.0) -> void:
	draw_circle(center, 23.0, Color(Style.OUTLINE, alpha))
	draw_circle(center, 20.0, color)
	draw_circle(center + Vector2(0, -4), 9.0, Color(Pimple.RIPE_HEAD, alpha))


func _draw_word() -> void:
	var text := word()
	var center := Vector2(_rect.get_center().x, _rect.position.y + PAD + WORD_ROW / 2.0 + 2.0)
	var color := Style.BLUE if text == RETURN_WORD else Style.OUTLINE
	Style.draw_text(self, center, text, WORD_SIZE, color, Color.WHITE, 12)


## One dot per step (green: done, glowing ring: now), plasters for the mistakes:
## three slots that fill up (the third crushes it), the boss only shows those it has.
func _draw_footer() -> void:
	var y := _rect.end.y - PAD - 22.0
	var count := pimple.steps_total()
	var gap := 32.0
	var center_x := _rect.get_center().x
	for i in count:
		var center := Vector2(center_x + (i - (count - 1) / 2.0) * gap, y)
		var now := i == pimple.steps_done
		if now:
			draw_circle(center, 16.0, Color(Style.GLOW, 0.8))
		draw_circle(center, 11.0, Style.OUTLINE)
		draw_circle(center, 8.0, Style.GREEN if i < pimple.steps_done else Color.WHITE)
	var slots := pimple.balancing.mistakes_to_crush
	if pimple.kind == Pimple.Kind.BOSS:
		slots = mini(pimple.mistakes, 3)
	var right := _rect.end.x - PAD - 30.0
	for i in slots:
		var center := Vector2(right - (slots - 1 - i) * 46.0, y)
		_draw_plaster(center, i < pimple.mistakes)


## A small plaster (a mistake) or its faint outline (a mistake still to spare).
func _draw_plaster(center: Vector2, used: bool) -> void:
	draw_set_transform(center + _shake_offset(), -0.6)
	var strip := Rect2(-20, -8, 40, 16)
	if used:
		draw_style_box(Style.pill(Style.OUTLINE, 9), strip.grow(2.5))
		draw_style_box(Style.pill(Color("f2c88f"), 8), strip)
		draw_style_box(Style.pill(Color("fbe3c2"), 4), Rect2(-7, -6, 14, 12))
		for dot: Vector2 in [Vector2(-13, -2), Vector2(-13, 3), Vector2(13, -2), Vector2(13, 3)]:
			draw_circle(dot, 1.4, Color(Style.OUTLINE, 0.5))
	else:
		draw_style_box(Style.pill(Color(Style.GREY, 0.6), 8), strip)
	draw_set_transform(_shake_offset())


## Sideways offset of the whole bar while it shakes after a mistake.
func _shake_offset() -> Vector2:
	if _flash_good or _flash_time >= SHAKE_TIME:
		return Vector2.ZERO
	return Vector2(sin(_flash_time * 60.0) * SHAKE * (1.0 - _flash_time / SHAKE_TIME), 0)
