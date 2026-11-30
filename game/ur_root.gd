class_name UrRoot
extends Context
## Root context. It owns the settings and random numbers, and mounts one screen
## at a time. Each mount_*() function is written out by hand so the call to the
## child's bind_dependencies() is type-checked.

var settings := UrSettings.new()
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	_bind_gamepad(&"ui_accept", JOY_BUTTON_A)
	_bind_gamepad(&"ui_cancel", JOY_BUTTON_B)
	rng.randomize()
	await start()
	await mount_main_menu()


func mount_main_menu() -> bool:
	var menu := UrMainMenu.new()
	menu.chosen.connect(_on_menu_choice)
	return await replace_child(menu)


func mount_settings() -> bool:
	var screen := UrSettingsScreen.new()
	screen.back_requested.connect(mount_main_menu)
	return await replace_child(
		screen, func() -> void: screen.bind_dependencies(settings)
	)


## `mode` is UrMainMenu.Choice.VS_COMPUTER, TWO_PLAYERS or WATCH.
func mount_match(mode: int) -> bool:
	var screen := UrMatchScreen.new()
	screen.finished.connect(
		func(headline: String, details: String) -> void:
			mount_results(mode, headline, details)
	)
	screen.abandoned.connect(mount_main_menu)
	var agents := make_agents(mode)
	return await replace_child(
		screen, func() -> void: screen.bind_dependencies(settings, agents, rng)
	)


func mount_results(mode: int, headline: String, details: String) -> bool:
	var results := UrResults.new()
	results.rematch_requested.connect(mount_match.bind(mode))
	results.menu_requested.connect(mount_main_menu)
	return await replace_child(
		results, func() -> void: results.bind_dependencies(headline, details)
	)


## One entry per player: the computer player, or null for a human. Against the
## computer, the human plays Light.
func make_agents(mode: int) -> Array[UrAgent]:
	var agents: Array[UrAgent] = [null, null]
	if mode == UrMainMenu.Choice.VS_COMPUTER:
		agents[UrState.Player.DARK] = _make_agent()
	elif mode == UrMainMenu.Choice.WATCH:
		agents = [_make_agent(), _make_agent()]
	return agents


func _make_agent() -> UrAgent:
	match settings.level:
		UrSettings.Level.EASY:
			return UrRandomAgent.new(rng)
		UrSettings.Level.HARD:
			return UrSearchAgent.new(rng)
	return UrGreedyAgent.new()


func _on_menu_choice(choice: int) -> void:
	match choice:
		UrMainMenu.Choice.SETTINGS:
			mount_settings()
		UrMainMenu.Choice.QUIT:
			get_tree().quit()
		_:
			mount_match(choice)


## Adds a gamepad button to a built-in action if it is not already there.
func _bind_gamepad(action: StringName, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
