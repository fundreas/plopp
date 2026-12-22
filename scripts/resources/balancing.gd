class_name Balancing
extends Resource
## All balancing values in one place (PLAN.md section 3.5).
## The values that count are the ones in data/balancing.tres.

## What the thumbs do in a step (PLAN.md phase 4): push toward the pimple or pull away.
enum Motion { SQUEEZE, PULL }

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
## A step finished on an unripe pimple.
@export var aua_unripe: float = 10.0
@export var aua_burst: float = 8.0
@export var aua_decay_per_second: float = 2.0
## Aua level from which the face twitches.
@export var aua_twitch_from: float = 35.0
## Aua level from which the face cries.
@export var aua_cry_from: float = 70.0

@export_group("Points")
## A pop without mistakes, times the combo multiplier (squeeze and pull pimples).
@export var points_clean: int = 100
## The same for the deep one and the boss.
@export var points_deep: int = 200
@export var points_boss: int = 500
## A pop after mistakes gets this part of the base points, without multiplier.
@export var messy_points_factor: float = 0.5
## Added when a pimple bursts by itself (negative).
@export var points_burst: int = -50
## Multiplier gain per clean pop already in the streak.
@export var combo_step: float = 0.5
@export var combo_max: float = 4.0

@export_group("Grip")
## A grip starts when two fingers are down, their midpoint is at most this far (px)
## from a pimple...
@export var grip_max_center_distance: float = 90.0
## ...or from the boss...
@export var grip_max_center_distance_boss: float = 120.0
## ...and the fingers are at least this far apart (px).
@export var grip_min_finger_distance: float = 100.0
## A squeeze step needs room: the thumbs have to land at least this far apart (px).
@export var squeeze_min_finger_distance: float = 280.0
## Seconds a single finger rests on a pimple before the hint "Zwei Daumen!".
@export var lone_finger_hint_time: float = 0.5

@export_group("Thumb steps")
## Thumb travel (px, along the line from where it went down to the pimple) below
## which a thumb is back in its rest range.
@export var rest_travel: float = 15.0
## The green zone of the active thumb: from green_min (inclusive) to green_max
## (exclusive). From green_max on it is red: pressed too hard.
@export var green_min: float = 45.0
@export var green_max: float = 85.0
## The boss's narrower green zone.
@export var boss_green_min: float = 55.0
@export var boss_green_max: float = 80.0
## The thumb that has to hold still makes a mistake from this travel on (either way).
@export var still_travel: float = 30.0
## Seconds the active marker(s) must stay in green for the step to count.
@export var step_dwell_time: float = 0.12
## Steps of the deep one and the boss, in order. The last step is always both thumbs.
## (Squeeze and pull pimples take their step count from the level.)
@export var deep_motions: Array[Motion] = [Motion.SQUEEZE, Motion.SQUEEZE, Motion.PULL, Motion.PULL]
@export var boss_motions: Array[Motion] = [
	Motion.SQUEEZE, Motion.SQUEEZE, Motion.SQUEEZE, Motion.PULL, Motion.PULL, Motion.PULL
]
## The bar spells the step out ("Links!", "Rechts!", "Beide!") for this many
## pimples per round (counted when first gripped).
@export var cue_pimples: int = 3

@export_group("Mistakes")
## Marker in the red zone.
@export var aua_too_hard: float = 12.0
## The thumb that should hold still moved.
@export var aua_wrong_thumb: float = 6.0
## The mistake that crushes a pimple (not the boss), instead of its own Aua.
@export var mistakes_to_crush: int = 3
@export var points_crush: int = -50
@export var aua_crush: float = 15.0

@export_group("Sore spots")
## Seconds a sore spot (left by a burst or crushed pimple) stays before it heals.
@export var sore_spot_time: float = 15.0
## A finger going down within this distance (px) of a sore spot touches it.
@export var sore_spot_radius: float = 48.0
@export var points_sore: int = -100
@export var aua_sore: float = 20.0
## Seconds the face cries after a sore spot was touched, whatever the Aua meter says.
@export var scream_time: float = 1.5

@export_group("Blackhead")
## A blackhead is swiped out: touch it and move the finger at least this far (px)...
@export var blackhead_swipe_distance: float = 90.0
## ...within this many seconds after it started moving. Released without a swipe,
## or moved too slowly, it hurts. A finger resting still does not run the clock.
@export var blackhead_swipe_time: float = 0.6
## Movement (px) from where the finger went down that starts the swipe clock.
@export var blackhead_swipe_start: float = 15.0
## Flat points for a swiped blackhead (no multiplier, the combo stays as it is).
@export var points_blackhead: int = 75
@export var aua_no_swipe: float = 5.0

@export_group("Marks")
## Seconds the red spot of a pop with mistakes stays...
@export var spot_time: float = 4.0
## ...before it fades out over this many seconds.
@export var spot_fade_time: float = 2.0

@export_group("Debug")
## Shows the spawn zones over the face from the start (key D toggles it).
@export var debug_overlay: bool = false


## Multiplier for a clean pop that follows `streak` clean pops in a row.
func combo_multiplier(streak: int) -> float:
	return minf(1.0 + combo_step * streak, combo_max)
