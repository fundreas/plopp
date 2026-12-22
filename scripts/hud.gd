class_name Hud
extends Control
## Score, combo, Aua meter and time left (PLAN.md section 4, phase 1).

@onready var _aua_bar: ProgressBar = %AuaBar
@onready var _score_label: Label = %ScoreLabel
@onready var _combo_label: Label = %ComboLabel
@onready var _time_label: Label = %TimeLabel
@onready var _banner: Label = %Banner


func set_score(score: int) -> void:
	_score_label.text = "Punkte %d" % score


## Shows the multiplier the next perfect pop would get.
func set_combo(streak: int, multiplier: float) -> void:
	var shown := (
		"%d" % multiplier
		if is_equal_approx(multiplier, roundf(multiplier))
		else "%.1f" % multiplier
	)
	_combo_label.text = "Combo ×" + shown
	_combo_label.modulate.a = 1.0 if streak > 0 else 0.45


func set_aua(aua: float, aua_max: float) -> void:
	_aua_bar.max_value = aua_max
	_aua_bar.value = aua


func set_time_left(seconds: float) -> void:
	var whole := ceili(seconds)
	_time_label.text = "Zeit %d:%02d" % [whole / 60, whole % 60]


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.visible = true
