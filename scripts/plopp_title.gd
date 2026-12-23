class_name PloppTitle
extends Control
## The game's title: "Plopp" in big cream letters that hop one after the other, with a
## ripe pimple in place of the "o" that breathes and trembles now and then. As a node
## (the main menu) it fills its width; the splash draws the same title with the static
## functions and throws the letters away when its pimple pops.

const TITLE := "Plopp"
## Which letter of the title is the pimple.
const PIMPLE_LETTER := 2
## The pimple's radius as a share of the font size.
const PIMPLE_RADIUS := 0.3
## How far below the title's middle it sits (share of the font size): where an "o" would.
const PIMPLE_DROP := 0.1
## The letters' outline as a share of the font size.
const OUTLINE := 0.113
## Beats per second of the letters' bounce and how high they hop (share of the font size).
const BEAT := 1.6
const HOP := 0.07
## How much the pimple breathes (share of its radius) and trembles (px).
const BREATH := 0.07
const TREMBLE := 2.0
## Drops flying off when it bursts.
const DROPS := 14

## The biggest font size; the title shrinks to fit the node's width.
@export var font_size: int = 190

var _time := 0.0


func _ready() -> void:
	# Taps go through to what is behind (the menu's background pimples).
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var layout := layout_for(size.x, size.y / 2.0, font_size, 1.0)
	draw_letters(self, layout, _time, -1.0)
	draw_pimple(self, layout.centers[PIMPLE_LETTER], layout.radius, _time)


## Sizes and places for the title, centered in `width` with its middle at `middle_y`,
## at most `width_share` of the width wide: {font_size, radius, centers}.
static func layout_for(
	width: float, middle_y: float, biggest: int, width_share: float
) -> Dictionary:
	var font := ThemeDB.fallback_font
	var widths: Array[float] = []
	var total := 0.0
	for index in TITLE.length():
		var letter_width := PIMPLE_RADIUS * biggest * 2.0
		if index != PIMPLE_LETTER:
			letter_width = (
				font.get_string_size(TITLE[index], HORIZONTAL_ALIGNMENT_LEFT, -1, biggest).x
			)
		widths.append(letter_width)
		total += letter_width
	var scale_by := minf(1.0, width * width_share / total)
	var x := (width - total * scale_by) / 2.0
	var centers: Array[Vector2] = []
	for index in widths.size():
		var center := Vector2(x + widths[index] * scale_by / 2.0, middle_y)
		if index == PIMPLE_LETTER:
			center.y += PIMPLE_DROP * biggest * scale_by
		centers.append(center)
		x += widths[index] * scale_by
	return {
		"font_size": biggest * scale_by,
		"radius": PIMPLE_RADIUS * biggest * scale_by,
		"centers": centers,
	}


## The letters (not the pimple). They hop in the beat, one after the other; with
## `thrown` from 0 to 1 they fly away from the pimple instead (-1: not thrown).
static func draw_letters(
	canvas: CanvasItem, layout: Dictionary, time: float, thrown: float
) -> void:
	for index in TITLE.length():
		if index != PIMPLE_LETTER:
			_draw_letter(canvas, index, layout, time, thrown)


static func _draw_letter(
	canvas: CanvasItem, index: int, layout: Dictionary, time: float, thrown: float
) -> void:
	var font := ThemeDB.fallback_font
	var letter := TITLE[index]
	var size_now: float = layout.font_size
	var at: Vector2 = layout.centers[index]
	var turn := 0.0
	var squash := Vector2.ONE
	if thrown >= 0.0:
		var away: Vector2 = at - layout.centers[PIMPLE_LETTER]
		at += away.normalized() * 260.0 * ease(thrown, 0.4)
		at += Vector2(0.0, -90.0 * sin(PI * thrown))
		turn = signf(away.x) * thrown * 0.9
	else:
		var phase := fposmod(time * BEAT - index * 0.18, 1.0)
		var hop := sin(PI * minf(phase * 2.0, 1.0))
		at.y -= HOP * size_now * hop
		squash = Vector2(1.0 - 0.05 * hop, 1.0 + 0.07 * hop)
		turn = sin(time * BEAT * PI - index) * 0.03
	var font_px := int(size_now)
	var text_size := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px)
	var origin := Vector2(-text_size.x / 2.0, font.get_ascent(font_px) - text_size.y / 2.0)
	var outline := int(OUTLINE * size_now)
	canvas.draw_set_transform(at + Vector2(0.0, 0.045 * size_now), turn, squash)
	canvas.draw_string_outline(
		font, origin, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, outline, Style.SHADOW
	)
	canvas.draw_set_transform(at, turn, squash)
	canvas.draw_string_outline(
		font, origin, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, outline, Style.OUTLINE
	)
	canvas.draw_string(font, origin, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px, Style.CREAM)
	canvas.draw_set_transform(Vector2.ZERO)


## The "o": a ripe pimple that breathes, trembles now and then and wants out.
static func draw_pimple(
	canvas: CanvasItem, center: Vector2, base_radius: float, time: float
) -> void:
	var breath := sin(time * BEAT * PI)
	var radius := base_radius * (1.0 + BREATH * breath)
	var at := center
	# Every few seconds it trembles as if it could not wait.
	if fposmod(time, 2.6) > 2.0:
		at += Vector2(sin(time * 61.0), cos(time * 47.0)) * TREMBLE
	var edge := maxf(base_radius * 0.1, 4.0)
	canvas.draw_circle(at, radius * 1.5, MenuBackground.HALO)
	canvas.draw_circle(at + Vector2(0.0, edge), radius + edge, Style.SHADOW)
	canvas.draw_circle(at, radius + edge, Style.OUTLINE)
	canvas.draw_circle(at, radius, MenuBackground.MOUND_RIPE)
	canvas.draw_circle(at + Vector2(0.0, -radius * 0.08), radius * 0.86, Color("f4806f"))
	var head := radius * (0.46 + 0.05 * breath)
	canvas.draw_circle(at, head + edge * 0.7, Style.OUTLINE)
	canvas.draw_circle(at, head, MenuBackground.HEAD)
	canvas.draw_circle(at + Vector2(-0.16, -0.18) * radius, head * 0.3, Color(1.0, 1.0, 1.0, 0.75))
	canvas.draw_circle(
		at + Vector2(-0.55, -0.55) * radius, radius * 0.13, Color(1.0, 1.0, 1.0, 0.85)
	)


## The pimple bursts: its yellow content spreads from `center` until, at `share` 1, it
## covers everything within `reach`, with drops flying ahead.
static func draw_burst(
	canvas: CanvasItem, center: Vector2, radius: float, share: float, reach: float
) -> void:
	var spread := radius + (reach - radius) * ease(share, 2.2)
	canvas.draw_circle(center, spread + 14.0, Style.OUTLINE)
	canvas.draw_circle(center, spread, MenuBackground.HEAD)
	canvas.draw_circle(center, spread * 0.82, MenuBackground.HEAD.lightened(0.25))
	for index in DROPS:
		var way := Vector2.from_angle(TAU * index / DROPS + 0.2)
		var far := radius * (1.5 + (3.5 + index % 3) * ease(share, 0.5))
		var drop := radius * 0.2 * (1.0 - 0.6 * share)
		canvas.draw_circle(center + way * (spread + far) * 0.6, drop + 4.0, Style.OUTLINE)
		canvas.draw_circle(center + way * (spread + far) * 0.6, drop, MenuBackground.HEAD)
