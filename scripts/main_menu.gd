extends Control
## Main menu: title and the "Spielen" button, which opens the level select. The
## button press is also the first user interaction the browser needs for audio.

@onready var _play_button: Button = %PlayButton


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)


func _on_play_pressed() -> void:
	GameState.go_to_level_select()
