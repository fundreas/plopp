extends Node
## Plays sounds by name (PLAN.md 5.3): pop, ouch_small, ouch_big, fail, win,
## scream (a sore spot touched, phase 4) and relief (after a clean pop, phase 6).
## The file is looked up as assets/sounds/<name>.ogg, .wav or .mp3. If there is
## none, play() does nothing, without an error, so recordings can be dropped in later.
## play_music() loops one file quietly under the sounds, across scene changes.
## Music and effects each have a switch (music_on, effects_on).
## play_grip() runs the loop `grip` while two thumbs hold a pimple; the game sets
## its pitch and volume every frame and stops it with stop_grip(). It is an effect.
##
## Leaving the page or app (screen off, another app or tab, home screen) silences
## everything until it is back (`away`) and sends `left`, which pauses a running
## round. In the browser a hidden page runs no frames, so the page's own script
## (export preset `html/head_include`) suspends the engine's audio context; here only
## the master bus is muted as well, and the music is never paused or resumed for it
## (a browser would start it a second time).

## The page or app was left (the game pauses its round).
signal left

const SOUND_DIR := "res://assets/sounds/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const PLAYER_COUNT := 6
const MUSIC_VOLUME_DB := -14.0
const GRIP_SOUND := "grip"

## The two switches of the menu. Music off pauses it, so it goes on where it was.
var music_on: bool = true:
	set(value):
		music_on = value
		_pause_music()
## Effects off: play() does nothing, and what is playing stops.
var effects_on: bool = true:
	set(value):
		effects_on = value
		if not value:
			for player in _players:
				player.stop()
			stop_grip()

## True while the page or app is left: nothing is audible.
var away: bool = false
## Pitch and volume (dB) the grip loop was last set to.
var grip_pitch: float:
	get:
		return _grip_player.pitch_scale
var grip_volume_db: float:
	get:
		return _grip_player.volume_db

## Looked-up streams by name; null means there is no file for that name.
var _streams: Dictionary[String, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _music_player: AudioStreamPlayer
var _grip_player: AudioStreamPlayer
var _web_callback: JavaScriptObject = null


func _ready() -> void:
	# Sounds and music go on while a round is paused (the pause dialog has the switches).
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.name = "Player%d" % i
		add_child(player)
		_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Music"
	_music_player.volume_db = MUSIC_VOLUME_DB
	add_child(_music_player)
	_grip_player = AudioStreamPlayer.new()
	_grip_player.name = "Grip"
	add_child(_grip_player)
	if OS.has_feature("web"):
		_web_callback = JavaScriptBridge.create_callback(_on_web_page_event)
		JavaScriptBridge.get_interface("document").addEventListener(
			"visibilitychange", _web_callback
		)
		var window := JavaScriptBridge.get_interface("window")
		window.addEventListener("pagehide", _web_callback)
		window.addEventListener("pageshow", _web_callback)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		set_away(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		set_away(false)


## The page or app was left (true) or is back (false). The browser's and the
## phone's events call this; doing it twice in a row changes nothing.
func set_away(value: bool) -> void:
	if value == away:
		return
	away = value
	AudioServer.set_bus_mute(0, value)
	if value:
		stop_grip()
		left.emit()


## Stops every sound and the music. Nothing may still be playing when the engine shuts
## down (the streams would leak), so scripts that quit on their own call this first.
func stop_all() -> void:
	for player in _players:
		player.stop()
	_music_player.stop()
	stop_grip()


func play(sound_name: String) -> void:
	var stream := get_stream(sound_name)
	if stream == null or not effects_on:
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.play()


## Plays the grip loop at `pitch` (1: as recorded) and `volume_db`, starting it if
## it is not running. Nothing while the effects are off or the page is left.
func play_grip(pitch: float, volume_db: float) -> void:
	var stream := get_stream(GRIP_SOUND)
	if stream == null or not effects_on or away:
		return
	_grip_player.pitch_scale = maxf(pitch, 0.01)
	_grip_player.volume_db = volume_db
	if _grip_player.playing:
		return
	if _grip_player.stream != stream:
		_loop(stream)
		_grip_player.stream = stream
	# In the browser the engine's own loop has a gap and a pitch jump at every turn: the
	# page lets the browser loop the source made during play() (export preset head_include).
	_set_web_loop(true)
	_grip_player.play()
	_set_web_loop(false)


func stop_grip() -> void:
	if _grip_player.playing:
		_grip_player.stop()


func is_grip_playing() -> bool:
	return _grip_player.playing


## Starts the looping background music, or leaves it running if it already plays.
func play_music(music_name: String) -> void:
	var stream := get_stream(music_name)
	if stream == null or (_music_player.playing and _music_player.stream == stream):
		return
	_loop(stream)
	_music_player.stream = stream
	_music_player.play()
	_pause_music()


func _set_web_loop(on: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.ploppLoopStart = %s;" % ("true" if on else "false"))


func _loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	else:
		stream.set("loop", true)


## True while the music is audible (started, not switched off, the page not left).
func is_music_playing() -> bool:
	return _music_player.playing and not _music_player.stream_paused and not away


## How many effect sounds are playing right now.
func active_sounds() -> int:
	return _players.filter(func(player: AudioStreamPlayer) -> bool: return player.playing).size()


## Pauses or resumes the music to fit the switch. Only on a change: a browser starts
## the music a second time when it is told to resume while it is playing.
func _pause_music() -> void:
	if _music_player != null and _music_player.stream_paused == music_on:
		_music_player.stream_paused = not music_on


func has_sound(sound_name: String) -> bool:
	return get_stream(sound_name) != null


func get_stream(sound_name: String) -> AudioStream:
	if not _streams.has(sound_name):
		_streams[sound_name] = _find_stream(sound_name)
	return _streams[sound_name]


func _find_stream(sound_name: String) -> AudioStream:
	for extension in EXTENSIONS:
		var path := SOUND_DIR + sound_name + "." + extension
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


func _on_web_page_event(arguments: Array) -> void:
	var event: JavaScriptObject = arguments[0]
	var document := JavaScriptBridge.get_interface("document")
	set_away(str(event.type) == "pagehide" or str(document.visibilityState) == "hidden")
