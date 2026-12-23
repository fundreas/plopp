class_name InstallPrompt
extends Control
## The offer to put the game on the phone's home screen, laid over the main menu
## the first time it shows in a browser tab: "Installieren" and "Überspringen".
## Started from the home screen (or outside a browser) it never shows.
##
## A page can only trigger the installation where the browser hands it the means
## (Chrome's `beforeinstallprompt`, kept as `window.ploppInstall` by the script in
## the export preset's head include): there "Installieren" opens the browser's own
## dialog. Safari on iOS has no such thing, so there the button shows the three
## steps the player has to take (Teilen, "Zum Home-Bildschirm", "Hinzufügen").
## Other browsers can do neither and get no offer.

## The offer is gone: skipped, installed or declined.
signal closed

enum Offer { NONE, ASK, STEPS }

const JS_STANDALONE := (
	"window.matchMedia('(display-mode: standalone)').matches" + " || navigator.standalone === true"
)
const JS_CAN_ASK := "!!window.ploppInstall"
const JS_IOS := (
	"/iPad|iPhone|iPod/.test(navigator.userAgent)"
	+ " || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)"
)
## Opens the browser's install dialog; `window.ploppAnswer` is its outcome later on.
const JS_ASK := (
	"(() => { const p = window.ploppInstall; window.ploppInstall = null;"
	+ " window.ploppAnswer = '';"
	+ " try { p.prompt(); p.userChoice.then((c) => { window.ploppAnswer = c.outcome; },"
	+ " () => { window.ploppAnswer = 'failed'; }); }"
	+ " catch (e) { window.ploppAnswer = 'failed'; } })()"
)
const JS_ANSWER := "window.ploppAnswer || ''"
const ICON_SIZE := 48.0

## True once the offer had its turn: it shows at the start, not at every return to
## the menu.
static var asked: bool = false
## The offer the next start shows instead of asking the browser (tests; -1: detect()).
static var start_offer: int = -1

## What "Installieren" does (NONE: the offer is not shown).
var offer: Offer = Offer.NONE
## True while the browser's own dialog is open.
var waiting: bool = false

@onready var _install_button: Button = %InstallButton
@onready var _skip_button: Button = %InstallSkipButton
@onready var _steps: PanelContainer = %Steps
@onready var _share_icon: Control = %ShareIcon


## What to offer: nothing outside a browser or from the home screen, the browser's
## dialog where it can be asked for, the steps on iOS.
static func offer_for(web: bool, standalone: bool, can_ask: bool, ios: bool) -> Offer:
	if not web or standalone:
		return Offer.NONE
	if can_ask:
		return Offer.ASK
	if ios:
		return Offer.STEPS
	return Offer.NONE


static func detect() -> Offer:
	if not OS.has_feature("web"):
		return Offer.NONE
	return offer_for(true, _js_true(JS_STANDALONE), _js_true(JS_CAN_ASK), _js_true(JS_IOS))


func _ready() -> void:
	var panel := Style.panel()
	panel.set_content_margin_all(28.0)
	_steps.add_theme_stylebox_override("panel", panel)
	_share_icon.draw.connect(_draw_share_icon)
	_install_button.pressed.connect(_on_install_pressed)
	_skip_button.pressed.connect(close)
	hide()
	set_process(false)
	if not asked:
		asked = true
		open(detect() if start_offer < 0 else start_offer as Offer)


func _process(_delta: float) -> void:
	# Accepted or declined: either way the player goes on to the menu.
	if OS.has_feature("web") and str(JavaScriptBridge.eval(JS_ANSWER, true)) != "":
		close()


## Shows the offer (NONE: stays hidden).
func open(what: Offer) -> void:
	offer = what
	waiting = false
	_install_button.show()
	_install_button.disabled = false
	_steps.hide()
	_skip_button.text = "Überspringen"
	visible = offer != Offer.NONE


func close() -> void:
	waiting = false
	set_process(false)
	hide()
	closed.emit()


func _on_install_pressed() -> void:
	if offer == Offer.ASK:
		waiting = true
		_install_button.disabled = true
		if OS.has_feature("web"):
			JavaScriptBridge.eval(JS_ASK, true)
		set_process(true)
	else:
		_install_button.hide()
		_steps.show()
		_skip_button.text = "Weiter"


## The "Teilen" symbol of iOS: a box, open at the top, with an arrow pointing up.
func _draw_share_icon() -> void:
	var unit := ICON_SIZE / 48.0
	var box := PackedVector2Array(
		[Vector2(16, 20), Vector2(8, 20), Vector2(8, 44), Vector2(40, 44), Vector2(40, 20)]
	)
	box.append(Vector2(32, 20))
	var arrow := PackedVector2Array([Vector2(15, 12), Vector2(24, 3), Vector2(33, 12)])
	for i in box.size():
		box[i] *= unit
	for i in arrow.size():
		arrow[i] *= unit
	var width := 5.0 * unit
	_share_icon.draw_polyline(box, Style.BLUE, width, true)
	_share_icon.draw_line(Vector2(24, 4) * unit, Vector2(24, 30) * unit, Style.BLUE, width, true)
	_share_icon.draw_polyline(arrow, Style.BLUE, width, true)


## Asks the browser a yes/no question. The answer comes back as text: a JavaScript
## boolean arrives in Godot as a number.
static func _js_true(code: String) -> bool:
	return str(JavaScriptBridge.eval("(%s) ? 'yes' : 'no'" % code, true)) == "yes"
