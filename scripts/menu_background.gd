class_name MenuBackground
extends Control
## The main menu's backdrop: a warm sky with slowly turning rays, on which pimples
## come up at random places, grow, ripen, pop by themselves and are gone. A tap
## pops one early ("Plopp!", the pop sound). With `pimples` off (the level select) it
## is the sky and the rays alone.

const TOP := Color("ffe7b8")
const BOTTOM := Color("ffb08f")
const RAY := Color(1.0, 1.0, 1.0, 0.16)
const RAYS := 12
## Radians per second the rays turn.
const RAY_SPEED := 0.07
## At most this many at once; mostly fewer, as each slot pauses between two.
const PIMPLES := 3
## Full radius (px), seconds to grow to it, and seconds until the next one comes
## up in the same slot (each: lowest, highest).
const RADIUS := Vector2(24.0, 54.0)
const GROW_TIME := Vector2(3.0, 7.0)
const WAIT_TIME := Vector2(2.5, 8.0)
## Share of the growing from which the yellow head shows, and from which the
## pimple trembles before it pops.
const HEAD_FROM := 0.55
const TREMBLE_FROM := 0.85
const TREMBLE := 2.5
## A tap counts within this many radii (small ones are hard to hit).
const TAP_REACH := 1.3
const TAP_MIN_RADIUS := 8.0
## Seconds a pop shows, and how far its drops fly (in radii).
const POP_TIME := 0.45
const POP_REACH := 2.2
const POP_TEXT := "Plopp!"
const HALO := Color(0.89, 0.25, 0.24, 0.22)
const MOUND := Color("f7a99b")
const MOUND_RIPE := Color("ee6a5c")
const HEAD := Color("ffe27a")

## Whether pimples come up at all. Off (the level select), it is only the sky with
## its turning rays, and taps go through it.
@export var pimples: bool = true

## How many pimples were popped by taps.
var pops: int = 0

var _rng := RandomNumberGenerator.new()
var _time := 0.0
## Each: {at, radius, grow, age, wait}; `wait` > 0: not there yet.
var _pimples: Array[Dictionary] = []
## Each: {at, radius, age, tapped}.
var _bursts: Array[Dictionary] = []


func _ready() -> void:
	_rng.randomize()
	if not pimples:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fill)
	_fill()


func _process(delta: float) -> void:
	_time += delta
	for pimple in _pimples:
		if pimple.wait > 0.0:
			pimple.wait -= delta
			continue
		pimple.age += delta
		if pimple.age >= pimple.grow:
			_pop(pimple, false)
	for burst in _bursts:
		burst.age += delta
	_bursts = _bursts.filter(func(burst: Dictionary) -> bool: return burst.age < POP_TIME)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		pop_at(button.position)


func pimple_count() -> int:
	return _pimples.size()


func pimple_center(index: int) -> Vector2:
	return _pimples[index].at


## How big pimple `index` is right now (px; 0 while it is not there).
func pimple_radius(index: int) -> float:
	var pimple := _pimples[index]
	if pimple.wait > 0.0:
		return 0.0
	return pimple.radius * ease(pimple.age / pimple.grow, 0.6)


## Pops the pimple under `at` early. False if there is none.
func pop_at(at: Vector2) -> bool:
	for index in range(_pimples.size() - 1, -1, -1):
		var radius := pimple_radius(index)
		if radius < TAP_MIN_RADIUS or pimple_center(index).distance_to(at) > radius * TAP_REACH:
			continue
		_pop(_pimples[index], true)
		pops += 1
		SoundManager.play("pop")
		return true
	return false


func _draw() -> void:
	var corners := PackedVector2Array(
		[Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	)
	draw_polygon(corners, PackedColorArray([TOP, TOP, BOTTOM, BOTTOM]))
	_draw_rays()
	for index in _pimples.size():
		if pimple_radius(index) > 0.0:
			_draw_pimple(_pimples[index], pimple_radius(index))
	for burst in _bursts:
		_draw_burst(burst)


func _draw_rays() -> void:
	var center := Vector2(size.x / 2.0, size.y * 0.42)
	var reach := size.length()
	var step := TAU / RAYS
	for ray in RAYS:
		var angle := _time * RAY_SPEED + ray * step
		var left := center + Vector2.from_angle(angle) * reach
		var right := center + Vector2.from_angle(angle + step / 2.0) * reach
		draw_colored_polygon([center, left, right], RAY)


## A red halo, the mound getting redder, the yellow head once it ripens.
func _draw_pimple(pimple: Dictionary, radius: float) -> void:
	var share: float = pimple.age / pimple.grow
	var at: Vector2 = pimple.at
	if share > TREMBLE_FROM:
		at += Vector2(sin(_time * 61.0), cos(_time * 47.0)) * TREMBLE
	draw_circle(at, radius * 1.45, HALO)
	draw_circle(at, radius, Style.OUTLINE)
	draw_circle(at, maxf(radius - 4.0, 0.0), MOUND.lerp(MOUND_RIPE, share))
	if share > HEAD_FROM:
		var head := radius * 0.5 * (share - HEAD_FROM) / (1.0 - HEAD_FROM)
		draw_circle(at, head + 3.0, Style.OUTLINE)
		draw_circle(at, head, HEAD)
	draw_circle(at + Vector2(-0.4, -0.45) * radius, radius * 0.14, Color(1.0, 1.0, 1.0, 0.8))


func _draw_burst(burst: Dictionary) -> void:
	var share: float = burst.age / POP_TIME
	var radius: float = burst.radius
	var fade := 1.0 - share
	var ring := Style.OUTLINE
	ring.a = fade
	draw_arc(burst.at, radius * (1.0 + share * 0.8), 0.0, TAU, 24, ring, 5.0, true)
	var drop := HEAD
	drop.a = fade
	for index in 8:
		var way := Vector2.from_angle(TAU * index / 8.0)
		draw_circle(burst.at + way * radius * (1.0 + share * POP_REACH), radius * 0.16 * fade, drop)
	if burst.tapped:
		var text := Color.WHITE
		text.a = fade
		Style.draw_text(self, burst.at - Vector2(0.0, radius * share), POP_TEXT, 40, text, ring, 8)


## The slots anew (at the start and after a resize): one pimple is there at once,
## the others come after their pause.
func _fill() -> void:
	_pimples.clear()
	if not pimples:
		return
	for index in PIMPLES:
		var pimple := {}
		_renew(pimple)
		if index == 0:
			pimple.wait = 0.0
			pimple.age = pimple.grow * 0.3
		_pimples.append(pimple)


## The pimple bursts and its slot waits for the next one.
func _pop(pimple: Dictionary, tapped: bool) -> void:
	var radius: float = maxf(pimple.radius * ease(pimple.age / pimple.grow, 0.6), TAP_MIN_RADIUS)
	_bursts.append({"at": pimple.at, "radius": radius, "age": 0.0, "tapped": tapped})
	_renew(pimple)


## Makes `pimple` a new one somewhere else, after a while.
func _renew(pimple: Dictionary) -> void:
	pimple.radius = _rng.randf_range(RADIUS.x, RADIUS.y)
	pimple.at = Vector2(_rng.randf_range(0.0, size.x), _rng.randf_range(0.0, size.y))
	pimple.grow = _rng.randf_range(GROW_TIME.x, GROW_TIME.y)
	pimple.age = 0.0
	pimple.wait = _rng.randf_range(WAIT_TIME.x, WAIT_TIME.y)
