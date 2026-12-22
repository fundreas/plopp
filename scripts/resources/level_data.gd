class_name LevelData
extends Resource
## One level (PLAN.md section 6). A new level is a new .tres file plus one entry in
## data/levels/levels.tres, not new code.

## Key for the save file. Keep it when the title changes, or the best values are lost.
@export var id: String = ""
@export var title: String = ""

@export_group("Character")
## Images for the three reactions. All of them need the same aspect ratio (3:4 portrait).
@export var image_neutral: Texture2D
@export var image_twitch: Texture2D
@export var image_cry: Texture2D
## The figure jerks sideways every twitch_interval_min to _max seconds (0: never),
## twitch_distance px and back within twitch_duration seconds. Pimples move with it.
@export var twitch_interval_min: float = 0.0
@export var twitch_interval_max: float = 0.0
@export var twitch_distance: float = 40.0
@export var twitch_duration: float = 0.6

@export_group("Pimples")
## Pimples worked by pushing the thumbs in, and by pulling them out. Keep the two
## roughly equal.
@export var squeeze_count: int = 5
@export var pull_count: int = 5
@export var blackhead_count: int = 0
@export var deep_count: int = 0
## Bosses spawn after every other pimple of the level.
@export var boss_count: int = 1
## Multiplies the ripening stage times (unripe, ripe, overripe). Below 1 ripens faster.
@export var ripen_time_factor: float = 1.0
## Share of squeeze and pull pimples that grew unevenly: one side is thicker and
## has a lead in side pressure, picked per pimple between uneven_lead_min and _max.
## The deep one and the boss always grew unevenly (and shift during the work).
@export var uneven_share: float = 0.33
@export var uneven_lead_min: float = 0.2
@export var uneven_lead_max: float = 0.35

@export_group("Spawning")
## Spawn zones in normalized image coordinates (0 to 1, relative to the image),
## keyed by the name the debug overlay shows.
@export var spawn_zones: Dictionary[String, Rect2] = {}
## Minimum distance between pimples, as a fraction of the image width. The boss
## keeps more distance, as its touch area is bigger.
@export var min_pimple_distance: float = 0.19
## Pimples on the screen when the round starts.
@export var pimples_at_start: int = 1
## Most pimples on the screen at once (blackheads and the boss count). A new one
## comes only when there is room, and no sooner than refill_delay seconds after
## the last one appeared or went away.
@export var max_pimples_on_screen: int = 2
@export var refill_delay: float = 2.0

@export_group("Rules")
## Seconds until the level ends.
@export var time_limit: float = 120.0
## Points needed for 1, 2 and 3 stars.
@export var star_thresholds: PackedInt32Array = PackedInt32Array([800, 1500, 2200])


func pimple_total() -> int:
	return squeeze_count + pull_count + blackhead_count + deep_count + boss_count


## The kinds in spawn order: everything but the boss shuffled, the boss last.
func spawn_order(rng: RandomNumberGenerator) -> Array[Pimple.Kind]:
	var order: Array[Pimple.Kind] = []
	for i in squeeze_count:
		order.append(Pimple.Kind.SQUEEZE)
	for i in pull_count:
		order.append(Pimple.Kind.PULL)
	for i in blackhead_count:
		order.append(Pimple.Kind.BLACKHEAD)
	for i in deep_count:
		order.append(Pimple.Kind.DEEP)
	# Fisher-Yates with the game's generator, so a seed gives the same round.
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := order[i]
		order[i] = order[j]
		order[j] = swap
	for i in boss_count:
		order.append(Pimple.Kind.BOSS)
	return order


func stars_for(score: int) -> int:
	var stars := 0
	for threshold in star_thresholds:
		if score >= threshold:
			stars += 1
	return stars
