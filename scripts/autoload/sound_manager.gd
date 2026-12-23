extends Node
## Plays sounds by name (PLAN.md 5.3): pop, ouch_small, ouch_big, fail, win,
## scream (a sore spot touched, phase 4) and relief (after a clean pop, phase 6).
## The file is looked up as assets/sounds/<name>.ogg, .wav or .mp3. If there is
## none, play() does nothing, without an error, so recordings can be dropped in later.
## play_music() loops one file quietly under the sounds, across scene changes.
## Music and effects each have a switch (music_on, effects_on).

const SOUND_DIR := "res://assets/sounds/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const PLAYER_COUNT := 6
const MUSIC_VOLUME_DB := -14.0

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

## Looked-up streams by name; null means there is no file for that name.
var _streams: Dictionary[String, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _music_player: AudioStreamPlayer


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


## Stops every sound and the music. Nothing may still be playing when the engine shuts
## down (the streams would leak), so scripts that quit on their own call this first.
func stop_all() -> void:
	for player in _players:
		player.stop()
	_music_player.stop()


func play(sound_name: String) -> void:
	var stream := get_stream(sound_name)
	if stream == null or not effects_on:
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.play()


## Starts the looping background music, or leaves it running if it already plays.
func play_music(music_name: String) -> void:
	var stream := get_stream(music_name)
	if stream == null or (_music_player.playing and _music_player.stream == stream):
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	else:
		stream.set("loop", true)
	_music_player.stream = stream
	_music_player.play()
	_pause_music()


## True while the music is audible (started and not switched off).
func is_music_playing() -> bool:
	return _music_player.playing and not _music_player.stream_paused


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
