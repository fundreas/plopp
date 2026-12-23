extends "res://tests/test_base.gd"
## The offer to put the game on the home screen (InstallPrompt), over the menu.


func run_tests() -> void:
	_test_offer_for()
	await _test_hidden_outside_browser()
	await _test_steps()
	await _test_ask()


func _test_offer_for() -> void:
	var none := InstallPrompt.Offer.NONE
	_check_eq(InstallPrompt.offer_for(false, false, true, true), none, "no browser: no offer")
	_check_eq(InstallPrompt.offer_for(true, true, true, true), none, "from the home screen: none")
	_check_eq(
		InstallPrompt.offer_for(true, false, true, false),
		InstallPrompt.Offer.ASK,
		"the browser can be asked: its dialog"
	)
	_check_eq(
		InstallPrompt.offer_for(true, false, false, true),
		InstallPrompt.Offer.STEPS,
		"iOS in the browser: the steps"
	)
	_check_eq(InstallPrompt.offer_for(true, false, false, false), none, "neither: no offer")


func _open_menu() -> InstallPrompt:
	GameState.go_to_menu()
	_check(await _wait_for_scene("MainMenu"), "menu opened")
	return _scene_node("%InstallPrompt")


func _test_hidden_outside_browser() -> void:
	reset_save()
	InstallPrompt.asked = false
	var prompt := await _open_menu()
	_check(InstallPrompt.asked, "the offer had its turn at the first menu")
	_check(not prompt.visible, "no offer outside a browser")
	await _tap_button("%HowToButton")
	_check(await _wait_for_scene("Tutorial"), "the menu works without the offer")


func _test_steps() -> void:
	reset_save()
	var prompt := await _open_menu()
	var closed: Array[bool] = []
	prompt.closed.connect(func() -> void: closed.append(true))
	prompt.open(InstallPrompt.Offer.STEPS)
	await get_tree().process_frame
	_check(prompt.visible, "the offer shows")
	_check(_scene_node("%InstallPrompt/%InstallButton").visible, "Installieren shows")
	_check(not _scene_node("%InstallPrompt/%Steps").visible, "no steps before Installieren")
	_check_eq(_scene_node("%InstallPrompt/%InstallSkipButton").text, "Überspringen", "skip button")
	# The offer covers the menu: the buttons under it do not react.
	var music_on := SaveManager.switch_on(SaveManager.MUSIC)
	await _tap_button("%SoundSwitches/Music")
	_check_eq(SaveManager.switch_on(SaveManager.MUSIC), music_on, "menu covered by the offer")

	await _tap_button("%InstallPrompt/%InstallButton")
	_check(_scene_node("%InstallPrompt/%Steps").visible, "Installieren shows the steps on iOS")
	_check(
		not _scene_node("%InstallPrompt/%InstallButton").visible, "the steps replace Installieren"
	)
	_check_eq(
		_scene_node("%InstallPrompt/%InstallSkipButton").text, "Weiter", "skip turns into Weiter"
	)
	_check(prompt.visible and closed.is_empty(), "the offer stays while the steps show")
	await _tap_button("%InstallPrompt/%InstallSkipButton")
	_check(not prompt.visible, "Weiter closes the offer")
	_check_eq(closed.size(), 1, "closed once")

	await _tap_button("%SoundSwitches/Music")
	_check_eq(SaveManager.switch_on(SaveManager.MUSIC), not music_on, "menu reacts afterwards")
	await _tap_button("%SoundSwitches/Music")
	await _tap_button("%PlayButton")
	_check(await _wait_for_scene("Tutorial"), "Spielen after the offer")

	# Back at the menu the offer does not come again.
	prompt = await _open_menu()
	_check(not prompt.visible, "no second offer in the same session")
	prompt.open(InstallPrompt.Offer.STEPS)
	await get_tree().process_frame
	await _tap_button("%InstallPrompt/%InstallSkipButton")
	_check(not prompt.visible, "Überspringen closes the offer")
	reset_save()


func _test_ask() -> void:
	var prompt := await _open_menu()
	prompt.open(InstallPrompt.Offer.ASK)
	await get_tree().process_frame
	await _tap_button("%InstallPrompt/%InstallButton")
	_check(prompt.waiting, "Installieren asks the browser")
	_check(
		_scene_node("%InstallPrompt/%InstallButton").disabled, "no second dialog while one is open"
	)
	_check(
		not _scene_node("%InstallPrompt/%Steps").visible, "no steps where the browser has a dialog"
	)
	_check(prompt.visible, "the offer waits for the browser's answer")
	prompt.close()
	_check(not prompt.visible and not prompt.waiting, "answered: the offer is gone")
	reset_save()
