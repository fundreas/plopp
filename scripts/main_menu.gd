extends Control
## Main menu: title, the "Spielen" button (the tutorial the first time, then the
## level select), "So geht's" (the tutorial again) and the sound switch in the
## corner (a speaker, struck through while off), which is remembered. The music
## starts here; in a browser it sounds from the first tap on (audio needs a user
## interaction there).

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton
@onready var _sound_button: SoundButton = %SoundButton


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
	_sound_button.pressed.connect(_on_sound_pressed)
	SoundManager.muted = not SaveManager.sound_on()
	_show_sound()
	# Starts right away; a browser lets it sound from the first tap or key press on.
	SoundManager.play_music("music")


func _on_sound_pressed() -> void:
	SaveManager.set_sound_on(not SaveManager.sound_on())
	SoundManager.muted = not SaveManager.sound_on()
	_show_sound()


func _show_sound() -> void:
	_sound_button.muted = SoundManager.muted
