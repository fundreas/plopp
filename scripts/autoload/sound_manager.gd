extends Node
## Plays sounds by name (PLAN.md 5.3): pop, ouch_small, ouch_big, fail, win,
## scream (a sore spot touched, phase 4) and relief (after a clean pop, phase 6).
## The file is looked up as assets/sounds/<name>.ogg, .wav or .mp3. If there is
## none, play() does nothing, without an error, so recordings can be dropped in later.

const SOUND_DIR := "res://assets/sounds/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const PLAYER_COUNT := 6

## Looked-up streams by name; null means there is no file for that name.
var _streams: Dictionary[String, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for i in PLAYER_COUNT:
		var player := AudioStreamPlayer.new()
		player.name = "Player%d" % i
		add_child(player)
		_players.append(player)


func play(sound_name: String) -> void:
	var stream := get_stream(sound_name)
	if stream == null:
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.play()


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
