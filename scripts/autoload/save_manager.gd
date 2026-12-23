extends Node
## Best score and best stars per level id (PLAN.md sections 2 and 6) and which
## tutorial was seen (phases 5 and 6), stored in user://save.json (in the browser
## that ends up in IndexedDB):
##   {"version": 1, "levels": {"face": {"best_score": 2350, "best_stars": 2}},
##    "tutorial_seen": 2, "intro_seen": true}
## The sound switches and whether the intro was seen (INTRO_PLAN.md) are kept in the
## browser's localStorage instead, and in the file only outside a browser.
## "tutorial_seen" is the version of the tutorial last seen. A missing, empty or
## broken file means a fresh start, without errors or warnings. Files from before
## phase 5 have no "tutorial_seen" (not seen); phase 5 wrote `true`, which counts
## as version 1: such a player gets the rewritten tutorial once.

const VERSION := 1
## The tutorial's version: raise it when the tutorial is rewritten, so everyone
## sees the new one once.
const TUTORIAL_VERSION := 2
const DEFAULT_PATH := "user://save.json"
## The two sound switches (keys in the save file and in the browser's localStorage).
const MUSIC := "music"
const EFFECTS := "effects"
## Whether the intro was played (key in the save file and in the browser's localStorage).
const INTRO_SEEN := "intro_seen"
## The browser's localStorage can be switched off (private mode): then both stay on.
const WEB_GET := (
	"(() => { try { return localStorage.getItem('%s'); }" + " catch (e) { return null; } })()"
)
const WEB_SET := "(() => { try { localStorage.setItem('%s', '%s'); } catch (e) {} })()"

## Tests point this to their own file before the first access (see reload()).
var save_path: String = DEFAULT_PATH

## Level id -> {"best_score": int, "best_stars": int}.
var _levels: Dictionary[String, Dictionary] = {}
## Version of the tutorial last seen (0: none).
var _tutorial_seen: int = 0
var _switches: Dictionary[String, bool] = {}
## True once the intro was seen: read from the file (outside a browser) or noted in
## this run (so private mode, with localStorage off, plays it once per start).
var _intro_seen: bool = false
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


## True once the intro was played on this device. In the browser it is the
## localStorage entry INTRO_SEEN ("true"), elsewhere the key of that name in the save.
func intro_seen() -> bool:
	if OS.has_feature("web"):
		return _intro_seen or JavaScriptBridge.eval(WEB_GET % INTRO_SEEN, true) == "true"
	_ensure_loaded()
	return _intro_seen


## Notes that the intro was played. `keep` false notes it for this run only and
## stores nothing (tests: a fresh test save stays missing).
func set_intro_seen(keep: bool = true) -> void:
	if not OS.has_feature("web"):
		_ensure_loaded()
	_intro_seen = true
	if not keep:
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_SET % [INTRO_SEEN, "true"], true)
	else:
		_write()


## A sound switch (MUSIC or EFFECTS): on unless the player switched it off. In the
## browser it is the localStorage entry of that name ("true"/"false"), elsewhere the
## key of that name in the save.
func switch_on(key: String) -> bool:
	if OS.has_feature("web"):
		return JavaScriptBridge.eval(WEB_GET % key, true) != "false"
	_ensure_loaded()
	return _switches.get(key, true)


## Remembers a sound switch.
func set_switch_on(key: String, value: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_SET % [key, "true" if value else "false"], true)
		return
	_ensure_loaded()
	if _switches.get(key, true) != value:
		_switches[key] = value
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
	_switches.clear()
	_intro_seen = false
	_loaded = false


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var data := _read_file()
	_levels = _read_levels(data)
	for key: String in [MUSIC, EFFECTS]:
		var value: Variant = data.get(key)
		_switches[key] = not (value is bool and not value)
	if not OS.has_feature("web"):
		var intro: Variant = data.get(INTRO_SEEN)
		_intro_seen = intro is bool and intro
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
		"version": VERSION,
		"levels": _levels,
		"tutorial_seen": _tutorial_seen,
		MUSIC: switch_on(MUSIC),
		EFFECTS: switch_on(EFFECTS),
		INTRO_SEEN: intro_seen(),
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
