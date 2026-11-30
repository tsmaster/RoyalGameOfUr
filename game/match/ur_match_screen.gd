class_name UrMatchScreen
extends UrScreen
## Runs one match: draws it, takes input for human players, and plays the
## computer's turns. Emits finished when there is a result, or abandoned when a
## match with no human players is stopped.

signal finished(headline: String, details: String)
signal abandoned

enum Item { RESUME, HOW_TO, RESIGN, KEEP_PLAYING, STOP }

var _settings: UrSettings
## One entry per player: a UrAgent, or null for a human.
var _agents: Array[UrAgent] = []
var _match: UrMatch
var _board: UrBoardView
var _menu: RetroMenu
var _help: RetroTextPanel
var _pause_items: RetroMenuItem
## Drives every delayed step, so pausing it pauses the match.
var _timer: Timer
var _next_step := Callable()
## The worker thread task choosing the computer's move, or -1.
var _task := -1
var _thought: UrMove
var _thinking_since := 0


func bind_dependencies(
	settings: UrSettings, agents: Array[UrAgent], rng: RandomNumberGenerator
) -> void:
	_settings = settings
	_agents = agents
	var first := UrState.Player.LIGHT
	match settings.first:
		UrSettings.First.DARK:
			first = UrState.Player.DARK
		UrSettings.First.RANDOM:
			if rng.randi_range(0, 1) == 1:
				first = UrState.Player.DARK
	_match = UrMatch.new(rng, first)


func build() -> void:
	super.build()
	_board = UrBoardView.new()
	screen.add_child(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.move_pointed.connect(_select)
	_board.move_clicked.connect(_on_move_clicked)
	_board.confirm_clicked.connect(_confirm)
	_board.menu_clicked.connect(_open_pause_menu)

	_menu = add_menu(Vector2(320, 224))
	_menu.item_activated.connect(_on_menu_item)
	_menu.closed.connect(_resume)

	_help = RetroTextPanel.new()
	_help.centered = true
	_help.panel_size = Vector2(800, 560)
	screen.add_child(_help)
	_help.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_help.closed.connect(func() -> void: _menu.open(_pause_items))

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timeout)
	add_child(_timer)


func setup() -> void:
	_board.game = _match
	_board.names = [player_name(0), player_name(1)]
	_pause_items = _build_pause_menu()
	_begin_phase()


func get_match() -> UrMatch:
	return _match


func player_name(player: int) -> String:
	var side := "Light" if player == UrState.Player.LIGHT else "Dark"
	if _agents[player] != null:
		return "%s (computer)" % side
	if _human_count() == 1:
		return "%s (you)" % side
	return side


func _human_count() -> int:
	return _agents.count(null)


func _is_human_turn() -> bool:
	return _agents[_match.state.current] == null


func _is_paused() -> bool:
	return _timer.paused


## Seconds to wait, shortened by the fast play setting.
func _delay(seconds: float) -> float:
	return seconds * (0.35 if _settings.fast else 1.0)


func _schedule(seconds: float, step: Callable) -> void:
	_next_step = step
	_timer.start(_delay(seconds))


func _on_timeout() -> void:
	var step := _next_step
	_next_step = Callable()
	if step.is_valid():
		step.call()


## Sets up the board and prompt for the match's current phase.
func _begin_phase() -> void:
	var who := player_name(_match.state.current)
	_board.choices = []
	_board.selected = -1
	match _match.phase:
		UrMatch.Phase.ROLL:
			if _is_human_turn():
				_board.prompt = "%s: press Enter / A or click to roll" % who
			else:
				_board.prompt = "%s is rolling..." % who
				_schedule(0.7, _roll)
		UrMatch.Phase.MOVE:
			if _is_human_turn():
				_board.prompt = (
					"%s rolled %d. Choose a piece." % [who, _match.roll_total()]
				)
				_board.choices = _match.moves
				_select(0)
			else:
				_board.prompt = "%s rolled %d." % [who, _match.roll_total()]
				_think()
		UrMatch.Phase.PASS:
			var total := _match.roll_total()
			var reason := "No move." if total > 0 else "Nothing to move."
			_board.prompt = "%s rolled %d. %s" % [who, total, reason]
			_schedule(1.6, _pass)
		UrMatch.Phase.OVER:
			var winner := player_name(_match.state.winner)
			_board.prompt = "%s wins!" % winner
			_schedule(1.8, _report_result)
	_board.queue_redraw()


## Starts choosing the computer's move on a worker thread, so that a slow search
## does not freeze the screen. _process() picks up the answer.
func _think() -> void:
	var agent := _agents[_match.state.current]
	# The thread gets copies, since resigning changes the match.
	var state := _match.state.clone()
	var moves := _match.moves.duplicate()
	_thinking_since = Time.get_ticks_msec()
	_task = WorkerThreadPool.add_task(
		func() -> void: _thought = agent.choose_move(state, moves)
	)


func _process(_delta: float) -> void:
	if _task == -1 or not WorkerThreadPool.is_task_completed(_task):
		return
	_finish_thinking()
	# The match may have been resigned in the meantime.
	if _match.phase != UrMatch.Phase.MOVE:
		return
	_board.choices = [_thought]
	_board.selected = 0
	_board.queue_redraw()
	# Time spent thinking counts toward the pause before the move.
	var spent := (Time.get_ticks_msec() - _thinking_since) / 1000.0
	var wait := maxf(_delay(1.0) - spent, 0.1)
	_next_step = _play.bind(_thought)
	_timer.start(wait)


## Waits for the thinking task, which must happen once for every task started.
func _finish_thinking() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func tear_down() -> void:
	_finish_thinking()


func _roll() -> void:
	_match.roll()
	_begin_phase()


func _pass() -> void:
	_match.pass_turn()
	_begin_phase()


func _play(move: UrMove) -> void:
	_board.choices = []
	_board.selected = -1
	_board.animate(
		_match.state.current, move, _delay(0.12), _finish_move.bind(move)
	)


func _finish_move(move: UrMove) -> void:
	# The match may have been resigned while the piece was moving.
	if _match.phase != UrMatch.Phase.MOVE:
		return
	_match.play(move)
	if move.rosette and _match.phase == UrMatch.Phase.ROLL:
		_board.prompt = "Rosette! Roll again."
		_board.queue_redraw()
		_schedule(0.8, _begin_phase)
	else:
		_begin_phase()


func _report_result() -> void:
	var winner := _match.state.winner
	var headline := "%s WINS" % ("LIGHT" if winner == 0 else "DARK")
	if _human_count() == 1:
		headline = "YOU WIN" if _agents[winner] == null else "YOU LOSE"
	var details := (
		"Pieces home: Light %d, Dark %d"
		% [
			_match.state.count_at(0, UrState.HOME),
			_match.state.count_at(1, UrState.HOME),
		]
	)
	if _match.resigned:
		details = "By resignation.\n" + details
	finished.emit(headline, details)


# --- human input ---------------------------------------------------------


## True while a human is picking which piece to move.
func _is_choosing() -> bool:
	return _is_human_turn() and not _board.choices.is_empty()


func _select(index: int) -> void:
	if not _is_choosing() or _is_paused():
		return
	_board.selected = posmod(index, _board.choices.size())
	_board.queue_redraw()


func _on_move_clicked(index: int) -> void:
	_select(index)
	_confirm()


## Rolls the dice, or moves the selected piece.
func _confirm() -> void:
	if _is_paused() or not _is_human_turn() or _timer.time_left > 0.0:
		return
	if _match.phase == UrMatch.Phase.ROLL:
		_roll()
	elif _is_choosing():
		_play(_board.choices[_board.selected])


func _unhandled_input(event: InputEvent) -> void:
	if _is_paused():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_open_pause_menu()
	elif event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_confirm()
	elif (
		event.is_action_pressed(&"ui_left", true)
		or event.is_action_pressed(&"ui_up", true)
	):
		get_viewport().set_input_as_handled()
		_select(_board.selected - 1)
	elif (
		event.is_action_pressed(&"ui_right", true)
		or event.is_action_pressed(&"ui_down", true)
	):
		get_viewport().set_input_as_handled()
		_select(_board.selected + 1)


# --- pause menu ----------------------------------------------------------


func _build_pause_menu() -> RetroMenuItem:
	var items := RetroMenuItem.new("pause")
	items.add_item("Resume", Item.RESUME)
	items.add_item("How to play", Item.HOW_TO)
	if _human_count() == 0:
		items.add_item("Stop watching", Item.STOP)
	else:
		var confirm := items.add_submenu("Resign")
		confirm.add_item("Keep playing", Item.KEEP_PLAYING)
		confirm.add_item("Yes, resign", Item.RESIGN)
	return items


func _open_pause_menu() -> void:
	if _is_paused() or _match.phase == UrMatch.Phase.OVER:
		return
	_timer.paused = true
	_board.set_paused(true)
	_menu.open(_pause_items)


func _resume() -> void:
	_timer.paused = false
	_board.set_paused(false)


func _on_menu_item(item: RetroMenuItem) -> void:
	match item.id:
		Item.RESUME, Item.KEEP_PLAYING:
			_menu.close()
		Item.HOW_TO:
			_menu.visible = false
			_help.open(UrText.HOW_TO_PLAY, "How to play", true)
		Item.STOP:
			abandoned.emit()
		Item.RESIGN:
			# Against the computer the human resigns, whoever's turn it is.
			var loser: int = _match.state.current
			if _human_count() == 1:
				loser = _agents.find(null)
			_timer.stop()
			_board.stop_animation()
			_match.resign(loser)
			_menu.close()
			_report_result()
