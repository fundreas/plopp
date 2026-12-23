extends Control
## Main menu: title, the "Spielen" button (the tutorial the first time, then the
## level select), "So geht's" (the tutorial again) and two sound switches in the
## corner, struck through while off: the speaker for the music, the screaming face
## for the effects (pops, ouches, screams). Both are remembered. The music starts
## here; in a browser it sounds from the first tap on (audio needs a user
## interaction there).

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton
@onready var _music_button: SoundButton = %MusicButton
@onready var _effects_button: SoundButton = %EffectsButton


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
	_music_button.pressed.connect(_toggle.bind(SaveManager.MUSIC))
	_effects_button.pressed.connect(_toggle.bind(SaveManager.EFFECTS))
	_apply_switches()
	# Starts right away; a browser lets it sound from the first tap or key press on.
	SoundManager.play_music("music")


func _toggle(key: String) -> void:
	SaveManager.set_switch_on(key, not SaveManager.switch_on(key))
	_apply_switches()


func _apply_switches() -> void:
	SoundManager.music_on = SaveManager.switch_on(SaveManager.MUSIC)
	SoundManager.effects_on = SaveManager.switch_on(SaveManager.EFFECTS)
	_music_button.muted = not SoundManager.music_on
	_effects_button.muted = not SoundManager.effects_on
