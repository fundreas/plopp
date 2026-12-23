class_name IntroCard
extends Control
## One picture of the intro (INTRO_PLAN.md section 2), drawn by code and animated by
## advance(): the background fills the whole visible area, the picture sits centred in
## the 720 x 1280 base area. Every animation is a function of `time` (and of
## `talk_time` for what moves only while the memo plays), so it does not depend on the
## frame rate and loops without a jump. Each card overrides the two _draw_* methods.

## The base area the picture is made for.
const AREA := Vector2(720, 1280)

## Seconds since the card appeared.
var time: float = 0.0
## True while the card's memo is playing (the intro sets it).
var talking: bool = false
## Seconds the memo has been playing on this card (stands still while it does not).
var talk_time: float = 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The face image is drawn much smaller than its size: use its mipmaps.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func advance(delta: float) -> void:
	time += delta
	if talking:
		talk_time += delta
	queue_redraw()


## Where the base area's top left corner is in the card.
func area_offset() -> Vector2:
	return ((size - AREA) / 2.0).round()


## The visible rect in base area coordinates (for backgrounds that fill it).
func visible_rect() -> Rect2:
	return Rect2(-area_offset(), size)


func _draw() -> void:
	draw_set_transform(area_offset())
	_draw_background(visible_rect())
	_draw_picture()
	draw_set_transform(Vector2.ZERO)


## A transform from the base area into the card, for figures drawn with a transform.
func area_transform() -> Transform2D:
	return Transform2D(0.0, area_offset())


## The background over `rect` (base area coordinates; larger than the area on wide
## or tall screens).
func _draw_background(_rect: Rect2) -> void:
	pass


## The picture in base area coordinates.
func _draw_picture() -> void:
	pass


## A blink every few seconds: 1 while the eyes are shut, else 0.
func blink_at(seconds: float, period: float = 3.7) -> float:
	return 1.0 if fmod(seconds, period) > period - 0.13 else 0.0


## How far the mouth is open while the memo plays: syllables in phrases, 0 otherwise.
func mouth_at(seconds: float) -> float:
	if not talking:
		return 0.0
	var syllable := absf(sin(PI * seconds * 4.3))
	var phrase := 0.65 + 0.35 * sin(TAU * seconds * 0.43)
	return syllable * phrase
