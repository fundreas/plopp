extends Control
## Level select: one big button per level from data/levels/levels.tres, with best
## stars and best score. Locked levels are greyed out and show a lock.

const LEVEL_BUTTON_SCENE := preload("res://scenes/level_button.tscn")

@onready var _level_buttons: VBoxContainer = %LevelButtons
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	for i in GameState.levels.size():
		var level := GameState.levels[i]
		var button: LevelButton = LEVEL_BUTTON_SCENE.instantiate()
		button.name = "Level_" + level.id
		_level_buttons.add_child(button)
		button.show_level(
			level.title,
			SaveManager.best_stars(level.id),
			SaveManager.best_score(level.id),
			GameState.is_unlocked(i)
		)
		button.pressed.connect(GameState.start_level.bind(i))
	_back_button.pressed.connect(GameState.go_to_menu)
