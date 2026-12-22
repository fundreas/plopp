class_name Character
extends Control
## The face: shows the mood for the Aua level, shakes on pain and holds the
## pimples. Positions use normalized image coordinates (0 to 1), so a new image
## with the same aspect ratio needs no code change (PLAN.md 5.2).

enum Mood { NEUTRAL, TWITCH, CRY }

const SHAKE_TIME := 0.3
const SHAKE_STRENGTH := 14.0
const ZONE_COLORS: Array[Color] = [
	Color(0.2, 0.5, 1.0),
	Color(0.1, 0.75, 0.3),
	Color(0.95, 0.55, 0.1),
	Color(0.7, 0.3, 0.9),
	Color(0.9, 0.2, 0.4),
]

var mood: Mood = Mood.NEUTRAL
var debug_overlay_visible: bool = false

var _level: LevelData
var _balancing: Balancing
var _shake_tween: Tween

@onready var _rig: Control = %Rig
@onready var _face: TextureRect = %Face
@onready var _pimples: Node2D = %Pimples
@onready var _overlay: Control = %DebugOverlay


func _ready() -> void:
	_overlay.draw.connect(_draw_overlay)


func setup(level: LevelData, balancing: Balancing) -> void:
	_level = level
	_balancing = balancing
	_face.texture = level.face_neutral
	mood = Mood.NEUTRAL
	set_debug_overlay(balancing.debug_overlay)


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
	if wanted == mood:
		return
	mood = wanted
	match mood:
		Mood.NEUTRAL:
			_face.texture = _level.face_neutral
		Mood.TWITCH:
			_face.texture = _level.face_twitch
		Mood.CRY:
			_face.texture = _level.face_cry


func shake() -> void:
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps := 5
	for i in steps:
		var strength := SHAKE_STRENGTH * (1.0 - float(i) / steps)
		var offset := Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * strength
		_shake_tween.tween_property(_rig, "position", offset, SHAKE_TIME / (steps + 1))
	_shake_tween.tween_property(_rig, "position", Vector2.ZERO, SHAKE_TIME / (steps + 1))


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
