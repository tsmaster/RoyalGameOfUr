extends GdUnitTestSuite
## The tree search adapter, evaluation and Hard computer player.

const L := UrState.Player.LIGHT
const D := UrState.Player.DARK


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_rolling_is_a_chance_node_with_five_outcomes() -> void:
	var game := UrGameState.new(UrState.new())
	assert_bool(game.is_chance_node()).is_true()
	assert_array(game.get_legal_moves()).is_empty()
	var sum := 0.0
	for pair: Array in game.get_chance_outcomes():
		sum += pair[1]
	assert_int(game.get_chance_outcomes().size()).is_equal(5)
	assert_float(sum).is_equal_approx(1.0, 0.0001)


func test_a_roll_of_zero_only_allows_a_pass() -> void:
	var game := UrGameState.new(UrState.new())
	game.apply_move(0)
	assert_array(game.get_legal_moves()).is_equal([UrGameState.PASS])
	game.apply_move(UrGameState.PASS)
	assert_int(game.get_current_player()).is_equal(D)
	assert_bool(game.is_chance_node()).is_true()


func test_a_rosette_keeps_the_turn() -> void:
	var game := UrGameState.new(UrState.new())
	game.apply_move(4)
	game.apply_move(game.get_legal_moves()[0])
	assert_int(game.get_current_player()).is_equal(L)
	assert_bool(game.is_chance_node()).is_true()


func test_clone_does_not_share_the_position() -> void:
	var game := UrGameState.new(UrState.new(), 2)
	var copy := game.clone()
	copy.apply_move(copy.get_legal_moves()[0])
	assert_int(game.ur.count_at(L, 0)).is_equal(UrState.PIECES)
	assert_int(game.roll).is_equal(2)


func test_evaluation_is_opposite_for_the_two_players() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 9)
	state.relocate(D, 0, 6)
	var evaluator := UrEvaluator.new()
	assert_float(evaluator.evaluate(state, L)).is_equal_approx(
		-evaluator.evaluate(state, D), 0.0001
	)


func test_evaluation_favors_the_side_that_is_ahead() -> void:
	var state := UrState.new()
	state.relocate(L, 0, UrState.HOME)
	assert_float(UrEvaluator.new().evaluate(state, L)).is_between(0.1, 0.99)


func test_search_takes_a_winning_move() -> void:
	var state := UrState.new()
	for i in UrState.PIECES - 1:
		state.relocate(L, 0, UrState.HOME)
	state.relocate(L, 0, 13)
	var moves := state.legal_moves(2)
	var move := UrSearchAgent.new(_rng(1)).choose_move(state, moves)
	assert_bool(move.bears_off()).is_true()


func test_search_returns_one_of_the_offered_moves_unchanged_state() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 5)
	state.relocate(D, 0, 7)
	var moves := state.legal_moves(2)
	var move := UrSearchAgent.new(_rng(1)).choose_move(state, moves)
	assert_bool(move in moves).is_true()
	assert_int(state.count_at(L, 5)).is_equal(1)
	assert_int(state.count_at(D, 7)).is_equal(1)


## A short check at depth 2. tools/ur_tournament.gd measures strength properly.
func test_search_is_not_weaker_than_greedy() -> void:
	var rng := _rng(7)
	var agents: Array[UrAgent] = [
		UrSearchAgent.new(rng, 2), UrGreedyAgent.new()
	]
	var wins := 0
	const GAMES := 100
	for n in GAMES:
		var game := UrMatch.new(rng, (n / 2) % 2 as UrState.Player)
		var side := n % 2
		while game.phase != UrMatch.Phase.OVER:
			game.roll()
			if game.phase == UrMatch.Phase.PASS:
				game.pass_turn()
				continue
			var agent := agents[0 if game.state.current == side else 1]
			game.play(agent.choose_move(game.state, game.moves))
		if game.state.winner == side:
			wins += 1
	assert_int(wins).is_greater(45)
