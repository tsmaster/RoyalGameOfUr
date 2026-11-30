extends GdUnitTestSuite
## Rules of the game, the turn sequence and the computer players.

const L := UrState.Player.LIGHT
const D := UrState.Player.DARK


func _froms(moves: Array[UrMove]) -> Array:
	return moves.map(func(move: UrMove) -> int: return move.from)


func _move_from(state: UrState, roll: int, from: int) -> UrMove:
	for move in state.legal_moves(roll):
		if move.from == from:
			return move
	return null


func test_dice_probabilities_sum_to_one() -> void:
	var sum := 0.0
	for p in UrDice.PROBABILITY:
		sum += p
	assert_float(sum).is_equal_approx(1.0, 0.0001)


func test_opening_offers_one_move_from_the_reserve() -> void:
	assert_array(_froms(UrState.new().legal_moves(3))).is_equal([0])


func test_zero_gives_no_moves() -> void:
	assert_array(UrState.new().legal_moves(0)).is_empty()


func test_cannot_land_on_own_piece() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 2)
	assert_array(_froms(state.legal_moves(2))).is_equal([2])


func test_capture_in_shared_row_returns_piece_to_reserve() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 5)
	state.relocate(D, 0, 7)
	var move := _move_from(state, 2, 5)
	assert_bool(move.captures).is_true()
	state.apply(move)
	assert_int(state.count_at(D, 0)).is_equal(UrState.PIECES)
	assert_int(state.current).is_equal(D)


func test_private_squares_do_not_capture() -> void:
	var state := UrState.new()
	state.relocate(D, 0, 2)
	assert_bool(_move_from(state, 2, 0).captures).is_false()


func test_shared_rosette_protects_its_occupant() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 6)
	state.relocate(D, 0, 8)
	assert_object(_move_from(state, 2, 6)).is_null()


func test_rosette_grants_another_turn() -> void:
	var state := UrState.new()
	state.apply(_move_from(state, 4, 0))
	assert_int(state.current).is_equal(L)


func test_bearing_off_needs_the_exact_roll() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 13)
	assert_object(_move_from(state, 3, 13)).is_null()
	assert_bool(_move_from(state, 2, 13).bears_off()).is_true()


func test_bearing_off_the_last_piece_wins() -> void:
	var state := UrState.new()
	for i in UrState.PIECES - 1:
		state.relocate(L, 0, UrState.HOME)
	state.relocate(L, 0, 14)
	state.apply(_move_from(state, 1, 14))
	assert_int(state.winner).is_equal(L)
	assert_array(state.legal_moves(1)).is_empty()


func test_clone_is_independent() -> void:
	var state := UrState.new()
	var copy := state.clone()
	copy.apply(copy.legal_moves(1)[0])
	assert_int(state.count_at(L, 0)).is_equal(UrState.PIECES)
	assert_int(state.current).is_equal(L)


func test_match_passes_the_turn_on_zero() -> void:
	var game := UrMatch.new(RandomNumberGenerator.new())
	game.roll([0, 0, 0, 0])
	assert_int(game.phase).is_equal(UrMatch.Phase.PASS)
	game.pass_turn()
	assert_int(game.state.current).is_equal(D)


func test_resigning_gives_the_other_player_the_win() -> void:
	var game := UrMatch.new(RandomNumberGenerator.new())
	game.resign(L)
	assert_int(game.state.winner).is_equal(D)
	assert_int(game.phase).is_equal(UrMatch.Phase.OVER)


func test_greedy_agent_prefers_a_capture() -> void:
	var state := UrState.new()
	state.relocate(L, 0, 5)
	state.relocate(D, 0, 7)
	var move := UrGreedyAgent.new().choose_move(state, state.legal_moves(2))
	assert_bool(move.captures).is_true()


## Also checks that greedy play is stronger than random play.
func test_computer_matches_finish_and_greedy_beats_random() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var agents: Array[UrAgent] = [UrGreedyAgent.new(), UrRandomAgent.new(rng)]
	var wins := [0, 0]
	for n in 100:
		var game := UrMatch.new(rng, n % 2 as UrState.Player)
		for turn in 2000:
			if game.phase == UrMatch.Phase.OVER:
				break
			game.roll()
			if game.phase == UrMatch.Phase.PASS:
				game.pass_turn()
				continue
			var agent := agents[game.state.current]
			game.play(agent.choose_move(game.state, game.moves))
		assert_int(game.phase).is_equal(UrMatch.Phase.OVER)
		wins[game.state.winner] += 1
	assert_int(wins[0]).is_greater(70)
