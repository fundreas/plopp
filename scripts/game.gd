class_name Game
extends Control
## One round (PLAN.md 3.3 and 3.4): spawns pimples, reacts to their signals and keeps
## score, combo, Aua and time. The whole round runs on advance(), so tests can
## drive it frame by frame without the real clock.

## Sent for every new pimple, also the ones spawned outside the spawn order.
signal pimple_spawned(pimple: Pimple)

## Why a level ended.
enum EndReason { DONE, TIME_UP, FLED }

const PIMPLE_SCENE := preload("res://scenes/pimple.tscn")
## Seconds the end banner shows before the result screen.
const RESULT_DELAY := 1.4
const SPAWN_TRIES := 30
const TEXT_GOOD := Color("2e9e4a")
const TEXT_BAD := Color("d93636")
const TEXT_MEH := Color("8a7a70")
const TEXT_HINT := Color("2a5fc4")
## Seconds a floating text rises; hints stay longer.
const TEXT_TIME := 0.9
const HINT_TIME := 1.8
## Shown the first time a type appears in a round.
const HINTS: Dictionary[Pimple.Kind, String] = {
	Pimple.Kind.BLACKHEAD: "Wischen!",
	Pimple.Kind.DEEP: "Zweimal!",
	Pimple.Kind.BOSS: "Boss! Dreimal!",
}

## Level and balancing. Taken from GameState unless set before the node enters the tree.
var level: LevelData
var balancing: Balancing
var score: int = 0
## Perfect pops in a row.
var streak: int = 0
var aua: float = 0.0
var time_left: float = 0.0
var spawned: int = 0
var ended: bool = false
var end_reason: EndReason = EndReason.DONE
## Switches to the result screen after the level ends. Tests turn this off.
var show_result_on_end: bool = true

var _started: bool = false
var _spawn_timer: float = 0.0
var _rng := RandomNumberGenerator.new()
## Kinds still to spawn, in order (boss last).
var _queue: Array[Pimple.Kind] = []
## Kinds that already had their hint this round.
var _hinted: Array[Pimple.Kind] = []
var _pressed: Pimple = null
var _touch_index: int = -1

@onready var _character: Character = %Character
@onready var _hud: Hud = %Hud
@onready var _effects: Node2D = %Effects


func _ready() -> void:
	if level == null:
		level = GameState.current_level
	if balancing == null:
		balancing = GameState.balancing
	_rng.randomize()
	time_left = level.time_limit
	_queue = level.spawn_order(_rng)
	_character.setup(level, balancing, _rng)
	_update_hud()


func _process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_D:
		_character.toggle_debug_overlay()
		get_viewport().set_input_as_handled()
		return
	var touch := event as InputEventScreenTouch
	if touch:
		handle_touch(touch.index, touch.pressed, touch.position)
		get_viewport().set_input_as_handled()
		return
	var drag := event as InputEventScreenDrag
	if drag:
		handle_drag(drag.index, drag.position)
		get_viewport().set_input_as_handled()


## Makes the round repeatable (spawn order, positions, ripening). Call before the first advance().
func set_seed(new_seed: int) -> void:
	_rng.seed = new_seed
	if not _started:
		_queue = level.spawn_order(_rng)
		_character.setup(level, balancing, _rng)


## Moves the round forward by `delta` seconds.
func advance(delta: float) -> void:
	if ended:
		return
	if not _started:
		_started = true
		for _i in mini(level.pimples_at_start, _queue.size()):
			_spawn_next()
	time_left = maxf(time_left - delta, 0.0)
	aua = maxf(aua - balancing.aua_decay_per_second * delta, 0.0)
	_character.advance(delta)
	for pimple in pimples():
		pimple.advance(delta)
	if ended:
		return
	_update_spawning(delta)
	_check_end()
	_character.set_aua(aua)
	_update_hud()


## A touch went down or up at `pos` (canvas coordinates). The first touch wins.
func handle_touch(index: int, pressed: bool, pos: Vector2) -> void:
	if ended:
		return
	if pressed:
		if _pressed != null:
			return
		var pimple := pimple_at(pos)
		if pimple and pimple.begin_press(pos):
			_pressed = pimple
			_touch_index = index
	elif index == _touch_index and _pressed != null:
		var pimple := _pressed
		_clear_press()
		pimple.release()


## A touch moved to `pos` (canvas coordinates). Only the pressing finger counts.
func handle_drag(index: int, pos: Vector2) -> void:
	if ended or index != _touch_index or _pressed == null:
		return
	_pressed.drag_to(pos)


## Kinds still waiting to spawn, in order.
func spawn_queue() -> Array[Pimple.Kind]:
	return _queue.duplicate()


## All pimple nodes, including popped and burst ones that still show a mark.
func pimples() -> Array[Pimple]:
	var result: Array[Pimple] = []
	for child in _character.pimple_layer().get_children():
		var pimple := child as Pimple
		if pimple and not pimple.is_queued_for_deletion():
			result.append(pimple)
	return result


## Pimples that are not popped or burst yet.
func active_pimples() -> Array[Pimple]:
	var result: Array[Pimple] = []
	result.assign(pimples().filter(func(p: Pimple) -> bool: return not p.is_resolved()))
	return result


## Closest pressable pimple within touch range of `pos`, or null.
func pimple_at(pos: Vector2) -> Pimple:
	var best: Pimple = null
	var best_distance := INF
	for pimple in pimples():
		var distance := pimple.global_position.distance_to(pos)
		if pimple.is_pressable() and distance <= pimple.touch_radius() and distance < best_distance:
			best = pimple
			best_distance = distance
	return best


## Spawns a pimple of `kind` outside the spawn order (the order uses _spawn_next()).
func spawn_pimple(kind: Pimple.Kind = Pimple.Kind.NORMAL) -> Pimple:
	var pimple: Pimple = PIMPLE_SCENE.instantiate()
	pimple.setup(balancing, _rng, kind, level.ripen_time_factor)
	pimple.position = _pick_spawn_position(pimple.touch_radius())
	_character.pimple_layer().add_child(pimple)
	pimple.popped.connect(_on_pimple_popped.bind(pimple))
	pimple.failed.connect(_on_pimple_failed.bind(pimple))
	pimple.burst.connect(_on_pimple_burst.bind(pimple))
	pimple.hit.connect(_on_pimple_hit.bind(pimple))
	spawned += 1
	pimple_spawned.emit(pimple)
	if HINTS.has(kind) and not _hinted.has(kind):
		_hinted.append(kind)
		_float_text(pimple, HINTS[kind], TEXT_HINT, HINT_TIME)
	return pimple


func add_aua(amount: float) -> void:
	aua = minf(aua + amount, balancing.aua_max)
	_character.set_aua(aua)
	_character.shake()
	_check_end()


func end_level(reason: EndReason) -> void:
	if ended:
		return
	ended = true
	end_reason = reason
	if _pressed:
		_pressed.cancel_press()
		_clear_press()
	var stars := level.stars_for(score)
	GameState.finish_level(level, score, stars, reason)
	_hud.show_banner(end_title(reason, stars))
	SoundManager.play("win" if reason != EndReason.FLED and stars > 0 else "fail")
	_update_hud()
	if show_result_on_end:
		get_tree().create_timer(RESULT_DELAY).timeout.connect(_go_to_result)


## Title for the end banner and the result screen.
static func end_title(reason: EndReason, stars: int) -> String:
	match reason:
		EndReason.TIME_UP:
			return "Zeit um!"
		EndReason.FLED:
			return "Er ist geflüchtet!"
	return "Geschafft!" if stars > 0 else "Das war nix!"


func _go_to_result() -> void:
	GameState.show_result()


func _update_spawning(delta: float) -> void:
	if _queue.is_empty():
		return
	_spawn_timer += delta
	if _spawn_timer >= level.spawn_interval:
		if active_pimples().size() < level.max_pimples_on_screen:
			_spawn_next()
			_spawn_timer = 0.0


func _spawn_next() -> void:
	spawn_pimple(_queue.pop_front())


func _check_end() -> void:
	if ended:
		return
	if aua >= balancing.aua_max:
		end_level(EndReason.FLED)
	elif _started and _queue.is_empty() and active_pimples().is_empty():
		end_level(EndReason.DONE)
	elif time_left <= 0.0:
		end_level(EndReason.TIME_UP)


## Distance two pimples need: the level's minimum, and never less than both touch
## radii together, so their touch areas do not overlap.
func required_distance(radius_a: float, radius_b: float) -> float:
	var min_distance := level.min_pimple_distance * _character.image_rect().size.x
	return maxf(min_distance, radius_a + radius_b)


## Random point in a spawn zone (zones weighted by area) for a pimple with touch
## radius `radius`. First it tries to keep the distance to every pimple, marks of
## popped ones included, then only to the active ones. If neither works, the
## candidate with the most room to the active ones.
func _pick_spawn_position(radius: float) -> Vector2:
	var zones: Array[Rect2] = []
	zones.assign(level.spawn_zones.values())
	if zones.is_empty():
		return _character.normalized_to_local(Vector2(0.5, 0.5))
	var best := Vector2.ZERO
	var best_room := -INF
	for others in [pimples(), active_pimples()]:
		for i in SPAWN_TRIES:
			var zone := _pick_zone(zones)
			var normalized := zone.position + Vector2(_rng.randf(), _rng.randf()) * zone.size
			var candidate := _character.normalized_to_local(normalized)
			var room := INF
			for other: Pimple in others:
				var needed := required_distance(radius, other.touch_radius())
				room = minf(room, candidate.distance_to(other.position) - needed)
			if room >= 0.0:
				return candidate
			if room > best_room:
				best = candidate
				best_room = room
	return best


func _pick_zone(zones: Array[Rect2]) -> Rect2:
	var total := 0.0
	for zone in zones:
		total += zone.get_area()
	var pick := _rng.randf() * total
	for zone in zones:
		pick -= zone.get_area()
		if pick <= 0.0:
			return zone
	return zones.back()


func _clear_press(pimple: Pimple = null) -> void:
	if pimple == null or pimple == _pressed:
		_pressed = null
		_touch_index = -1


func _on_pimple_popped(quality: Balancing.Outcome, pimple: Pimple) -> void:
	_clear_press(pimple)
	SoundManager.play("pop")
	if pimple.kind == Pimple.Kind.BLACKHEAD:
		# Flat points; the combo neither grows nor breaks.
		score += balancing.points_blackhead
		_float_text(pimple, "Raus! +%d" % balancing.points_blackhead, TEXT_GOOD)
	elif quality == Balancing.Outcome.PERFECT:
		var base := balancing.points_perfect
		var text := "Perfekt! +%d"
		match pimple.kind:
			Pimple.Kind.DEEP:
				base = balancing.points_deep_pop
			Pimple.Kind.BOSS:
				base = balancing.points_boss_phase
				text = "Boss erledigt! +%d"
		var points := _perfect_points(base)
		_float_text(pimple, text % points, TEXT_GOOD)
	else:
		score += balancing.points_too_hard
		streak = 0
		_float_text(pimple, "Zu fest! +%d" % balancing.points_too_hard, TEXT_BAD)
		SoundManager.play("ouch_big")
		add_aua(balancing.aua_too_hard)
	_check_end()
	_update_hud()


## A perfect press on a deep one or the boss that did not pop it yet.
func _on_pimple_hit(_done: int, pimple: Pimple) -> void:
	_clear_press(pimple)
	SoundManager.play("pop")
	if pimple.kind == Pimple.Kind.BOSS:
		var points := _perfect_points(balancing.points_boss_phase)
		var left := pimple.hits_needed() - pimple.hits_done
		_float_text(pimple, "Noch %d! +%d" % [left, points], TEXT_GOOD)
	else:
		_float_text(pimple, "Nochmal! +%d" % _perfect_points(balancing.points_deep_hit), TEXT_GOOD)
	_update_hud()


## Adds `base` times the combo multiplier, raises the combo and returns the points.
func _perfect_points(base: int) -> int:
	var points := roundi(base * balancing.combo_multiplier(streak))
	score += points
	streak += 1
	return points


func _on_pimple_failed(reason: Pimple.FailReason, pimple: Pimple) -> void:
	_clear_press(pimple)
	streak = 0
	match reason:
		Pimple.FailReason.UNRIPE:
			SoundManager.play("ouch_small")
			_float_text(pimple, "Aua! Noch nicht reif", TEXT_BAD)
			add_aua(balancing.aua_unripe)
		Pimple.FailReason.NO_SWIPE:
			SoundManager.play("ouch_small")
			_float_text(pimple, "Wischen!", TEXT_BAD)
			add_aua(balancing.aua_no_swipe)
		Pimple.FailReason.TOO_HARD:
			SoundManager.play("ouch_big")
			_float_text(pimple, "Zu fest!", TEXT_BAD)
			add_aua(balancing.aua_too_hard)
		_:
			SoundManager.play("ouch_small")
			_float_text(pimple, "Zu schwach", TEXT_MEH)
			add_aua(balancing.aua_too_weak)
	_update_hud()


func _on_pimple_burst(pimple: Pimple) -> void:
	_clear_press(pimple)
	score = maxi(score + balancing.points_burst, 0)
	streak = 0
	_float_text(pimple, "Geplatzt! %d" % balancing.points_burst, TEXT_BAD)
	SoundManager.play("pop")
	SoundManager.play("ouch_small")
	add_aua(balancing.aua_burst)
	_check_end()
	_update_hud()


func _float_text(pimple: Pimple, text: String, color: Color, duration: float = TEXT_TIME) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", 12)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_effects.add_child(label)
	label.size = label.get_minimum_size()
	var start := pimple.global_position - Vector2(label.size.x / 2.0, label.size.y + 40.0)
	start.x = clampf(start.x, 8.0, size.x - label.size.x - 8.0)
	label.position = start
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", start.y - 110.0, duration).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_delay(duration * 0.4)
	tween.chain().tween_callback(label.queue_free)


func _update_hud() -> void:
	_hud.set_score(score)
	_hud.set_combo(streak, balancing.combo_multiplier(streak))
	_hud.set_aua(aua, balancing.aua_max)
	_hud.set_time_left(time_left)
