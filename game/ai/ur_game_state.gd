class_name UrGameState
extends BDGGameState
## Presents a UrState to the bdg_board_game_ai searches. Rolling the dice is a
## chance node, whose outcomes are the totals 0 to 4. Moves are UrMove objects,
## or PASS when the roll allows none.

const NO_ROLL := -1
const PASS := "pass"

var ur: UrState
## The roll waiting to be used, or NO_ROLL when the dice are about to be thrown.
var roll := NO_ROLL
var evaluator: UrEvaluator


## Takes ownership of `p_ur`, so pass a clone if the original must not change.
func _init(
	p_ur: UrState, p_roll := NO_ROLL, p_evaluator: UrEvaluator = null
) -> void:
	ur = p_ur
	roll = p_roll
	evaluator = p_evaluator if p_evaluator != null else UrEvaluator.new()


func clone() -> BDGGameState:
	return UrGameState.new(ur.clone(), roll, evaluator)


func get_current_player() -> int:
	return ur.current


func is_chance_node() -> bool:
	return roll == NO_ROLL and not is_terminal()


func get_chance_outcomes() -> Array:
	var outcomes := []
	if is_chance_node():
		for total in UrDice.PROBABILITY.size():
			outcomes.append([total, UrDice.PROBABILITY[total]])
	return outcomes


func get_legal_moves() -> Array:
	if is_terminal() or is_chance_node():
		return []
	var moves: Array = ur.legal_moves(roll)
	return moves if not moves.is_empty() else [PASS]


## Takes a roll total at a chance node, otherwise a move.
func apply_move(move: Variant) -> void:
	if is_chance_node():
		roll = move
		return
	if move is UrMove:
		ur.apply(move)
	else:
		ur.pass_turn()
	roll = NO_ROLL


func is_terminal() -> bool:
	return ur.winner != UrState.NOBODY


func get_terminal_value(player: int) -> float:
	return 1.0 if ur.winner == player else -1.0


func evaluate(player: int) -> float:
	return evaluator.evaluate(ur, player)
