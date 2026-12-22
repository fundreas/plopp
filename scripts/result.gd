extends Control
## Result screen: reason, points, stars and the buttons "Nochmal" and "Menü".

const STAR_OUTER := 58.0
const STAR_INNER := 25.0
const STAR_GAP := 150.0
const STAR_ON := Color("ffc93c")
const STAR_OFF := Color(0.29, 0.17, 0.11, 0.18)
const STAR_OUTLINE := Color("4a2c1d")

@onready var _title: Label = %Title
@onready var _score: Label = %Score
@onready var _stars: Control = %Stars
@onready var _again_button: Button = %AgainButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	match GameState.last_end_reason:
		Game.EndReason.DONE:
			_title.text = "Geschafft!"
		Game.EndReason.TIME_UP:
			_title.text = "Zeit um!"
		Game.EndReason.FLED:
			_title.text = "Er ist geflüchtet!"
	_score.text = "%d Punkte" % GameState.last_score
	_stars.draw.connect(_draw_stars)
	_again_button.pressed.connect(GameState.start_game)
	_menu_button.pressed.connect(GameState.go_to_menu)


func _draw_stars() -> void:
	var center := _stars.size / 2.0
	for i in 3:
		var star_center := center + Vector2((i - 1) * STAR_GAP, 0)
		var points := _star_points(star_center)
		_stars.draw_colored_polygon(points, STAR_ON if i < GameState.last_stars else STAR_OFF)
		points.append(points[0])
		_stars.draw_polyline(points, STAR_OUTLINE, 6.0, true)


func _star_points(center: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := STAR_OUTER if i % 2 == 0 else STAR_INNER
		points.append(center + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * radius)
	return points
