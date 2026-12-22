class_name Balancing
extends Resource
## All balancing values in one place (PLAN.md section 3.5).
## The values that count are the ones in data/balancing.tres.

## Result of a release on a ripe or overripe pimple, judged by the pressure.
enum Outcome { TOO_WEAK, PERFECT, TOO_HARD }

@export_group("Pressure")
## Seconds of holding until the pressure goes from 0 to 1.
@export var pressure_fill_time: float = 1.5
## Lowest pressure that counts as perfect (inclusive).
@export var perfect_min: float = 0.60
## Highest pressure that counts as perfect (inclusive).
@export var perfect_max: float = 0.85

@export_group("Ripening")
## Seconds a pimple stays unripe, picked per pimple between min and max.
@export var unripe_time_min: float = 3.0
@export var unripe_time_max: float = 5.0
## Seconds a pimple stays ripe, picked per pimple between min and max.
@export var ripe_time_min: float = 5.0
@export var ripe_time_max: float = 7.0
## Seconds an overripe pimple lasts before it bursts by itself.
@export var overripe_time: float = 3.0

@export_group("Aua")
@export var aua_max: float = 100.0
@export var aua_too_weak: float = 5.0
@export var aua_too_hard: float = 15.0
@export var aua_unripe: float = 10.0
@export var aua_burst: float = 8.0
@export var aua_decay_per_second: float = 2.0
## Aua level from which the face twitches.
@export var aua_twitch_from: float = 35.0
## Aua level from which the face cries.
@export var aua_cry_from: float = 70.0

@export_group("Points")
@export var points_perfect: int = 100
@export var points_too_hard: int = 50
## Added when a pimple bursts by itself (negative).
@export var points_burst: int = -50
## Multiplier gain per perfect pop already in the streak.
@export var combo_step: float = 0.5
@export var combo_max: float = 4.0

@export_group("Blackhead")
## A blackhead is swiped out: touch it and move the finger at least this far (px)...
@export var blackhead_swipe_distance: float = 90.0
## ...within this many seconds. Held longer, or released without a swipe, it hurts.
@export var blackhead_swipe_time: float = 0.6
## Flat points for a swiped blackhead (no multiplier, the combo stays as it is).
@export var points_blackhead: int = 75
@export var aua_no_swipe: float = 5.0

@export_group("Deep one")
## Perfect presses in a row a deep one needs before it pops.
@export var deep_presses: int = 2
## Points (times multiplier) for a perfect press that does not pop it yet.
@export var points_deep_hit: int = 50
## Points (times multiplier) for the perfect press that pops it.
@export var points_deep_pop: int = 200

@export_group("Boss")
## Perfect zone per boss phase: lowest and highest perfect pressure (both inclusive),
## one entry per phase. One perfect press clears a phase. Both lists need the same
## length; it is the number of phases. (Doubles, not Vector2: a float32 0.6 would
## be 0.6000000238 and judge a release at exactly 0.6 too weak.)
@export var boss_perfect_min: PackedFloat64Array = PackedFloat64Array([0.60, 0.65, 0.70])
@export var boss_perfect_max: PackedFloat64Array = PackedFloat64Array([0.85, 0.83, 0.80])
## Points (times multiplier) for every cleared phase, the last one included.
@export var points_boss_phase: int = 150

@export_group("Debug")
## Shows the spawn zones over the face from the start (key D toggles it).
@export var debug_overlay: bool = false


func judge(pressure: float) -> Outcome:
	return judge_in(pressure, perfect_min, perfect_max)


## Judges `pressure` against a perfect zone from `zone_min` to `zone_max` (inclusive).
func judge_in(pressure: float, zone_min: float, zone_max: float) -> Outcome:
	if pressure < zone_min:
		return Outcome.TOO_WEAK
	if pressure <= zone_max:
		return Outcome.PERFECT
	return Outcome.TOO_HARD


func boss_phases() -> int:
	return mini(boss_perfect_min.size(), boss_perfect_max.size())


## Multiplier for a perfect pop that follows `streak` perfect pops in a row.
func combo_multiplier(streak: int) -> float:
	return minf(1.0 + combo_step * streak, combo_max)
