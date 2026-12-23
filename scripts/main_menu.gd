extends Control
## Main menu: title, the "Spielen" button (the tutorial the first time, then the
## level select), "So geht's" (the tutorial again) and the two sound switches in
## the corner (`SoundSwitches`). The music starts here; in a browser it sounds from
## the first tap on (audio needs a user interaction there).

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
	# Starts right away; a browser lets it sound from the first tap or key press on.
	SoundManager.play_music("music")
