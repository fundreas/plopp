class_name DancingButton
extends Button
## A menu button with a colour of its own that dances like a figure in an old
## cartoon: it squashes and stretches on its feet in a steady beat and sways from
## side to side. While it is held down it ducks and stands still.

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

## The button's colour.
@export var fill: Color = Style.RED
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


## The theme's box for `state` in another colour.
func _colour(state: String, colour: Color) -> void:
	var box := get_theme_stylebox(state).duplicate() as StyleBoxFlat
	if box == null:
		return
	box.bg_color = colour
	add_theme_stylebox_override(state, box)
