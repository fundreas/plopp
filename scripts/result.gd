extends Control
## Result screen: title, points, stars and the buttons "Nochmal", "Weiter" (when the
## next level is unlocked) and "Menü" (back to the level select).

@onready var _title: Label = %Title
@onready var _score: Label = %Score
@onready var _stars: StarsView = %Stars
@onready var _again_button: Button = %AgainButton
@onready var _next_button: Button = %NextButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	_title.text = Game.end_title(GameState.last_end_reason, GameState.last_stars)
	_score.text = "%d Punkte" % GameState.last_score
	_stars.filled = GameState.last_stars
	_next_button.visible = GameState.can_continue()
	_again_button.pressed.connect(GameState.start_game)
	_next_button.pressed.connect(GameState.start_next_level)
	_menu_button.pressed.connect(GameState.go_to_level_select)
