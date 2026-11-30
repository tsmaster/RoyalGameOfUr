class_name UrAgent
extends RefCounted
## A computer player. Subclasses override choose_move(), which the match screen
## calls on a worker thread, so it must not touch the scene tree.


## `moves` is state.legal_moves(roll) and is never empty. The state must not be
## modified.
func choose_move(_state: UrState, moves: Array[UrMove]) -> UrMove:
	return moves[0]
