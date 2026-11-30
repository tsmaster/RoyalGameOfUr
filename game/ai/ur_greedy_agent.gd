class_name UrGreedyAgent
extends UrAgent
## Scores each move on its immediate result and on the chance that the moved
## piece is captured next turn. It does not search ahead.

const BEAR_OFF := 12.0
const ROSETTE := 10.0
const CAPTURE := 8.0
const SAFE_HAVEN := 4.0


func choose_move(state: UrState, moves: Array[UrMove]) -> UrMove:
	var best := moves[0]
	var best_score := -INF
	for move in moves:
		var score := score_move(state, move)
		if score > best_score:
			best = move
			best_score = score
	return best


func score_move(state: UrState, move: UrMove) -> float:
	var next := state.clone()
	next.apply(move)
	var player := state.current
	var score := float(move.to - move.from)
	if move.bears_off():
		score += BEAR_OFF
	if move.rosette:
		score += ROSETTE
		if UrState.is_shared(move.to):
			score += SAFE_HAVEN
	if move.captures:
		# Capturing an advanced piece sets the opponent back further.
		score += CAPTURE + move.to
	# Losing a piece costs the progress it has made.
	score -= capture_risk(next, player, move.to) * (move.to + CAPTURE)
	score += capture_risk(state, player, move.from) * (move.from + CAPTURE)
	return score


## Chance that one opposing roll can capture `player`'s piece at `progress`.
static func capture_risk(state: UrState, player: int, progress: int) -> float:
	if not UrState.is_shared(progress) or UrState.is_rosette(progress):
		return 0.0
	var opponent := UrState.other(player)
	var risk := 0.0
	for roll in range(1, UrDice.COUNT + 1):
		var from := progress - roll
		if from >= 0 and state.count_at(opponent, from) > 0:
			risk += UrDice.PROBABILITY[roll]
	return risk
