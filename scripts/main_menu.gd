extends Control
## Main menu: title, the "Spielen" button (the tutorial the first time, then the
## level select), "So geht's" (the tutorial again) and the sound switch in the
## corner (a speaker, struck through while off), which is kept in the save. The
## first button press is also the user interaction the browser needs for audio.

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton
@onready var _sound_button: SoundButton = %SoundButton


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
	_sound_button.pressed.connect(_on_sound_pressed)
	SoundManager.muted = SaveManager.muted()
	_show_sound()


func _on_sound_pressed() -> void:
	SaveManager.set_muted(not SaveManager.muted())
	SoundManager.muted = SaveManager.muted()
	_show_sound()


func _show_sound() -> void:
	_sound_button.muted = SoundManager.muted
