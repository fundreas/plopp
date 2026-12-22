extends Node
## Global game state: current level, last result and scene changes (PLAN.md section 6).

const MENU_SCENE := "res://scenes/main_menu.tscn"
const GAME_SCENE := "res://scenes/game.tscn"
const RESULT_SCENE := "res://scenes/result.tscn"
# Loaded at runtime, not preloaded: a preload here would load the face images while
# the editor is still importing them on a fresh checkout.
const BALANCING_PATH := "res://data/balancing.tres"
const FIRST_LEVEL_PATH := "res://data/levels/face.tres"

var balancing: Balancing = load(BALANCING_PATH)
var current_level: LevelData = load(FIRST_LEVEL_PATH)
var last_score: int = 0
var last_stars: int = 0
var last_end_reason: Game.EndReason = Game.EndReason.DONE


func start_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func go_to_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func show_result() -> void:
	get_tree().change_scene_to_file(RESULT_SCENE)


func finish_level(score: int, stars: int, reason: Game.EndReason) -> void:
	last_score = score
	last_stars = stars
	last_end_reason = reason
