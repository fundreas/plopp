class_name LevelButton
extends Button
## One level in the level select: name, best stars and best score; a locked one
## shows a lock and keeps its name secret ("???").

const LOCK_COLOR := Color("4a2c1d")
const LOCKED_TINT := Color(0.75, 0.75, 0.75)
## What a locked level is called: what comes next is a surprise.
const SECRET_NAME := "???"

var locked: bool = false

@onready var _name_label: Label = %NameLabel
@onready var _best_label: Label = %BestLabel
@onready var _stars: StarsView = %Stars
@onready var _lock: Control = %Lock


func _ready() -> void:
	_lock.draw.connect(_draw_lock)


func show_level(title: String, best_stars: int, best_score: int, unlocked: bool) -> void:
	locked = not unlocked
	_name_label.text = title if unlocked else SECRET_NAME
	_stars.filled = best_stars
	_best_label.text = "Bestwert %d" % best_score if best_score > 0 else "Noch nicht gespielt"
	_stars.visible = unlocked
	_best_label.visible = unlocked
	_lock.visible = locked
	disabled = locked
	modulate = LOCKED_TINT if locked else Color.WHITE


## A padlock: shackle and body.
func _draw_lock() -> void:
	var center := _lock.size / 2.0
	_lock.draw_arc(center + Vector2(0, -6), 22.0, PI, TAU, 24, LOCK_COLOR, 10.0, true)
	_lock.draw_line(center + Vector2(-22, -6), center + Vector2(-22, 8), LOCK_COLOR, 10.0)
	_lock.draw_line(center + Vector2(22, -6), center + Vector2(22, 8), LOCK_COLOR, 10.0)
	var body := Rect2(center + Vector2(-36, 4), Vector2(72, 56))
	_lock.draw_rect(body, LOCK_COLOR)
	_lock.draw_circle(center + Vector2(0, 26), 8.0, Color("d9a441"))
