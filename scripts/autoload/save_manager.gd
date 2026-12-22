extends Node
## Best score and best stars per level id (PLAN.md sections 2 and 6), stored in
## user://save.json (in the browser that ends up in IndexedDB):
##   {"version": 1, "levels": {"face": {"best_score": 2350, "best_stars": 2}}}
## A missing, empty or broken file means a fresh start, without errors or warnings.

const VERSION := 1
const DEFAULT_PATH := "user://save.json"

## Tests point this to their own file before the first access (see reload()).
var save_path: String = DEFAULT_PATH

## Level id -> {"best_score": int, "best_stars": int}.
var _levels: Dictionary[String, Dictionary] = {}
var _loaded: bool = false


func best_score(level_id: String) -> int:
	_ensure_loaded()
	return _levels.get(level_id, {}).get("best_score", 0)


func best_stars(level_id: String) -> int:
	_ensure_loaded()
	return _levels.get(level_id, {}).get("best_stars", 0)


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
	_loaded = false


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_levels = _read()


func _read() -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	if not FileAccess.file_exists(save_path):
		return result
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK:
		return result
	var data: Variant = json.data
	if not data is Dictionary:
		return result
	var version: Variant = data.get("version")
	if not _is_number(version) or version != VERSION:
		return result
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
	file.store_string(JSON.stringify({"version": VERSION, "levels": _levels}, "\t"))
	file.close()


static func _is_number(value: Variant) -> bool:
	return value is int or value is float
