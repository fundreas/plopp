class_name Balancing
extends Resource
## All balancing values in one place (PLAN.md section 3.5).
## The values that count are the ones in data/balancing.tres.

## What the thumbs do (PLAN.md phase 6): push toward the pimple or pull away.
enum Motion { SQUEEZE, PULL }

@export_group("Ripening")
## Seconds a pimple stays unripe, picked per pimple between min and max.
@export var unripe_time_min: float = 2.0
@export var unripe_time_max: float = 3.0
## Seconds a pimple stays ripe, picked per pimple between min and max.
@export var ripe_time_min: float = 12.0
@export var ripe_time_max: float = 16.0
## Seconds an overripe pimple lasts before it bursts by itself.
@export var overripe_time: float = 5.0

@export_group("Aua")
@export var aua_max: float = 100.0
@export var aua_burst: float = 8.0
@export var aua_decay_per_second: float = 2.0
## Aua level from which the face twitches.
@export var aua_twitch_from: float = 35.0
## Aua level from which the face cries.
@export var aua_cry_from: float = 70.0

@export_group("Points")
## A clean pop, times the combo multiplier (squeeze and pull pimples).
@export var points_clean: int = 100
## The same for the deep one and the boss.
@export var points_deep: int = 200
@export var points_boss: int = 500
## An irritated pop gets this part of the base points, without multiplier.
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
## A squeeze needs room: the thumbs have to land at least this far apart (px).
@export var squeeze_min_finger_distance: float = 240.0
## Seconds a single finger rests on a pimple before the hint "Zwei Daumen!".
@export var lone_finger_hint_time: float = 0.5

@export_group("Side pressure")
## Thumb travel (px, along the line from where it went down to the pimple) that
## gives full side pressure (1): inward for a squeeze, outward for a pull.
@export var squeeze_full_travel: float = 60.0
@export var pull_full_travel: float = 90.0
## Balanced: the side pressures differ by at most this much (the boss: less).
## Progress only rises while balanced.
@export var balance_limit: float = 0.3
@export var boss_balance_limit: float = 0.2
## Too hard: a side pressure more than this above the progress.
@export var too_hard_margin: float = 0.4
## Seconds the progress needs at least from 0 to 1 (it rises no faster): squeeze
## and pull pimples; the deep one and the boss per section (squeeze, then pull).
@export var give_time: float = 2.0
@export var deep_give_time: float = 2.5
@export var boss_give_time: float = 3.0
## Sections of the deep one and the boss, in order: squeeze until the head is
## out, then pull until it pops.
@export var deep_sections: Array[Motion] = [Motion.SQUEEZE, Motion.PULL]
@export var boss_sections: Array[Motion] = [Motion.SQUEEZE, Motion.PULL]
## Where the content shifts (the thick side moves over to the other side), as a
## share of the whole way (all sections together, 0 to 1).
@export var deep_shifts: Array[float] = [0.7]
@export var boss_shifts: Array[float] = [0.3, 0.75]
## Seconds a shift takes to move the thick side over.
@export var shift_time: float = 3.0

@export_group("Irritation")
## Irritation (0 to 1) rises by (excess x irritation_rate) per second while a
## pimple is worked lopsided (excess: difference over the balance limit) or too
## hard (excess: pressure over progress + too_hard_margin). An excess never counts
## for more than the travel of the thumb that causes it, so the thick side of an
## unevenly grown pimple does not hurt while its thumb rests.
@export var irritation_rate: float = 1.5
## It falls by this much per second while worked well and while not held.
@export var irritation_decay: float = 0.1
## A pop whose irritation stayed below this the whole time is clean.
@export var clean_irritation: float = 0.333333
## Aua for a full irritation (1): the Aua meter rises along with it.
@export var aua_full_irritation: float = 30.0
## At full irritation a pimple (never the boss) is crushed.
@export var points_crush: int = -50
@export var aua_crush: float = 15.0
## "Schief!" and "Nicht so fest!" show the first this many times per round, once
## the pimple has been lopsided or too hard for hint_delay seconds.
@export var hint_count: int = 2
@export var hint_delay: float = 0.3

@export_group("Grip sound")
## While two thumbs hold a pimple the loop `grip` plays. Its pitch (1: as recorded)
## starts at the base of the pimple's motion, rises with the mean side pressure by
## up to grip_pitch_pressure and with the progress by up to grip_pitch_progress.
@export var grip_pitch_squeeze: float = 1.0
@export var grip_pitch_pull: float = 0.8
@export var grip_pitch_pressure: float = 0.6
@export var grip_pitch_progress: float = 0.25
## Its volume (dB) goes from quiet at no pressure to full at full pressure.
@export var grip_volume_quiet_db: float = -24.0
@export var grip_volume_full_db: float = -6.0

@export_group("Figure")
## Seconds the figure breathes out after a clean pop ("Aaah").
@export var relief_time: float = 1.2
## Seconds it keeps squinting after the irritation stopped rising.
@export var squint_hold: float = 0.25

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


## Pitch of the grip sound for `motion`, the mean side `pressure` and the `progress` (0 to 1).
func grip_pitch(motion: Motion, pressure: float, progress: float) -> float:
	var base := grip_pitch_pull if motion == Motion.PULL else grip_pitch_squeeze
	return base + grip_pitch_pressure * pressure + grip_pitch_progress * progress


## Volume (dB) of the grip sound for the mean side `pressure` (0 to 1).
func grip_volume_db(pressure: float) -> float:
	return lerpf(grip_volume_quiet_db, grip_volume_full_db, clampf(pressure, 0.0, 1.0))
