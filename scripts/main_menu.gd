extends Control
## Main menu: title, the "Play" button (the tutorial the first time, then the
## level select), "Tutorial" (the tutorial again), both `DancingButton`s, and the
## two sound switches in the corner (`SoundSwitches`), over the `MenuBackground`. The
## game's music starts here (the splash before it and the intro have none of it).

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
	SoundManager.play_music("music")
