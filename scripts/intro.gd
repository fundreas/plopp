class_name Intro
extends Control
## The spoken intro (INTRO_PLAN.md): five animated cards, each playing its voice memo
## (assets/sounds/intro_<n>) by itself. While a memo plays there are no buttons; once it
## is over, replay (this memo again) and next (the following card) pop in. Next on the
## last card emits `finished` once. The main menu starts it the very first time
## (GameState.show_intro(), which leads `finished` to GameState.finish_intro()).
##
## With MUSIC_ON the intro's own music loops quietly under all cards (assets/sounds/intro_music,
## through SoundManager like the game's music, so the music switch and leaving the
## page work on it); the menu's music replaces it afterwards.
##
## No clock of its own: advance(delta) drives the memo timer, the buttons, the cross
## fade and the card animations. A memo is over when its length plus a short tail has
## passed in advance() time, not on the player's finished signal (in the Web build the
## sound is a browser sample). A hidden browser page runs no frames and its audio
## stands still too, so both wait together. Outside a browser frames go on while the
## app is left (SoundManager.away): then the memo pauses and nothing moves.

## Next was pressed on the last card.
signal finished

enum Phase { IDLE, WAIT_TAP, MEMO, READY, LEAVING, DONE }

const CARDS: Array[GDScript] = [
	preload("res://scripts/intro/card_hello.gd"),
	preload("res://scripts/intro/card_airport.gd"),
	preload("res://scripts/intro/card_pimple.gd"),
	preload("res://scripts/intro/card_laptop.gd"),
	preload("res://scripts/intro/card_christmas.gd"),
]
## Seconds after the memo's end until the buttons show.
const MEMO_TAIL := 0.3
## How long a card stays without buttons when it has no sound to play.
const MIN_SHOW := 1.5
const FADE_TIME := 0.3
const POP_TIME := 0.25
## The way out after next on the last card: the intro's music turns down while a
## pimple grows over the card (LEAVE_FADE), then it bursts and its content covers the
## screen (LEAVE_BURST); only then the intro is finished.
const LEAVE_FADE := 1.4
const LEAVE_BURST := 0.65
const LEAVE_RADIUS := 120.0
## Whether music plays under the cards: set to false to switch it off.
const MUSIC_ON := true
## That music, well below the voice.
const MUSIC := "intro_music"
const MUSIC_VOLUME_DB := -18.0

## The card that shows (1 to 5; 0 before start()).
var card_number: int:
	get:
		return _number
## True while the card's memo is playing (also while it pauses outside a browser
## because the app was left).
var memo_playing: bool:
	get:
		return _phase == Phase.MEMO and _audible
## True while replay and next show (and can be pressed).
var buttons_shown: bool:
	get:
		return _phase == Phase.READY
## True while card 1 waits for the tap on the play button.
var waiting_for_tap: bool:
	get:
		return _phase == Phase.WAIT_TAP
## The memo stream of the current card (null without a sound file).
var memo_stream: AudioStream:
	get:
		return _player.stream
## The card that shows.
var card: IntroCard:
	get:
		return _card

var _phase := Phase.IDLE
var _number := 0
var _card: IntroCard = null
## The card that fades out under the new one, and how far the fade is.
var _old_card: IntroCard = null
var _fade := 0.0
## Seconds until the memo counts as over, and whether a sound plays.
var _memo_left := 0.0
var _audible := false
## Seconds since the buttons appeared.
var _shown_for := 0.0
## Seconds since next on the last card, and the layer the way out is drawn on.
var _leave_age := 0.0
var _leave_layer: Control = null

@onready var _cards: Control = %Cards
@onready var _buttons: Control = %Buttons
@onready var _replay_button: IconButton = %ReplayButton
@onready var _next_button: IconButton = %NextButton
@onready var _play_button: IconButton = %PlayButton
@onready var _player: AudioStreamPlayer = %MemoPlayer


func _ready() -> void:
	_replay_button.pressed.connect(replay)
	_next_button.pressed.connect(next)
	_play_button.pressed.connect(_on_play_pressed)
	_set_buttons(false)
	_play_button.hide()
	start(needs_tap())


func _process(delta: float) -> void:
	advance(delta)


func _exit_tree() -> void:
	_player.stop()


## True when the memo cannot sound before the player touches the page: only in a
## browser, and only while none of the engine's audio contexts runs yet (after the
## splash's tap one does).
static func needs_tap() -> bool:
	if not OS.has_feature("web"):
		return false
	var running: Variant = JavaScriptBridge.eval(
		(
			"(window.ploppAudio || []).some(function (c) { return c.state === 'running'; })"
			+ " ? 'yes' : 'no'"
		),
		true
	)
	return str(running) != "yes"


## Shows card 1. With `wait_for_tap` its memo waits for the tap on the play button.
func start(wait_for_tap: bool) -> void:
	_player.stop()
	_play_button.hide()
	if MUSIC_ON:
		# In a browser it sounds from the first tap on, like the menu's music.
		SoundManager.play_music(MUSIC, MUSIC_VOLUME_DB)
	_show_card(1, false)
	if wait_for_tap:
		_phase = Phase.WAIT_TAP
		_play_button.show()
	else:
		_play_memo()


## Plays this card's memo again from the start (only while the buttons show).
func replay() -> void:
	if _phase != Phase.READY:
		return
	_play_memo()


## Goes on to the following card, or ends the intro after the last one.
func next() -> void:
	if _phase != Phase.READY:
		return
	_player.stop()
	if _number >= CARDS.size():
		_leave()
		return
	_show_card(_number + 1, true)
	_play_memo()


func advance(delta: float) -> void:
	if not OS.has_feature("web"):
		# In the browser this would start the memo a second time (CLAUDE.md).
		if _player.stream_paused != SoundManager.away:
			_player.stream_paused = SoundManager.away
		if SoundManager.away:
			return
	if _phase == Phase.LEAVING:
		_advance_leaving(delta)
		return
	var left := delta
	if _phase == Phase.MEMO:
		# The part of this step that still belongs to the memo moves the card while
		# it talks; the rest goes on after it (big steps end like small ones).
		var part := minf(left, _memo_left)
		_advance_cards(part)
		_memo_left -= part
		left -= part
		if _memo_left <= 0.0:
			_memo_over()
	if left > 0.0:
		if _phase == Phase.READY:
			_shown_for += left
		_advance_cards(left)
	_update_buttons()


## True while the intro is on its way out (the music fading, the pimple bursting).
func is_leaving() -> bool:
	return _phase == Phase.LEAVING


## Starts the way out: no buttons any more, a layer for the pimple over the card.
func _leave() -> void:
	_phase = Phase.LEAVING
	_leave_age = 0.0
	_set_buttons(false)
	_leave_layer = Control.new()
	_leave_layer.name = "Leave"
	_leave_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leave_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_leave_layer.draw.connect(_draw_leaving)
	add_child(_leave_layer)


func _advance_leaving(delta: float) -> void:
	var before := _leave_age
	_leave_age += delta
	_advance_cards(delta)
	if MUSIC_ON:
		SoundManager.music_level = 1.0 - _leave_age / LEAVE_FADE
	if before < LEAVE_FADE and _leave_age >= LEAVE_FADE:
		SoundManager.play("pop")
	_leave_layer.queue_redraw()
	if _leave_age >= LEAVE_FADE + LEAVE_BURST:
		_phase = Phase.DONE
		finished.emit()


## The pimple growing in the middle of the screen, trembling more and more, then
## its burst.
func _draw_leaving() -> void:
	var center := _leave_layer.size / 2.0
	if _leave_age < LEAVE_FADE:
		var share := _leave_age / LEAVE_FADE
		var shake := Vector2(sin(_leave_age * 61.0), cos(_leave_age * 47.0)) * 7.0 * share * share
		var radius := LEAVE_RADIUS * ease(share, 0.5)
		PloppTitle.draw_pimple(_leave_layer, center + shake, radius, _leave_age)
		return
	var burst := (_leave_age - LEAVE_FADE) / LEAVE_BURST
	PloppTitle.draw_burst(
		_leave_layer, center, LEAVE_RADIUS, minf(burst, 1.0), _leave_layer.size.length()
	)


func _advance_cards(delta: float) -> void:
	if _card != null:
		_card.talking = memo_playing
		_card.advance(delta)
	if _old_card != null:
		_old_card.advance(delta)
		_fade += delta
		if _fade >= FADE_TIME:
			_old_card.queue_free()
			_old_card = null
	if _card != null:
		_card.modulate.a = 1.0 if _old_card == null else clampf(_fade / FADE_TIME, 0.0, 1.0)


func _show_card(number: int, fade: bool) -> void:
	if _old_card != null:
		_old_card.queue_free()
		_old_card = null
	if fade and _card != null:
		_old_card = _card
		_card.talking = false
		_fade = 0.0
	elif _card != null:
		_card.queue_free()
	_number = number
	_card = CARDS[number - 1].new()
	_card.name = "Card%d" % number
	_cards.add_child(_card)
	_card.modulate.a = 0.0 if _old_card != null else 1.0


func _play_memo() -> void:
	_player.stop()
	var stream := SoundManager.get_stream("intro_%d" % _number)
	_player.stream = stream
	_audible = stream != null and SoundManager.effects_on
	if _audible:
		_player.play()
		_memo_left = stream.get_length() + MEMO_TAIL
	else:
		_memo_left = MIN_SHOW
	_phase = Phase.MEMO
	_set_buttons(false)


func _memo_over() -> void:
	_player.stop()
	_phase = Phase.READY
	_shown_for = 0.0
	if _card != null:
		_card.talking = false
	_set_buttons(true)


func _on_play_pressed() -> void:
	if _phase != Phase.WAIT_TAP:
		return
	_play_button.hide()
	_play_memo()


## Shows or hides replay and next; hidden they take no input.
func _set_buttons(shown: bool) -> void:
	_buttons.visible = shown
	_replay_button.disabled = not shown
	_next_button.disabled = not shown
	_update_buttons()


## The buttons pop in: they grow from small with a little overshoot.
func _update_buttons() -> void:
	if not _buttons.visible:
		return
	var t := clampf(_shown_for / POP_TIME, 0.0, 1.0)
	var grow := 1.0 + 2.2 * pow(t - 1.0, 3.0) + 1.2 * pow(t - 1.0, 2.0)
	_buttons.pivot_offset = _buttons.size / 2.0
	_buttons.scale = Vector2.ONE * lerpf(0.5, 1.0, clampf(grow, 0.0, 1.2))
	_buttons.modulate.a = clampf(t * 2.0, 0.0, 1.0)
