class_name Character
extends Control
## The figure (face, back or chest): shows the mood for the Aua level, shakes on
## pain, twitches sideways on levels that want it, and holds the pimples. It plays
## along (phase 6): it squints (the twitch image) while a pimple's irritation rises
## and breathes out after a clean pop (neutral image, a short swell). Positions
## use normalized image coordinates (0 to 1), so a new image with the same aspect
## ratio needs no code change (PLAN.md 5.2).

enum Mood { NEUTRAL, TWITCH, CRY }

const SHAKE_TIME := 0.3
const SHAKE_STRENGTH := 14.0
## How much the figure swells when it breathes out with relief.
const RELIEF_SWELL := 0.025
const ZONE_COLORS: Array[Color] = [
	Color(0.2, 0.5, 1.0),
	Color(0.1, 0.75, 0.3),
	Color(0.95, 0.55, 0.1),
	Color(0.7, 0.3, 0.9),
	Color(0.9, 0.2, 0.4),
]

var mood: Mood = Mood.NEUTRAL
## Seconds the face still cries after a scream, whatever the Aua level says.
var scream_left: float = 0.0
## Seconds it still squints (twitch image, or cry if the mood is cry).
var squint_left: float = 0.0
## Seconds it still breathes out with relief (neutral image).
var relief_left: float = 0.0
var debug_overlay_visible: bool = false

## Current sideways offset of a twitch (the pimples move with it).
var twitch_offset: Vector2 = Vector2.ZERO

var _level: LevelData
var _balancing: Balancing
var _rng: RandomNumberGenerator
var _shake_tween: Tween
var _shake_offset: Vector2 = Vector2.ZERO
## Seconds until the next twitch starts.
var _twitch_wait: float = 0.0
## Seconds into the current twitch, negative while there is none.
var _twitch_time: float = -1.0
var _twitch_direction: float = 1.0

@onready var _rig: Control = %Rig
@onready var _face: TextureRect = %Face
@onready var _pimples: Node2D = %Pimples
@onready var _overlay: Control = %DebugOverlay


func _ready() -> void:
	_overlay.draw.connect(_draw_overlay)


func setup(level: LevelData, balancing: Balancing, rng: RandomNumberGenerator) -> void:
	_level = level
	_balancing = balancing
	_rng = rng
	_face.texture = level.image_neutral
	mood = Mood.NEUTRAL
	scream_left = 0.0
	squint_left = 0.0
	relief_left = 0.0
	twitch_offset = Vector2.ZERO
	_twitch_time = -1.0
	if has_twitch():
		_twitch_wait = _rng.randf_range(level.twitch_interval_min, level.twitch_interval_max)
	_update_rig()
	set_debug_overlay(balancing.debug_overlay)


func has_twitch() -> bool:
	return _level.twitch_interval_max > 0.0


func is_twitching() -> bool:
	return _twitch_time >= 0.0


## Seconds until the next twitch starts (0 while one is running, INF without twitches).
func next_twitch_in() -> float:
	if not has_twitch():
		return INF
	return 0.0 if is_twitching() else _twitch_wait


## Moves the scream and the twitch forward. The game calls this from its advance().
func advance(delta: float) -> void:
	var shown := shown_mood()
	scream_left = maxf(scream_left - delta, 0.0)
	squint_left = maxf(squint_left - delta, 0.0)
	var breathing := relief_left > 0.0
	relief_left = maxf(relief_left - delta, 0.0)
	if shown_mood() != shown:
		_show_mood()
	if breathing:
		_update_rig()
	if not has_twitch():
		return
	if is_twitching():
		_twitch_time += delta
		if _twitch_time >= _level.twitch_duration:
			_twitch_time = -1.0
			twitch_offset = Vector2.ZERO
			_twitch_wait = _rng.randf_range(_level.twitch_interval_min, _level.twitch_interval_max)
		else:
			# Out and back in one smooth arc.
			var arc := sin(PI * _twitch_time / _level.twitch_duration)
			twitch_offset = Vector2(_twitch_direction * _level.twitch_distance * arc, 0)
	else:
		_twitch_wait -= delta
		if _twitch_wait <= 0.0:
			_twitch_time = 0.0
			_twitch_direction = -1.0 if _rng.randf() < 0.5 else 1.0
	_update_rig()


func pimple_layer() -> Node2D:
	return _pimples


## Rectangle the face image actually covers, in the pimple layer's coordinates.
func image_rect() -> Rect2:
	var frame := _face.size
	var texture_size := _face.texture.get_size() if _face.texture else frame
	var fit := minf(frame.x / texture_size.x, frame.y / texture_size.y)
	var shown := texture_size * fit
	return Rect2(_face.position + (frame - shown) / 2.0, shown)


func normalized_to_local(point: Vector2) -> Vector2:
	var rect := image_rect()
	return rect.position + point * rect.size


func set_aua(aua: float) -> void:
	var wanted := Mood.NEUTRAL
	if aua >= _balancing.aua_cry_from:
		wanted = Mood.CRY
	elif aua >= _balancing.aua_twitch_from:
		wanted = Mood.TWITCH
	if wanted != mood:
		mood = wanted
		_show_mood()


## Cries for `seconds`, whatever the Aua level (a sore spot was touched).
func scream(seconds: float) -> void:
	scream_left = maxf(scream_left, seconds)
	_show_mood()


## Squints for at least `seconds` (a pimple's irritation is rising); ends relief.
func squint(seconds: float) -> void:
	squint_left = maxf(squint_left, seconds)
	relief_left = 0.0
	_show_mood()


## Breathes out with relief for `seconds` (a clean pop).
func relieve(seconds: float) -> void:
	relief_left = seconds
	squint_left = 0.0
	_show_mood()


## The image on screen: the cry while screaming; squinting (at least the twitch
## image); neutral while relieved; else the one for the mood.
func shown_mood() -> Mood:
	if scream_left > 0.0:
		return Mood.CRY
	if squint_left > 0.0:
		return Mood.CRY if mood == Mood.CRY else Mood.TWITCH
	if relief_left > 0.0:
		return Mood.NEUTRAL
	return mood


func _show_mood() -> void:
	match shown_mood():
		Mood.NEUTRAL:
			_face.texture = _level.image_neutral
		Mood.TWITCH:
			_face.texture = _level.image_twitch
		Mood.CRY:
			_face.texture = _level.image_cry


func shake(strength: float = SHAKE_STRENGTH) -> void:
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps := 5
	var step_time := SHAKE_TIME / (steps + 1)
	var from := _shake_offset
	for i in steps:
		var amount := strength * (1.0 - float(i) / steps)
		var offset := Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * amount
		_shake_tween.tween_method(_set_shake_offset, from, offset, step_time)
		from = offset
	_shake_tween.tween_method(_set_shake_offset, from, Vector2.ZERO, step_time)


func _set_shake_offset(offset: Vector2) -> void:
	_shake_offset = offset
	_update_rig()


## Shake and twitch both move the rig (image and pimples) and add up; relief
## swells it a little around its middle, once.
func _update_rig() -> void:
	var swell := 0.0
	if relief_left > 0.0 and _balancing:
		var t := 1.0 - relief_left / maxf(_balancing.relief_time, 0.001)
		swell = RELIEF_SWELL * sin(PI * t)
	_rig.scale = Vector2.ONE * (1.0 + swell)
	_rig.position = _shake_offset + twitch_offset - size * swell / 2.0


func toggle_debug_overlay() -> void:
	set_debug_overlay(not debug_overlay_visible)


func set_debug_overlay(on: bool) -> void:
	debug_overlay_visible = on
	_overlay.visible = on
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	if _level == null:
		return
	var font := ThemeDB.fallback_font
	_overlay.draw_rect(image_rect(), Color(1, 1, 1, 0.8), false, 3.0)
	var index := 0
	for zone_name in _level.spawn_zones:
		var zone: Rect2 = _level.spawn_zones[zone_name]
		var color: Color = ZONE_COLORS[index % ZONE_COLORS.size()]
		var top_left := normalized_to_local(zone.position)
		var rect := Rect2(top_left, normalized_to_local(zone.end) - top_left)
		_overlay.draw_rect(rect, Color(color, 0.35))
		_overlay.draw_rect(rect, color, false, 3.0)
		var label_pos := rect.position + Vector2(4, -8)
		_overlay.draw_string_outline(
			font, label_pos, zone_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color.BLACK
		)
		_overlay.draw_string(font, label_pos, zone_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, color)
		index += 1
