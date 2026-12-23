class_name PauseMenu
extends Control
## The pause dialog of a round: "Weiter", the two sound switches and "Menü". While
## it is open the scene tree is paused (this node and the SoundManager keep going)
## and everything is silent (`SoundManager.quiet`): the music goes on afterwards.
##
## It also watches for "back": the phone's or browser's back navigation and Escape
## do not leave the round but ask for the pause (`requested`; the game decides).
## A browser cannot refuse going back, so a history entry of our own is put on top
## for the round: going back only removes that, and it is put there again.

## Back navigation or Escape while the dialog is closed.
signal requested

const WEB_PUSH := "history.pushState({pickelPlopp: 'game'}, '')"

var _watching := false
var _web_callback: JavaScriptObject = null

@onready var _panel: PanelContainer = %Panel
@onready var _resume_button: Button = %ResumeButton
@onready var _menu_button: Button = %MenuButton


func _ready() -> void:
	visible = false
	_panel.add_theme_stylebox_override("panel", Style.panel())
	_resume_button.pressed.connect(close)
	_menu_button.pressed.connect(_to_menu)


func _exit_tree() -> void:
	get_tree().paused = false
	SoundManager.quiet = false
	if not _watching:
		return
	get_tree().quit_on_go_back = true
	if _web_callback != null:
		JavaScriptBridge.get_interface("window").removeEventListener("popstate", _web_callback)
		# Our own history entry goes away with the round.
		JavaScriptBridge.eval("history.back()", true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _watching:
		requested.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _watching or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if visible:
		close()
	else:
		requested.emit()


## From now on "back" asks for the pause instead of leaving (a real round only).
func watch_back() -> void:
	_watching = true
	get_tree().quit_on_go_back = false
	if OS.has_feature("web"):
		JavaScriptBridge.eval(WEB_PUSH, true)
		_web_callback = JavaScriptBridge.create_callback(_on_web_back)
		JavaScriptBridge.get_interface("window").addEventListener("popstate", _web_callback)


func open() -> void:
	visible = true
	get_tree().paused = true
	SoundManager.quiet = true


func close() -> void:
	visible = false
	get_tree().paused = false
	SoundManager.quiet = false


func _to_menu() -> void:
	get_tree().paused = false
	GameState.go_to_menu()


func _on_web_back(_arguments: Array) -> void:
	JavaScriptBridge.eval(WEB_PUSH, true)
	requested.emit()
