extends Node
## Best score and best stars per level id (PLAN.md sections 2 and 6) and which
## tutorial was seen (phases 5 and 6), stored in user://save.json (in the browser
## that ends up in IndexedDB):
##   {"version": 1, "levels": {"face": {"best_score": 2350, "best_stars": 2}},
##    "tutorial_seen": 2}
## "tutorial_seen" is the version of the tutorial last seen. A missing, empty or
## broken file means a fresh start, without errors or warnings. Files from before
## phase 5 have no "tutorial_seen" (not seen); phase 5 wrote `true`, which counts
## as version 1: such a player gets the rewritten tutorial once.

const VERSION := 1
## The tutorial's version: raise it when the tutorial is rewritten, so everyone
## sees the new one once.
const TUTORIAL_VERSION := 2
const DEFAULT_PATH := "user://save.json"
## The browser's localStorage can be switched off (private mode): then the sound stays on.
const WEB_SOUND_GET := (
	"(() => { try { return localStorage.getItem('sound'); }" + " catch (e) { return null; } })()"
)
const WEB_SOUND_SET := "(() => { try { localStorage.setItem('sound', '%s'); } catch (e) {} })()"

## Tests point this to their own file before the first access (see reload()).
var save_path: String = DEFAULT_PATH

## Level id -> {"best_score": int, "best_stars": int}.
var _levels: Dictionary[String, Dictionary] = {}
## Version of the tutorial last seen (0: none).
var _tutorial_seen: int = 0
var _sound: bool = true
var _loaded: bool = false


func best_score(level_id: String) -> int:
	_ensure_loaded()
	return _levels.get(level_id, {}).get("best_score", 0)


func best_stars(level_id: String) -> int:
	_ensure_loaded()
	return _levels.get(level_id, {}).get("best_stars", 0)


## True if the current tutorial was seen (an older one does not count).
func tutorial_seen() -> bool:
	_ensure_loaded()
	return _tutorial_seen >= TUTORIAL_VERSION


## Notes that the tutorial was seen (finished or skipped) and writes the file.
func set_tutorial_seen() -> void:
	_ensure_loaded()
	if _tutorial_seen < TUTORIAL_VERSION:
		_tutorial_seen = TUTORIAL_VERSION
		_write()


## The sound switch: on unless the player switched it off. In the browser it is the
## localStorage entry "sound" ("true"/"false"), elsewhere the key "sound" of the save.
func sound_on() -> bool:
	if OS.has_feature("web"):
		return JavaScriptBridge.eval(WEB_SOUND_GET, true) != "false"
	_ensure_loaded()
	return _sound


## Remembers the sound switch.
func set_sound_on(value: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_SOUND_SET % ("true" if value else "false"), true)
		return
	_ensure_loaded()
	if _sound != value:
		_sound = value
		_write()


## Keeps the result if it beats the best score or the best stars, and then writes
## the file. Returns true if something was written.
func record(level_id: String, score: int, stars: int) -> bool:
	var old_score := best_score(level_id)
	var old_stars := best_stars(level_id)
	if score <= old_score and stars <= old_stars:
		return false
	_levels[level_id] = {"best_score": maxi(score, old_score), "best_stars": maxi(stars, old_stars)}
	_write()
	return true


## Forgets what is in memory and reads save_path again on the next access.
func reload() -> void:
	_levels.clear()
	_tutorial_seen = 0
	_sound = true
	_loaded = false


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var data := _read_file()
	_levels = _read_levels(data)
	var sound_value: Variant = data.get("sound")
	_sound = not (sound_value is bool and not sound_value)
	var seen: Variant = data.get("tutorial_seen")
	_tutorial_seen = 0
	if seen is bool and seen:
		_tutorial_seen = 1
	elif seen is int or seen is float:
		_tutorial_seen = maxi(int(seen), 0)


## The file's contents if it is a save of this version, else an empty dictionary.
func _read_file() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK:
		return {}
	var data: Variant = json.data
	if not data is Dictionary:
		return {}
	var version: Variant = data.get("version")
	if not _is_number(version) or version != VERSION:
		return {}
	return data


func _read_levels(data: Dictionary) -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	var levels: Variant = data.get("levels")
	if not levels is Dictionary:
		return result
	for level_id: Variant in levels:
		var entry: Variant = levels[level_id]
		if not level_id is String or not entry is Dictionary:
			continue
		var score: Variant = entry.get("best_score")
		var stars: Variant = entry.get("best_stars")
		if not _is_number(score) or not _is_number(stars):
			continue
		result[level_id] = {
			"best_score": maxi(int(score), 0), "best_stars": clampi(int(stars), 0, 3)
		}
	return result


func _write() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Cannot write %s (%s)" % [save_path, FileAccess.get_open_error()])
		return
	var data := {
		"version": VERSION, "levels": _levels, "tutorial_seen": _tutorial_seen, "sound": _sound
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
