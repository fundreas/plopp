class_name GiftCard
extends RefCounted
## What the splash shows before the very first intro: a Christmas card. On a snowy
## night sky under a string of lights the words fade in letter after letter, then a
## present pops in under them. Opened (the tap), its lid flies off and a warm light
## spreads over the screen. Only drawing: `Splash` owns time and input.

const LINES: Array[String] = ["Ein", "Weihnachtsgeschenk", "von deinem Hase"]
## Font size of each line (the widest shrinks to fit) and its colour.
const SIZES: Array[int] = [66, 84, 66]
const GOLD := Color("ffd76a")
const LINE_WIDTH := 0.88
const LINE_GAP := 104.0
## Where the first line's middle sits (share of the height).
const TEXT_Y := 0.3
## Seconds between two letters, and how long one takes to fade in.
const STAGGER := 0.1
const FADE := 0.6
## How far a letter rises while it fades in (px).
const RISE := 16.0
## Seconds the present takes to pop in after the last letter.
const PRESENT_TIME := 0.6
const PRESENT_SIZE := 170.0
const SKY_TOP := Color("101a3f")
const SKY_BOTTOM := Color("2c2f6b")
const SNOW := Color("eef4ff")
const RED := Color("d8352f")
const BULBS: Array[Color] = [Color("ff5a4f"), Color("ffd24a"), Color("5fd17a"), Color("5ab4ff")]
const FLAKES := 46


## Seconds until every letter is there.
static func text_time() -> float:
	var letters := 0
	for line in LINES:
		letters += line.replace(" ", "").length()
	return (letters - 1) * STAGGER + FADE


## Seconds until the present is there too: from then on it can be opened.
static func reveal_time() -> float:
	return text_time() + PRESENT_TIME


static func present_center(size: Vector2) -> Vector2:
	return Vector2(size.x / 2.0, size.y * TEXT_Y + LINE_GAP * (LINES.size() - 1) + 250.0)


## Draws the card at `time`; `open` is 0 to 1 while the present opens, -1 before.
static func draw(canvas: CanvasItem, size: Vector2, time: float, open: float) -> void:
	var corners := PackedVector2Array(
		[Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	)
	canvas.draw_polygon(corners, PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	_draw_stars(canvas, size, time)
	_draw_hills(canvas, size)
	_draw_snow(canvas, size, time)
	_draw_lights(canvas, size, time)
	_draw_text(canvas, size, time)
	var center := present_center(size)
	var shown := clampf((time - text_time()) / PRESENT_TIME, 0.0, 1.0)
	if shown > 0.0:
		_draw_present(canvas, center, time, shown, maxf(open, 0.0))
	if open > 0.0:
		var spread := size.length() * ease(open, 2.4)
		canvas.draw_circle(center, spread + 18.0, GOLD)
		canvas.draw_circle(center, spread, Style.CREAM)


## A number from 0 to 1 that is always the same for `index`.
static func _noise(index: int, salt: float) -> float:
	return fposmod(sin(index * 12.9898 + salt) * 43758.5453, 1.0)


static func _draw_stars(canvas: CanvasItem, size: Vector2, time: float) -> void:
	for index in 26:
		var at := Vector2(_noise(index, 1.0) * size.x, _noise(index, 2.0) * size.y * 0.7)
		var twinkle := 0.45 + 0.4 * sin(time * (1.0 + _noise(index, 3.0) * 2.0) + index)
		canvas.draw_circle(at, 1.5 + 1.5 * _noise(index, 4.0), Color(1.0, 1.0, 1.0, twinkle))


static func _draw_hills(canvas: CanvasItem, size: Vector2) -> void:
	var ground := size.y
	canvas.draw_circle(Vector2(size.x * 0.15, ground + 380.0), 560.0, Color("c7d5f2"))
	canvas.draw_circle(Vector2(size.x * 0.9, ground + 420.0), 600.0, Color("dbe6fa"))
	canvas.draw_circle(Vector2(size.x * 0.5, ground + 640.0), 760.0, SNOW)


static func _draw_snow(canvas: CanvasItem, size: Vector2, time: float) -> void:
	for index in FLAKES:
		var speed := 34.0 + 60.0 * _noise(index, 5.0)
		var x := _noise(index, 6.0) * size.x + sin(time * 0.8 + index) * 20.0
		var y := fposmod(_noise(index, 7.0) * size.y + time * speed, size.y + 20.0) - 10.0
		var radius := 2.0 + 3.5 * _noise(index, 8.0)
		canvas.draw_circle(
			Vector2(x, y), radius, Color(1.0, 1.0, 1.0, 0.55 + 0.4 * _noise(index, 9.0))
		)


## A string of coloured lights hanging across the top, each bulb glowing in turn.
static func _draw_lights(canvas: CanvasItem, size: Vector2, time: float) -> void:
	var points := PackedVector2Array()
	var bulbs := 9
	var steps := bulbs * 4
	for step in steps + 1:
		var share := float(step) / steps
		var sag := 46.0 * absf(sin(share * PI * 3.0))
		points.append(Vector2(share * size.x, 34.0 + sag))
	canvas.draw_polyline(points, Color("0a1024"), 5.0, true)
	for bulb in bulbs:
		var share := (bulb + 0.5) / bulbs
		var at := Vector2(share * size.x, 34.0 + 46.0 * absf(sin(share * PI * 3.0)) + 18.0)
		var colour := BULBS[bulb % BULBS.size()]
		var glow := 0.5 + 0.5 * sin(time * 2.2 + bulb * 1.9)
		canvas.draw_circle(at, 30.0, Color(colour, 0.1 + 0.22 * glow))
		canvas.draw_circle(at + Vector2(0.0, -13.0), 6.0, Color("0a1024"))
		canvas.draw_circle(at, 13.0, colour.darkened(0.35 * (1.0 - glow)))
		canvas.draw_circle(at + Vector2(-4.0, -4.0), 3.5, Color(1.0, 1.0, 1.0, 0.5 + 0.4 * glow))


## The lines, each letter fading in and rising into place after the one before.
static func _draw_text(canvas: CanvasItem, size: Vector2, time: float) -> void:
	var font := ThemeDB.fallback_font
	var letter_index := 0
	for line_index in LINES.size():
		var line := LINES[line_index]
		var font_size := SIZES[line_index]
		var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if width > size.x * LINE_WIDTH:
			font_size = int(font_size * size.x * LINE_WIDTH / width)
			width = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var colour := GOLD if line_index == 1 else Style.CREAM
		var x := (size.x - width) / 2.0
		var baseline := size.y * TEXT_Y + LINE_GAP * line_index + font.get_ascent(font_size) / 2.0
		for index in line.length():
			var letter := line[index]
			var before := font.get_string_size(
				line.substr(0, index), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
			)
			if letter == " ":
				continue
			var alpha := clampf((time - letter_index * STAGGER) / FADE, 0.0, 1.0)
			letter_index += 1
			if alpha <= 0.0:
				continue
			var at := Vector2(x + before.x, baseline + RISE * (1.0 - ease(alpha, 0.4)))
			canvas.draw_string(
				font,
				at + Vector2(0.0, 5.0),
				letter,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				font_size,
				Color(0.02, 0.04, 0.15, 0.5 * alpha)
			)
			canvas.draw_string(
				font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(colour, alpha)
			)


static func _box(canvas: CanvasItem, rect: Rect2, fill: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = Style.OUTLINE
	box.set_border_width_all(6)
	box.set_corner_radius_all(12)
	box.anti_aliasing = true
	canvas.draw_style_box(box, rect)


## The present: a red box with a golden ribbon and bow in a warm glow. It pops in
## (`shown` 0 to 1), then rocks gently; opening (`open`), the lid flies off.
static func _draw_present(
	canvas: CanvasItem, center: Vector2, time: float, shown: float, open: float
) -> void:
	var grow := ease(shown, 0.35) * (1.0 + 0.25 * sin(PI * shown))
	var rock := sin(time * 2.4) * 0.05 * shown
	var hop := absf(sin(time * 2.4)) * 10.0 * shown
	var half := PRESENT_SIZE / 2.0
	canvas.draw_circle(
		center, PRESENT_SIZE * 1.15 * grow, Color(GOLD, 0.14 + 0.05 * sin(time * 3.0))
	)
	canvas.draw_circle(center, PRESENT_SIZE * 0.8 * grow, Color(GOLD, 0.14))
	_draw_sparkles(canvas, center, time, shown)
	canvas.draw_set_transform(center + Vector2(0.0, -hop), rock, Vector2(grow, grow))
	var body := Rect2(-half, -half * 0.35, PRESENT_SIZE, PRESENT_SIZE * 0.72)
	_box(canvas, body, RED)
	canvas.draw_rect(Rect2(-16.0, body.position.y + 6.0, 32.0, body.size.y - 12.0), GOLD)
	# The lid with the bow lifts off and turns while the present opens.
	var lift := Vector2(90.0 * open, -330.0 * ease(open, 0.5))
	canvas.draw_set_transform(
		center + Vector2(0.0, -hop) + lift.rotated(rock), rock + open * 1.4, Vector2(grow, grow)
	)
	var lid := Rect2(-half - 12.0, -half * 0.35 - 40.0, PRESENT_SIZE + 24.0, 48.0)
	_box(canvas, lid, RED.lightened(0.12))
	canvas.draw_rect(Rect2(-16.0, lid.position.y + 6.0, 32.0, lid.size.y - 12.0), GOLD)
	var knot := Vector2(0.0, lid.position.y - 4.0)
	for side: float in [-1.0, 1.0]:
		var loop := PackedVector2Array(
			[knot, knot + Vector2(side * 62.0, -52.0), knot + Vector2(side * 70.0, 2.0)]
		)
		canvas.draw_colored_polygon(loop, GOLD)
		loop.append(knot)
		canvas.draw_polyline(loop, Style.OUTLINE, 6.0, true)
	canvas.draw_circle(knot, 17.0, Style.OUTLINE)
	canvas.draw_circle(knot, 12.0, GOLD.lightened(0.2))
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_sparkles(canvas: CanvasItem, center: Vector2, time: float, shown: float) -> void:
	for index in 7:
		var angle := TAU * index / 7.0 + time * 0.25
		var twinkle := (0.5 + 0.5 * sin(time * 3.3 + index * 1.7)) * shown
		var at := center + Vector2.from_angle(angle) * PRESENT_SIZE * (0.95 + 0.2 * (index % 2))
		var reach := 16.0 * twinkle
		if reach < 1.0:
			continue
		var points := PackedVector2Array()
		for corner in 8:
			var way := Vector2.from_angle(TAU * corner / 8.0 - PI / 2.0)
			points.append(at + way * (reach if corner % 2 == 0 else reach * 0.35))
		canvas.draw_colored_polygon(points, Color(1.0, 0.97, 0.8, 0.5 + 0.5 * twinkle))
