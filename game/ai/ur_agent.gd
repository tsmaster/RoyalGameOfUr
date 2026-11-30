class_name UrAgent
extends RefCounted
## A computer player. Subclasses override choose_move(). A tree search agent
## can be dropped in here: clone the state to explore moves, and weight rolls
## with UrDice.PROBABILITY.


## `moves` is state.legal_moves(roll) and is never empty. The state must not be
## modified.
func choose_move(_state: UrState, moves: Array[UrMove]) -> UrMove:
	return moves[0]
