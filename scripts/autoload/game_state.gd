extends Node
## Global game state: levels, current level, last result and scene changes
## (PLAN.md section 6). Best values live in SaveManager.

const MENU_SCENE := "res://scenes/main_menu.tscn"
const LEVEL_SELECT_SCENE := "res://scenes/level_select.tscn"
const GAME_SCENE := "res://scenes/game.tscn"
const RESULT_SCENE := "res://scenes/result.tscn"
const TUTORIAL_SCENE := "res://scenes/tutorial.tscn"
const INTRO_SCENE := "res://scenes/intro.tscn"
# Loaded at runtime, not preloaded: a preload here would load the character images
# while the editor is still importing them on a fresh checkout.
const BALANCING_PATH := "res://data/balancing.tres"
const LEVEL_LIST_PATH := "res://data/levels/levels.tres"

var balancing: Balancing = load(BALANCING_PATH)
## All levels in play order.
var levels: Array[LevelData] = (load(LEVEL_LIST_PATH) as LevelList).levels
var current_index: int = 0
var current_level: LevelData = levels[0]
var last_score: int = 0
var last_stars: int = 0
var last_end_reason: Game.EndReason = Game.EndReason.DONE
## True when the last press came from a real mouse, false after a touch. Picks the
## hints: a mouse player can only swipe blackheads, everything else needs two thumbs.
var uses_mouse: bool = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		uses_mouse = false
	elif (
		event is InputEventMouseButton
		and event.pressed
		and event.device != InputEvent.DEVICE_ID_EMULATION
	):
		uses_mouse = true


## The first level is always open; every other one once the one before has a star.
func is_unlocked(index: int) -> bool:
	if index <= 0:
		return true
	if index >= levels.size():
		return false
	return SaveManager.best_stars(levels[index - 1].id) >= 1


## True if a level follows the current one and it is unlocked ("Weiter").
func can_continue() -> bool:
	return is_unlocked(current_index + 1)


func start_level(index: int) -> void:
	current_index = index
	current_level = levels[index]
	start_game()


func start_next_level() -> void:
	start_level(current_index + 1)


## Starts the current level (again).
func start_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func go_to_level_select() -> void:
	get_tree().change_scene_to_file(LEVEL_SELECT_SCENE)


## "Spielen": the tutorial the first time, afterwards the level select.
func start_playing() -> void:
	if SaveManager.tutorial_seen():
		go_to_level_select()
	else:
		show_tutorial()


func show_tutorial() -> void:
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


## The tutorial was finished or skipped: remember it and go to the level select.
func finish_tutorial() -> void:
	SaveManager.set_tutorial_seen()
	go_to_level_select()


## After the tap on the splash (the main scene): the intro until it was played to
## its end once, afterwards the menu.
func start_from_splash() -> void:
	if SaveManager.intro_seen():
		go_to_menu()
	else:
		show_intro()


## The intro (INTRO_PLAN.md), the very first time. Its end leads to finish_intro().
func show_intro() -> void:
	var intro: Node = (load(INTRO_SCENE) as PackedScene).instantiate()
	intro.connect(&"finished", finish_intro)
	get_tree().change_scene_to_node(intro)


## The intro was played to its end: remember it and go to the menu (which starts
## the music).
func finish_intro() -> void:
	SaveManager.set_intro_seen()
	go_to_menu()


func show_result() -> void:
	get_tree().change_scene_to_file(RESULT_SCENE)


func finish_level(level: LevelData, score: int, stars: int, reason: Game.EndReason) -> void:
	last_score = score
	last_stars = stars
	last_end_reason = reason
	SaveManager.record(level.id, score, stars)
