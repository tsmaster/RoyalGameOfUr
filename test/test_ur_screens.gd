extends GdUnitTestSuite
## Screen routing and a full computer match played through the real screen.

var root: QuietRoot


## The root context without its automatic start.
class QuietRoot:
	extends UrRoot

	func _ready() -> void:
		pass


func before_test() -> void:
	root = auto_free(QuietRoot.new())
	add_child(root)
	await root.start()


func after_test() -> void:
	# Let queue_free() of removed contexts finish before orphans are counted.
	await get_tree().process_frame


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func test_menu_starts_a_match_against_the_computer() -> void:
	await root.mount_main_menu()
	_press(&"ui_accept")
	assert_object(root.get_child_context()).is_instanceof(UrMatchScreen)


func test_accept_rolls_then_moves() -> void:
	await root.mount_match(UrMainMenu.Choice.TWO_PLAYERS)
	var screen: UrMatchScreen = root.get_child_context()
	_press(&"ui_accept")
	assert_array(screen.get_match().dice).has_size(UrDice.COUNT)


func test_cancel_pauses_and_resign_reaches_results() -> void:
	await root.mount_match(UrMainMenu.Choice.VS_COMPUTER)
	_press(&"ui_cancel")
	_press(&"ui_down")
	_press(&"ui_down")
	_press(&"ui_accept")
	_press(&"ui_down")
	_press(&"ui_accept")
	assert_object(root.get_child_context()).is_instanceof(UrResults)


func test_watched_match_plays_to_the_results_screen() -> void:
	root.settings.fast = true
	Engine.time_scale = 40.0
	await root.mount_match(UrMainMenu.Choice.WATCH)
	var deadline := Time.get_ticks_msec() + 60000
	while (
		not root.get_child_context() is UrResults
		and Time.get_ticks_msec() < deadline
	):
		await get_tree().process_frame
	Engine.time_scale = 1.0
	assert_object(root.get_child_context()).is_instanceof(UrResults)


func _click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = point
	event.global_position = point
	get_viewport().push_input(event, true)


func test_clicking_rolls_then_moves_the_clicked_piece() -> void:
	await root.mount_match(UrMainMenu.Choice.TWO_PLAYERS)
	var screen: UrMatchScreen = root.get_child_context()
	var game := screen.get_match()
	_click(Vector2(480, 80))
	assert_array(game.dice).has_size(UrDice.COUNT)
	# Start again from a known roll.
	game.phase = UrMatch.Phase.ROLL
	screen._timer.stop()
	game.roll([1, 1, 0, 0] as Array[int])
	screen._begin_phase()
	_click(UrBoardView.spot(UrState.Player.LIGHT, 0))
	await await_millis(800)
	assert_int(game.state.count_at(UrState.Player.LIGHT, 2)).is_equal(1)


func test_hard_computer_moves_on_its_turn() -> void:
	root.settings.level = UrSettings.Level.HARD
	root.settings.first = UrSettings.First.DARK
	root.settings.fast = true
	await root.mount_match(UrMainMenu.Choice.VS_COMPUTER)
	var screen: UrMatchScreen = root.get_child_context()
	var game := screen.get_match()
	var deadline := Time.get_ticks_msec() + 20000
	while (
		game.state.current != UrState.Player.LIGHT
		and Time.get_ticks_msec() < deadline
	):
		await get_tree().process_frame
	assert_int(game.state.current).is_equal(UrState.Player.LIGHT)


func test_leaving_while_the_computer_thinks_is_safe() -> void:
	root.settings.level = UrSettings.Level.HARD
	await root.mount_match(UrMainMenu.Choice.WATCH)
	var screen: UrMatchScreen = root.get_child_context()
	screen._timer.stop()
	screen.get_match().roll([1, 1, 0, 0] as Array[int])
	screen._begin_phase()
	await root.mount_main_menu()
	assert_object(root.get_child_context()).is_instanceof(UrMainMenu)
