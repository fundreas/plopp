class_name Splash
extends Control
## The first screen after loading: the title "Plopp" whose "o" is a big ripe pimple
## (`PloppTitle` draws it), on the menu's sky, with no words besides. It waits for a
## tap (anywhere); then the pimple pops, its content covers the screen and the game goes on
## (`GameState.start_from_splash`: the intro the very first time, else the menu).
## The tap is also what lets a browser play sound, so the intro can speak at once.
##
## Before the very first intro (`gift`) it is a Christmas card instead (`GiftCard`):
## words fading in letter after letter, then a present. A tap before the present is
## there only finishes the fading in; the next one opens the present.
##
## No clock of its own: advance(delta) drives everything. In a browser it tells the
## page when its first picture is there (`window.ploppReady`), which takes the
## loading screen away (web/shell.html).

signal finished

## The title's biggest font size, its widest share of the screen, and where its middle
## sits (share of the height).
const FONT_SIZE := 230
const TITLE_WIDTH := 0.9
const TITLE_Y := 0.38
## Seconds from the tap to the next scene: the pimple ducks, bursts, and its
## content spreads over the whole screen.
const DUCK_TIME := 0.1
const POP_TIME := 0.75
const DROPS := 14
## Frames drawn before the page is told that the splash is there.
const READY_FRAMES := 2

## True from the tap on.
var popped: bool = false
## True while it shows the Christmas card (set when it opens: the intro was not
## played to its end yet).
var gift: bool = false
## Whether everything is there (the card's words and present; the title always is).
var revealed: bool:
	get:
		return not gift or _time >= GiftCard.reveal_time()

var _time := 0.0
var _pop_age := 0.0
var _frames := 0
var _pressed := false
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gift = not SaveManager.intro_seen()


func _process(delta: float) -> void:
	advance(delta)
	if _frames < READY_FRAMES:
		_frames += 1
		if _frames == READY_FRAMES and OS.has_feature("web"):
			JavaScriptBridge.eval("window.ploppReady && window.ploppReady()", true)


func _input(event: InputEvent) -> void:
	var down := false
	var up := false
	if event is InputEventScreenTouch:
		down = event.pressed
		up = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# A touch also arrives as a made-up mouse click: one tap must count once.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		down = event.pressed
		up = not event.pressed
	elif event.is_action_pressed(&"ui_accept"):
		pop()
		return
	if down:
		_pressed = true
	elif up and _pressed:
		pop()


## Moves the animations on and, when the pop is over, leaves the splash.
func advance(delta: float) -> void:
	_time += delta
	if popped and not _done:
		_pop_age += delta
		if _pop_age >= POP_TIME:
			_done = true
			finished.emit()
			GameState.start_from_splash()
	queue_redraw()


## The tap: the pimple pops, or the present opens (once). On the card a tap before
## the present is there only brings everything up at once.
func pop() -> void:
	if popped:
		return
	if not revealed:
		_time = GiftCard.reveal_time()
		return
	popped = true
	SoundManager.play("pop")


## Where the pimple sits (on the card: the present).
func pimple_center() -> Vector2:
	if gift:
		return GiftCard.present_center(size)
	var layout := _layout()
	return layout.centers[PloppTitle.PIMPLE_LETTER]


func _draw() -> void:
	if gift:
		GiftCard.draw(self, size, _time, _pop_share() if popped else -1.0)
		return
	var corners := PackedVector2Array(
		[Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]
	)
	var top := MenuBackground.TOP
	var bottom := MenuBackground.BOTTOM
	draw_polygon(corners, PackedColorArray([top, top, bottom, bottom]))
	var layout := _layout()
	var center: Vector2 = layout.centers[PloppTitle.PIMPLE_LETTER]
	_draw_rays(center)
	_draw_sparkles(center, layout.radius)
	# After the tap the letters are thrown away from the pimple.
	PloppTitle.draw_letters(self, layout, _time, _pop_share() if popped else -1.0)
	if not popped:
		PloppTitle.draw_pimple(self, center, layout.radius, _time)
	else:
		_draw_pop(center, layout.radius)


func _layout() -> Dictionary:
	return PloppTitle.layout_for(size.x, size.y * TITLE_Y, FONT_SIZE, TITLE_WIDTH)


func _draw_rays(center: Vector2) -> void:
	var reach := size.length()
	var step := TAU / MenuBackground.RAYS
	for ray in MenuBackground.RAYS:
		var angle := _time * MenuBackground.RAY_SPEED * 2.0 + ray * step
		var left := center + Vector2.from_angle(angle) * reach
		var right := center + Vector2.from_angle(angle + step / 2.0) * reach
		draw_colored_polygon([center, left, right], MenuBackground.RAY)


## Little stars twinkling around the pimple.
func _draw_sparkles(center: Vector2, radius: float) -> void:
	if popped:
		return
	for index in 6:
		var angle := TAU * index / 6.0 + 0.4 + sin(_time * 0.6 + index) * 0.15
		var twinkle := 0.5 + 0.5 * sin(_time * 3.1 + index * 1.7)
		var at := center + Vector2.from_angle(angle) * radius * (2.0 + 0.35 * (index % 2))
		_draw_star(at, radius * 0.3 * twinkle, Color(1.0, 1.0, 1.0, 0.55 + 0.4 * twinkle))


func _draw_star(at: Vector2, reach: float, color: Color) -> void:
	if reach < 1.0:
		return
	var points := PackedVector2Array()
	for index in 8:
		var way := Vector2.from_angle(TAU * index / 8.0 - PI / 2.0)
		points.append(at + way * (reach if index % 2 == 0 else reach * 0.35))
	draw_colored_polygon(points, color)


## 0 to 1 over the pop.
func _pop_share() -> float:
	return clampf(_pop_age / POP_TIME, 0.0, 1.0)


## The pimple ducks, then bursts: a ring, drops flying, and its yellow content
## spreading until it covers the screen.
func _draw_pop(center: Vector2, radius: float) -> void:
	if _pop_age < DUCK_TIME:
		var duck := _pop_age / DUCK_TIME
		draw_set_transform(center, 0.0, Vector2(1.0 + 0.25 * duck, 1.0 - 0.3 * duck))
		PloppTitle.draw_pimple(self, Vector2.ZERO, radius, _time)
		draw_set_transform(Vector2.ZERO)
		return
	var share := (_pop_age - DUCK_TIME) / (POP_TIME - DUCK_TIME)
	var reach := size.length()
	var spread := radius + (reach - radius) * ease(share, 2.2)
	draw_circle(center, spread + 14.0, Style.OUTLINE)
	draw_circle(center, spread, MenuBackground.HEAD)
	draw_circle(center, spread * 0.82, MenuBackground.HEAD.lightened(0.25))
	for index in DROPS:
		var way := Vector2.from_angle(TAU * index / DROPS + 0.2)
		var far := radius * (1.5 + (3.5 + index % 3) * ease(share, 0.5))
		var drop := radius * 0.2 * (1.0 - 0.6 * share)
		draw_circle(center + way * (spread + far) * 0.6, drop + 4.0, Style.OUTLINE)
		draw_circle(center + way * (spread + far) * 0.6, drop, MenuBackground.HEAD)
