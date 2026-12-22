class_name Pimple
extends Node2D
## One pimple (PLAN.md 3.1 and phase 6): ripens by itself and is worked with two
## thumbs, one per side. It has no clock of its own: the game drives it through
## advance(), and input arrives through begin_press(), set_travel(), drag_to() and
## release(). That keeps it testable headless and free of input details: the game
## turns the fingers into a travel per thumb (px toward the pimple for a squeeze,
## away from it for a pull), the pimple owns the rest: side pressure, progress,
## irritation, its uneven growth and shifts, and its look (PimpleLook).
##
## The rules are continuous: each side's pressure follows its thumb; the progress
## rises at a limited rate up to the weaker side while both sides are balanced; a
## lopsided or too hard grip irritates it, and full irritation crushes it.
##
## The pimple types are variants of this one class (`kind`): they differ in their
## sections (squeeze, pull, or squeeze then pull), how fast they give, how much
## lopsidedness they take, whether they ripen, and whether they are swiped instead.

## Popped at full progress; `clean` when the irritation stayed below the clean
## threshold the whole time.
signal popped(clean: bool)
signal failed(reason: FailReason)
signal burst
## Full irritation crushed it (never the boss).
signal crushed
## The irritation went over the clean threshold (once per pimple): no clean pop.
signal irritated
## The irritation rose by `amount` during one advance (the game turns it into Aua).
## The boss keeps sending it at full irritation: it never gets crushed, it hurts.
signal hurt(amount: float)
## A section was done that did not pop it (deep one, boss): the head is out, now pull.
signal section_done(section: int)
## The content started to move over to the other side.
signal shifted

enum Kind { SQUEEZE, PULL, BLACKHEAD, DEEP, BOSS }
## BURST and CRUSHED leave a sore spot behind.
enum State { UNRIPE, RIPE, OVERRIPE, PRESSING, POPPED, BURST, CRUSHED }
## A blackhead was released without a swipe or swiped too slowly.
enum FailReason { NO_SWIPE }

## Touch radius around the center in pixels (thumb-sized, above 96 px across).
const TOUCH_RADIUS := 64.0
## The boss is bigger, so is its touch area.
const BOSS_TOUCH_RADIUS := 100.0
## Target circles for the thumbs: the extra room beyond the squeeze distance (px,
## split on both sides).
const TARGET_EXTRA := 40.0
## A side pressure counts as pushed by its thumb from this much on (arrows, look).
const PUSHING := 0.05
## Rounding room at the edges of the balance limit and the too hard margin.
const EDGE := 0.000001

var balancing: Balancing
var kind: Kind = Kind.SQUEEZE
var state: State = State.UNRIPE
## Ripeness stage underneath while the state is PRESSING.
var stage: State = State.UNRIPE
## True if the pop was clean (only meaningful in state POPPED).
var pop_clean: bool = true
## What the thumbs do, one entry per section: squeeze and pull pimples have one,
## the deep one and the boss squeeze first, then pull.
var sections: Array[Balancing.Motion] = []
## The section in work.
var section: int = 0
## How far the section in work is, 0 to 1 (the head coming out, the pore opening).
## It never falls; kept when the thumbs lift.
var progress: float = 0.0
## 0 to 1. Rises while worked lopsided or too hard, falls slowly otherwise.
var irritation: float = 0.0
## The highest irritation so far: the pop is clean while it stays below the threshold.
var peak_irritation: float = 0.0
## Uneven growth: the side pressure the thick side has on top of its thumb's.
## Positive: the left side is thick; negative: the right one. 0: grown evenly.
## Setting it ends a shift in progress (tests, tutorial).
var lead: float:
	get:
		return _lead
	set(value):
		_lead = value
		_lead_target = value
## Travel of each thumb in the pimple's direction (px), set by the game.
var travel_left: float = 0.0
var travel_right: float = 0.0
## Angle of the line from the left to the right thumb (the look turns with it).
var thumb_angle: float = 0.0
## Where the content shifts, as shares of the whole way still to come.
var shifts: Array[float] = []
## Stops its clock (ripening, and the time a mark or sore spot stays); the
## tutorial uses it so nothing bursts or heals while it explains.
var frozen: bool = false
## Seconds the two target circles for the thumbs still show (thumbs too close for
## a squeeze, or only one thumb on it).
var targets_left: float = 0.0
## True from ripe on (also while held): only then can thumbs grip it.
var ripe: bool:
	get:
		var shown := stage if state == State.PRESSING else state
		return shown == State.RIPE or shown == State.OVERRIPE
## Distance (px) from the pimple to each target circle: half the squeeze distance
## and a little more.
var target_offset: float:
	get:
		return (balancing.squeeze_min_finger_distance + TARGET_EXTRA) / 2.0
## Side pressure of each side, 0 to 1: its thumb's travel over the full travel, plus
## the lead of a thick side. 0 while not held (a thick side keeps its lead).
var pressure_left: float:
	get:
		return _pressure(travel_left, maxf(_lead, 0.0))
var pressure_right: float:
	get:
		return _pressure(travel_right, maxf(-_lead, 0.0))
## The part of each side pressure that its thumb makes (without the lead).
var push_left: float:
	get:
		return _push(travel_left)
var push_right: float:
	get:
		return _push(travel_right)
## Largest difference of the side pressures that still counts as balanced.
var balance_limit: float:
	get:
		return balancing.boss_balance_limit if kind == Kind.BOSS else balancing.balance_limit
## Seconds the progress of one section needs at least.
var give_time: float:
	get:
		match kind:
			Kind.DEEP:
				return balancing.deep_give_time
			Kind.BOSS:
				return balancing.boss_give_time
		return balancing.give_time
## How far the whole pimple is, all sections together (0 to 1).
var total_progress: float:
	get:
		return (section + progress) / maxf(sections.size(), 1)
## True on the last section (the one that pops).
var last_section: bool:
	get:
		return section >= sections.size() - 1
## Held and the side pressures differ by more than the balance limit.
var lopsided: bool:
	get:
		return state == State.PRESSING and _difference() > balance_limit + EDGE
## Held and a pushing thumb is too far ahead of the progress.
var too_hard: bool:
	get:
		return state == State.PRESSING and _hard_excess() > 0.0
## True while the content moves over to the other side.
var shifting: bool:
	get:
		return not is_equal_approx(_lead, _lead_target)
## True during the advance in which the irritation rose (the figure squints).
var irritation_rising: bool:
	get:
		return _rising

var _ripen_factor: float = 1.0
var _stage_time_left: float = 0.0
var _unripe_time: float = 0.0
var _ripe_time: float = 0.0
var _mark_time: float = 0.0
var _lead: float = 0.0
var _lead_target: float = 0.0
var _shift_speed: float = 0.0
var _rising: bool = false
var _look := PimpleLook.new()
## Blackhead swipe: where the finger went down, how far it moved since, and the
## clock that starts once it moves.
var _touch_start: Vector2 = Vector2.ZERO
var _drag: Vector2 = Vector2.ZERO
var _swipe_started: bool = false
var _hold_time: float = 0.0


## `level` gives the ripening factor and how many grow unevenly (none without it).
func setup(
	p_balancing: Balancing,
	rng: RandomNumberGenerator,
	p_kind: Kind = Kind.SQUEEZE,
	level: LevelData = null
) -> void:
	balancing = p_balancing
	kind = p_kind
	_ripen_factor = level.ripen_time_factor if level else 1.0
	_unripe_time = (
		rng.randf_range(balancing.unripe_time_min, balancing.unripe_time_max) * _ripen_factor
	)
	_stage_time_left = _unripe_time
	_ripe_time = rng.randf_range(balancing.ripe_time_min, balancing.ripe_time_max) * _ripen_factor
	_look.setup(rng)
	sections = []
	shifts = []
	match kind:
		Kind.DEEP:
			sections.assign(balancing.deep_sections)
			shifts.assign(balancing.deep_shifts)
		Kind.BOSS:
			sections.assign(balancing.boss_sections)
			shifts.assign(balancing.boss_shifts)
		Kind.PULL:
			sections = [Balancing.Motion.PULL]
		_:
			sections = [Balancing.Motion.SQUEEZE]
	lead = 0.0
	if level and kind != Kind.BLACKHEAD:
		var always := kind == Kind.DEEP or kind == Kind.BOSS
		if always or rng.randf() < level.uneven_share:
			var amount := rng.randf_range(level.uneven_lead_min, level.uneven_lead_max)
			lead = amount if rng.randf() < 0.5 else -amount
	if not _ripens():
		state = State.RIPE
		stage = State.RIPE


## Squeeze, pull and deep ones ripen and burst; blackheads and the boss stay until removed.
func _ripens() -> bool:
	return kind != Kind.BLACKHEAD and kind != Kind.BOSS


## What the thumbs do now: push in (squeeze) or pull out.
func current_motion() -> Balancing.Motion:
	if sections.is_empty():
		return Balancing.Motion.SQUEEZE
	return sections[mini(section, sections.size() - 1)]


## Full side pressure takes this much thumb travel (px) in the current section.
func full_travel() -> float:
	if current_motion() == Balancing.Motion.PULL:
		return balancing.pull_full_travel
	return balancing.squeeze_full_travel


func touch_radius() -> float:
	return BOSS_TOUCH_RADIUS if kind == Kind.BOSS else TOUCH_RADIUS


func is_pressable() -> bool:
	return state == State.UNRIPE or state == State.RIPE or state == State.OVERRIPE


func is_resolved() -> bool:
	return state == State.POPPED or state == State.BURST or state == State.CRUSHED


## True while it is a sore spot (burst or crushed, not healed yet).
func is_sore() -> bool:
	return (
		(state == State.BURST or state == State.CRUSHED) and _mark_time < balancing.sore_spot_time
	)


## Jumps to a ripeness stage with its full duration (used by tests and screenshots).
func set_stage(new_stage: State) -> void:
	state = new_stage
	stage = new_stage
	match new_stage:
		State.UNRIPE:
			_stage_time_left = _unripe_time
		State.RIPE:
			_stage_time_left = _ripe_time
		State.OVERRIPE:
			_stage_time_left = balancing.overripe_time * _ripen_factor
	queue_redraw()


func advance(delta: float) -> void:
	_rising = false
	targets_left = maxf(targets_left - delta, 0.0)
	_look.advance(self, delta)
	queue_redraw()
	match state:
		State.PRESSING:
			if kind == Kind.BLACKHEAD:
				if _swipe_started:
					_hold_time += delta
					if _hold_time > balancing.blackhead_swipe_time:
						_fail_swipe()
			else:
				_work(delta)
		State.UNRIPE, State.RIPE, State.OVERRIPE:
			_soothe(delta)
			if _ripens() and not frozen:
				_stage_time_left -= delta
				if _stage_time_left <= 0.0:
					_next_stage()
		State.POPPED, State.BURST, State.CRUSHED:
			if not frozen:
				_mark_time += delta
				if _mark_time >= _mark_lifetime():
					queue_free()


## One advance of the thumb work: the shift moves on, the progress rises while
## balanced, the irritation rises with the excess or falls.
func _work(delta: float) -> void:
	_lead = move_toward(_lead, _lead_target, _shift_speed * delta)
	var left := _pressure(travel_left, maxf(_lead, 0.0))
	var right := _pressure(travel_right, maxf(-_lead, 0.0))
	var excess := _hard_excess()
	if _difference() <= balance_limit + EDGE:
		var weaker := minf(left, right)
		progress = minf(progress + delta / maxf(give_time, 0.001), maxf(progress, weaker))
	else:
		# Only what the stronger side's thumb pushes can hurt: a thick side resting
		# under its thumb does not.
		var push := push_left if left > right else push_right
		excess += minf(_difference() - balance_limit, push)
	if excess > 0.0:
		_irritate(excess * balancing.irritation_rate * delta)
		if state != State.PRESSING:
			return
	else:
		_soothe(delta)
	if progress >= 1.0 - EDGE:
		_finish_section()
	elif not shifts.is_empty() and total_progress >= shifts[0] and not shifting:
		shifts.pop_front()
		_start_shift()


## Side pressure from a thumb's travel and a thick side's lead, at most 1: pushing
## further than full does not make a side stronger (nor more lopsided).
func _pressure(travel: float, side_lead: float) -> float:
	if state != State.PRESSING:
		return minf(side_lead, 1.0)
	return minf(_push(travel) + side_lead, 1.0)


func _push(travel: float) -> float:
	if state != State.PRESSING:
		return 0.0
	return maxf(travel, 0.0) / maxf(full_travel(), 0.001)


func _difference() -> float:
	var left := _pressure(travel_left, maxf(_lead, 0.0))
	var right := _pressure(travel_right, maxf(-_lead, 0.0))
	return absf(left - right)


## How far the sides are over progress + margin, each counted at most as far as
## its thumb pushes, the larger of the two.
func _hard_excess() -> float:
	if state != State.PRESSING:
		return 0.0
	var limit := progress + balancing.too_hard_margin + EDGE
	var left := _pressure(travel_left, maxf(_lead, 0.0)) - limit
	var right := _pressure(travel_right, maxf(-_lead, 0.0)) - limit
	return maxf(maxf(minf(left, push_left), minf(right, push_right)), 0.0)


func _irritate(amount: float) -> void:
	_rising = true
	hurt.emit(amount)
	var before := peak_irritation
	irritation = minf(irritation + amount, 1.0)
	peak_irritation = maxf(peak_irritation, irritation)
	if before < balancing.clean_irritation and peak_irritation >= balancing.clean_irritation:
		irritated.emit()
	if irritation >= 1.0 and kind != Kind.BOSS:
		_crush()


func _soothe(delta: float) -> void:
	irritation = maxf(irritation - balancing.irritation_decay * delta, 0.0)


func _finish_section() -> void:
	if last_section:
		_end_press()
		_pop(peak_irritation < balancing.clean_irritation)
		return
	section += 1
	progress = 0.0
	# The thumbs now pull: the game measures their travel anew from here.
	travel_left = 0.0
	travel_right = 0.0
	_look.on_section()
	section_done.emit(section)


## The thick side moves over to the other side within the shift time.
func _start_shift() -> void:
	if is_zero_approx(_lead):
		return
	_lead_target = -_lead
	_shift_speed = 2.0 * absf(_lead) / maxf(balancing.shift_time, 0.001)
	shifted.emit()


func _crush() -> void:
	_end_press()
	state = State.CRUSHED
	_mark_time = 0.0
	PimpleLook.particles(self, PimpleLook.INFLAMED, 16, 0.7)
	crushed.emit()


## Seconds the mark of a popped, burst or crushed pimple stays, fading included.
func _mark_lifetime() -> float:
	if state == State.POPPED:
		if pop_clean or kind == Kind.BLACKHEAD:
			return PimpleLook.CLEAN_MARK_TIME
		return balancing.spot_time + balancing.spot_fade_time
	return balancing.sore_spot_time


## Seconds since it popped, burst or was crushed.
func mark_time() -> float:
	return _mark_time


## Starts pressing (thumbs gripped it, or a finger is on a blackhead at `touch_pos`,
## canvas coordinates). Both thumbs start at rest; progress and irritation stay.
## Ripening pauses until release. Returns false if not pressable or not ripe yet.
func begin_press(touch_pos: Vector2 = Vector2.ZERO) -> bool:
	if not is_pressable() or not ripe:
		return false
	stage = state
	state = State.PRESSING
	_reset_press()
	_touch_start = touch_pos
	z_index = 10
	queue_redraw()
	return true


## Sets how far each thumb has moved in the pimple's direction (px, negative: the
## other way) and the angle of the thumb axis. The rules run in advance().
func set_travel(left: float, right: float, angle: float = 0.0) -> void:
	if state != State.PRESSING or kind == Kind.BLACKHEAD:
		return
	travel_left = left
	travel_right = right
	thumb_angle = angle
	queue_redraw()


## The finger moved to `touch_pos` while pressing. Swipes a blackhead out once it
## is far enough from where the touch started. Other types ignore it.
func drag_to(touch_pos: Vector2) -> void:
	if state != State.PRESSING or kind != Kind.BLACKHEAD:
		return
	_drag = touch_pos - _touch_start
	if _drag.length() >= balancing.blackhead_swipe_start:
		_swipe_started = true
	if _drag.length() >= balancing.blackhead_swipe_distance:
		_end_press()
		# Light particles, not dark ones: dark specks all over the skin look dirty.
		_pop(true)
	queue_redraw()


## The finger(s) lifted. A blackhead that was not swiped hurts; a thumb pimple just
## lets go: the side pressure is gone, progress and irritation stay.
func release() -> void:
	if state != State.PRESSING:
		return
	if kind == Kind.BLACKHEAD:
		_fail_swipe()
	else:
		cancel_press()


## Lets go without any judging (thumbs lifted, a grip that took over, level end).
func cancel_press() -> void:
	if state == State.PRESSING:
		state = stage
		_end_press()
		queue_redraw()


## Where the swiping finger has dragged the plug (blackhead), relative to the start.
func swipe_drag() -> Vector2:
	return _drag


## Seconds left of the current ripeness stage, as a share of its whole time.
func stage_time_share() -> float:
	var total := _ripe_time
	match stage if state == State.PRESSING else state:
		State.UNRIPE:
			total = _unripe_time
		State.OVERRIPE:
			total = balancing.overripe_time * _ripen_factor
	return clampf(_stage_time_left / maxf(total, 0.001), 0.0, 1.0)


func _reset_press() -> void:
	travel_left = 0.0
	travel_right = 0.0
	_hold_time = 0.0
	_drag = Vector2.ZERO
	_swipe_started = false


func _end_press() -> void:
	_reset_press()
	z_index = 0


func _fail_swipe() -> void:
	_end_press()
	state = stage
	queue_redraw()
	failed.emit(FailReason.NO_SWIPE)


func _pop(clean: bool) -> void:
	state = State.POPPED
	pop_clean = clean
	_mark_time = 0.0
	_look.on_pop(self, clean)
	queue_redraw()
	popped.emit(clean)


func _next_stage() -> void:
	match state:
		State.UNRIPE:
			state = State.RIPE
			_stage_time_left = _ripe_time
			_look.on_ripe()
		State.RIPE:
			state = State.OVERRIPE
			_stage_time_left = balancing.overripe_time * _ripen_factor
		State.OVERRIPE:
			state = State.BURST
			_mark_time = 0.0
			PimpleLook.particles(self, PimpleLook.OVERRIPE_HEAD)
			burst.emit()


## The look, for tests and screenshots: magnification and displayed side pressures.
func look() -> PimpleLook:
	return _look


func _draw() -> void:
	_look.draw(self)
