class_name UrEvaluator
extends RefCounted
## Estimates who is ahead in an unfinished game, for tree search. Each side
## scores the squares its pieces have covered, adjusted by the terms below. The
## weights are variables so that tools/ur_tournament.gd can compare them.

## Extra for a piece that has been borne off and can no longer be captured.
var home_bonus := 3.0
## Extra for holding the shared rosette, which is safe and blocks the opponent.
var center_bonus := 4.0
## Extra for a piece past the shared row.
var exit_bonus := 0.0
## An exposed piece loses (its progress + this) times its chance of capture.
var risk_base := 0.0
## Share of that loss counted for the player about to move, who may escape.
var mover_risk := 0.0
## Value of being the player about to move.
var tempo := 2.0
## Score difference that counts as a clear lead.
var scale := 30.0


## From `player`'s view, strictly between -1 and 1 unless the game is over.
func evaluate(state: UrState, player: int) -> float:
	if state.winner != UrState.NOBODY:
		return 1.0 if state.winner == player else -1.0
	var lead := (
		side_score(state, player) - side_score(state, UrState.other(player))
	)
	return tanh(lead / scale)


func side_score(state: UrState, player: int) -> float:
	var to_move := state.current == player
	var score := tempo if to_move else 0.0
	for piece in UrState.PIECES:
		var progress := state.progress_of(player, piece)
		score += progress
		if progress == UrState.HOME:
			score += home_bonus
		elif progress > UrState.LAST_SHARED:
			score += exit_bonus
		elif progress == UrState.CENTER:
			score += center_bonus
		elif UrState.is_shared(progress):
			var risk := UrGreedyAgent.capture_risk(state, player, progress)
			var share := mover_risk if to_move else 1.0
			score -= risk * share * (progress + risk_base)
	return score
