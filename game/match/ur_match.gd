class_name UrMatch
extends RefCounted
## Turn sequence of one game: roll, then move or pass, until somebody wins or
## resigns. No timing or input, so it can be tested directly.

enum Phase { ROLL, MOVE, PASS, OVER }

var state: UrState
var phase := Phase.ROLL
## The last roll's individual dice, empty before the first roll.
var dice: Array[int] = []
## Legal moves for the current roll, while in the MOVE phase.
var moves: Array[UrMove] = []
var resigned := false

var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator, first := UrState.Player.LIGHT) -> void:
	_rng = rng
	state = UrState.new(first)


func roll_total() -> int:
	return UrDice.total(dice)


## Rolls for the current player. `forced` supplies the dice instead, for tests.
func roll(forced: Array[int] = []) -> void:
	if phase != Phase.ROLL:
		return
	dice = forced.duplicate() if not forced.is_empty() else UrDice.roll(_rng)
	moves = state.legal_moves(roll_total())
	phase = Phase.PASS if moves.is_empty() else Phase.MOVE


func play(move: UrMove) -> void:
	if phase != Phase.MOVE or not move in moves:
		return
	state.apply(move)
	moves = []
	phase = Phase.ROLL if state.winner == UrState.NOBODY else Phase.OVER


## Ends a turn in which nothing could move.
func pass_turn() -> void:
	if phase != Phase.PASS:
		return
	state.pass_turn()
	phase = Phase.ROLL


func resign(player: int) -> void:
	if phase == Phase.OVER:
		return
	resigned = true
	state.winner = UrState.other(player)
	moves = []
	phase = Phase.OVER
