extends Control
## Main menu: title, the "Spielen" button (the tutorial the first time, then the
## level select) and "So geht's" (the tutorial again). The first button press is
## also the user interaction the browser needs for audio.

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
