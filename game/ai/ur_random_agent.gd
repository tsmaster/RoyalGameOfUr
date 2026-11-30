class_name UrRandomAgent
extends UrAgent
## Picks any legal move.

var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


func choose_move(_state: UrState, moves: Array[UrMove]) -> UrMove:
	return moves[_rng.randi_range(0, moves.size() - 1)]
