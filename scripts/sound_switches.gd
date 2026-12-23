class_name SoundSwitches
extends HBoxContainer
## The two sound switches side by side (main menu and pause dialog): the screaming
## face for the effects and the speaker for the music, struck through while off.
## A tap flips the switch, remembers it (SaveManager) and applies it (SoundManager).

const BUTTON_SIZE := Vector2(120, 120)

var _buttons: Dictionary[String, IconButton] = {}


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	_add("Effects", SaveManager.EFFECTS, IconButton.Kind.EFFECTS)
	_add("Music", SaveManager.MUSIC, IconButton.Kind.MUSIC)
	visibility_changed.connect(_apply)
	_apply()


func _add(button_name: String, key: String, kind: IconButton.Kind) -> void:
	var button := IconButton.new()
	button.name = button_name
	button.kind = kind
	button.custom_minimum_size = BUTTON_SIZE
	button.pressed.connect(_toggle.bind(key))
	add_child(button)
	_buttons[key] = button


func _toggle(key: String) -> void:
	SaveManager.set_switch_on(key, not SaveManager.switch_on(key))
	_apply()


func _apply() -> void:
	SoundManager.music_on = SaveManager.switch_on(SaveManager.MUSIC)
	SoundManager.effects_on = SaveManager.switch_on(SaveManager.EFFECTS)
	_buttons[SaveManager.MUSIC].crossed = not SoundManager.music_on
	_buttons[SaveManager.EFFECTS].crossed = not SoundManager.effects_on
