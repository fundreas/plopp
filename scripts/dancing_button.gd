class_name DancingButton
extends Button
## A menu button with a colour of its own, a drawn symbol before its label, that
## dances like a figure in an old cartoon: it squashes and stretches on its feet in
## a steady beat and sways from side to side. While it is held down it ducks and
## stands still. The label is drawn here (`label`), the Button's own text is empty.

enum Symbol { PLAY, HELP }

## Beats per second of the bounce; the sway takes two beats.
const BEAT := 1.9
## How far it stretches (share of its size) and sways (radians).
const STRETCH := 0.055
const SWAY := 0.045
## How flat it ducks while held down.
const DUCK := 0.1
## How fast it follows (per second): soft, like rubber.
const FOLLOW := 14.0
const HOVER_LIGHTER := 0.12
const PRESSED_DARKER := 0.15
## The symbol's height as a share of the button's, and the gap to the label (px).
const SYMBOL_SHARE := 0.44
const GAP := 22.0
## The button's face sits above its thick bottom border.
const FACE_SHIFT := Vector2(0.0, -4.0)

## The button's colour, its symbol and its label.
@export var fill: Color = Style.RED
@export var symbol: Symbol = Symbol.PLAY
@export var label: String = ""
## Where in the beat it starts (0 to 1), so neighbours do not move alike.
@export_range(0.0, 1.0) var offbeat: float = 0.0

var _time := 0.0
var _stretch := 0.0


func _ready() -> void:
	_colour("normal", fill)
	_colour("hover", fill.lightened(HOVER_LIGHTER))
	_colour("pressed", fill.darkened(PRESSED_DARKER))
	_time = offbeat / BEAT


func _process(delta: float) -> void:
	_time += delta
	var beat := _time * BEAT * TAU
	var held := is_pressed()
	# The bounce is sharper upwards than downwards, like a hop.
	var wanted := -DUCK if held else STRETCH * (absf(sin(beat / 2.0)) * 2.0 - 1.0)
	_stretch = lerpf(_stretch, wanted, minf(1.0, FOLLOW * delta))
	# It stands on its bottom edge. A container resets scale and rotation whenever
	# it sorts its children; the next frame sets them again.
	pivot_offset = Vector2(size.x / 2.0, size.y)
	scale = Vector2(1.0 - _stretch, 1.0 + _stretch)
	rotation = 0.0 if held else SWAY * sin(beat / 2.0)


func _draw() -> void:
	var font_size := get_theme_font_size("font_size")
	var side := size.y * SYMBOL_SHARE
	var width := side + GAP + Style.text_width(label, font_size)
	var left := (size.x - width) / 2.0
	var middle := size.y / 2.0 + FACE_SHIFT.y
	var center := Vector2(left + side / 2.0, middle)
	match symbol:
		Symbol.PLAY:
			_draw_play(center, side)
		Symbol.HELP:
			_draw_help(center, side)
	var text_center := Vector2(left + side + GAP + (width - side - GAP) / 2.0, middle)
	Style.draw_text(self, text_center, label, font_size, Color.WHITE, Style.OUTLINE, 10)


## A triangle pointing right.
func _draw_play(center: Vector2, side: float) -> void:
	var half := side / 2.0
	var outer := [Vector2(-0.8, -1.12), Vector2(1.12, 0.0), Vector2(-0.8, 1.12)]
	var inner := [Vector2(-0.56, -0.7), Vector2(0.7, 0.0), Vector2(-0.56, 0.7)]
	for shape: Array in [outer, inner]:
		var points := PackedVector2Array()
		for point: Vector2 in shape:
			points.append(center + point * half)
		draw_colored_polygon(points, Style.OUTLINE if shape == outer else Style.CREAM)


## A question mark in a disc.
func _draw_help(center: Vector2, side: float) -> void:
	draw_circle(center, side * 0.58, Style.OUTLINE)
	draw_circle(center, side * 0.58 - 5.0, Style.CREAM)
	Style.draw_text(self, center, "?", int(side * 0.9), Style.OUTLINE, Color.WHITE, 0)


## The theme's box for `state` in another colour.
func _colour(state: String, colour: Color) -> void:
	var box := get_theme_stylebox(state).duplicate() as StyleBoxFlat
	if box == null:
		return
	box.bg_color = colour
	add_theme_stylebox_override(state, box)
