class_name Game
extends Control
## One round (PLAN.md 3.3 and 3.4): spawns pimples, reacts to their signals and keeps
## score, combo, Aua and time. The whole round runs on advance(), so tests can
## drive it frame by frame without the real clock.

## Why a level ended.
enum EndReason { DONE, TIME_UP, FLED }

const PIMPLE_SCENE := preload("res://scenes/pimple.tscn")
## Seconds the end banner shows before the result screen.
const RESULT_DELAY := 1.4
const SPAWN_TRIES := 30
const TEXT_GOOD := Color("2e9e4a")
const TEXT_BAD := Color("d93636")
const TEXT_MEH := Color("8a7a70")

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
	_character.setup(level, balancing)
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


func set_seed(new_seed: int) -> void:
	_rng.seed = new_seed


## Moves the round forward by `delta` seconds.
func advance(delta: float) -> void:
	if ended:
		return
	if not _started:
		_started = true
		for _i in mini(level.pimples_at_start, level.pimple_total):
			spawn_pimple()
	time_left = maxf(time_left - delta, 0.0)
	aua = maxf(aua - balancing.aua_decay_per_second * delta, 0.0)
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
		if pimple and pimple.begin_press():
			_pressed = pimple
			_touch_index = index
	elif index == _touch_index and _pressed != null:
		var pimple := _pressed
		_clear_press()
		pimple.release()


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
	var best_distance := Pimple.TOUCH_RADIUS
	for pimple in pimples():
		var distance := pimple.global_position.distance_to(pos)
		if pimple.is_pressable() and distance <= best_distance:
			best = pimple
			best_distance = distance
	return best


func spawn_pimple() -> Pimple:
	var pimple: Pimple = PIMPLE_SCENE.instantiate()
	pimple.setup(balancing, _rng)
	pimple.position = _pick_spawn_position()
	_character.pimple_layer().add_child(pimple)
	pimple.popped.connect(_on_pimple_popped.bind(pimple))
	pimple.failed.connect(_on_pimple_failed.bind(pimple))
	pimple.burst.connect(_on_pimple_burst.bind(pimple))
	spawned += 1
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
	GameState.finish_level(score, stars, reason)
	match reason:
		EndReason.DONE:
			_hud.show_banner("Geschafft!")
		EndReason.TIME_UP:
			_hud.show_banner("Zeit um!")
		EndReason.FLED:
			_hud.show_banner("Er ist geflüchtet!")
	SoundManager.play("win" if reason != EndReason.FLED and stars > 0 else "fail")
	_update_hud()
	if show_result_on_end:
		get_tree().create_timer(RESULT_DELAY).timeout.connect(_go_to_result)


func _go_to_result() -> void:
	GameState.show_result()


func _update_spawning(delta: float) -> void:
	if spawned >= level.pimple_total:
		return
	_spawn_timer += delta
	if _spawn_timer >= level.spawn_interval:
		if active_pimples().size() < level.max_pimples_on_screen:
			spawn_pimple()
			_spawn_timer = 0.0


func _check_end() -> void:
	if ended:
		return
	if aua >= balancing.aua_max:
		end_level(EndReason.FLED)
	elif spawned >= level.pimple_total and active_pimples().is_empty():
		end_level(EndReason.DONE)
	elif time_left <= 0.0:
		end_level(EndReason.TIME_UP)


## Random point in a spawn zone (zones weighted by area) that keeps the minimum
## distance to other pimples. If none is found, the candidate farthest from the others.
func _pick_spawn_position() -> Vector2:
	var zones: Array[Rect2] = []
	zones.assign(level.spawn_zones.values())
	if zones.is_empty():
		return _character.normalized_to_local(Vector2(0.5, 0.5))
	var min_distance := level.min_pimple_distance * _character.image_rect().size.x
	var others := pimples().map(func(p: Pimple) -> Vector2: return p.position)
	var best := Vector2.ZERO
	var best_gap := -1.0
	for i in SPAWN_TRIES:
		var zone := _pick_zone(zones)
		var normalized := zone.position + Vector2(_rng.randf(), _rng.randf()) * zone.size
		var candidate := _character.normalized_to_local(normalized)
		var gap := INF
		for other: Vector2 in others:
			gap = minf(gap, candidate.distance_to(other))
		if gap >= min_distance:
			return candidate
		if gap > best_gap:
			best = candidate
			best_gap = gap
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
	if quality == Balancing.Outcome.PERFECT:
		var points := roundi(balancing.points_perfect * balancing.combo_multiplier(streak))
		score += points
		streak += 1
		_float_text(pimple, "Perfekt! +%d" % points, TEXT_GOOD)
	else:
		score += balancing.points_too_hard
		streak = 0
		_float_text(pimple, "Zu fest! +%d" % balancing.points_too_hard, TEXT_BAD)
		SoundManager.play("ouch_big")
		add_aua(balancing.aua_too_hard)
	_check_end()
	_update_hud()


func _on_pimple_failed(reason: Pimple.FailReason, pimple: Pimple) -> void:
	_clear_press(pimple)
	streak = 0
	SoundManager.play("ouch_small")
	if reason == Pimple.FailReason.UNRIPE:
		_float_text(pimple, "Aua! Noch nicht reif", TEXT_BAD)
		add_aua(balancing.aua_unripe)
	else:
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


func _float_text(pimple: Pimple, text: String, color: Color) -> void:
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
	tween.tween_property(label, "position:y", start.y - 110.0, 0.9).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


func _update_hud() -> void:
	_hud.set_score(score)
	_hud.set_combo(streak, balancing.combo_multiplier(streak))
	_hud.set_aua(aua, balancing.aua_max)
	_hud.set_time_left(time_left)
