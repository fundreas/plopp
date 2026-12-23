extends Control
## Main menu: title, the "Play" button (the tutorial the first time, then the
## level select), "Tutorial" (the tutorial again), both `DancingButton`s, and the
## two sound switches in the corner (`SoundSwitches`), over the `MenuBackground`. The music starts here; in a browser it sounds from
## the first tap on (audio needs a user interaction there).
## The very first time the intro comes instead, once the install offer is gone (or
## at once without one), and the music only starts when the intro brings the
## player back here.

@onready var _play_button: Button = %PlayButton
@onready var _how_to_button: Button = %HowToButton
@onready var _install_prompt: InstallPrompt = %InstallPrompt


func _ready() -> void:
	_play_button.pressed.connect(GameState.start_playing)
	_how_to_button.pressed.connect(GameState.show_tutorial)
	if not SaveManager.intro_seen():
		# The game's music waits for the end of the intro (which has its own): it is
		# never started before, not paused.
		if _install_prompt.visible:
			_install_prompt.closed.connect(GameState.show_intro, CONNECT_ONE_SHOT)
		else:
			GameState.show_intro.call_deferred()
		return
	# Starts right away; a browser lets it sound from the first tap or key press on.
	SoundManager.play_music("music")
