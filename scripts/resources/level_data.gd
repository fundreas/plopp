class_name LevelData
extends Resource
## One level (PLAN.md section 6). A new level is a new .tres file, not new code.

@export var title: String = ""

@export_group("Character")
## Expression images. All of them need the same aspect ratio (3:4 portrait).
@export var face_neutral: Texture2D
@export var face_twitch: Texture2D
@export var face_cry: Texture2D

@export_group("Spawning")
## Spawn zones in normalized image coordinates (0 to 1, relative to the image),
## keyed by the name the debug overlay shows.
@export var spawn_zones: Dictionary[String, Rect2] = {}
## Minimum distance between pimples, as a fraction of the image width.
@export var min_pimple_distance: float = 0.12
@export var pimple_total: int = 10
@export var pimples_at_start: int = 3
## Seconds between two spawns after the start.
@export var spawn_interval: float = 6.0
@export var max_pimples_on_screen: int = 4

@export_group("Rules")
## Seconds until the level ends.
@export var time_limit: float = 75.0
## Points needed for 1, 2 and 3 stars.
@export var star_thresholds: PackedInt32Array = PackedInt32Array([800, 1500, 2200])


func stars_for(score: int) -> int:
	var stars := 0
	for threshold in star_thresholds:
		if score >= threshold:
			stars += 1
	return stars
