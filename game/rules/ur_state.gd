class_name UrState
extends RefCounted
## The position in a game of Ur, with the Finkel rules. Independent of the
## scene tree, and cheap to clone for tree search. The dice roll is not part of
## the state: it is passed to legal_moves().
##
## A piece is described by its progress along its owner's path: 0 is the
## reserve, 1 to 4 the owner's entry squares, 5 to 12 the shared middle row,
## 13 and 14 the owner's exit squares, and HOME (15) borne off.

enum Player { LIGHT, DARK }

const PIECES := 7
const HOME := 15
const FIRST_SHARED := 5
const LAST_SHARED := 12
const ROSETTES: Array[int] = [4, 8, 14]
## The rosette in the shared row.
const CENTER := 8
const NOBODY := -1

## Whose turn it is.
var current := Player.LIGHT
var winner := NOBODY

## PIECES entries for LIGHT, then PIECES for DARK.
var _progress := PackedInt32Array()


func _init(first := Player.LIGHT) -> void:
	current = first
	_progress.resize(PIECES * 2)


static func other(player: int) -> Player:
	return Player.DARK if player == Player.LIGHT else Player.LIGHT


static func is_shared(progress: int) -> bool:
	return progress >= FIRST_SHARED and progress <= LAST_SHARED


static func is_rosette(progress: int) -> bool:
	return progress in ROSETTES


func clone() -> UrState:
	var copy := UrState.new(current)
	copy.winner = winner
	copy._progress = _progress.duplicate()
	return copy


## How many of `player`'s pieces are at `progress`. Only the reserve (0) and
## HOME can hold more than one.
func count_at(player: int, progress: int) -> int:
	var count := 0
	for i in PIECES:
		if _progress[player * PIECES + i] == progress:
			count += 1
	return count


## The progress of one of `player`'s pieces, 0 to PIECES - 1.
func progress_of(player: int, piece: int) -> int:
	return _progress[player * PIECES + piece]


## Moves one of `player`'s pieces, ignoring the rules. For setting up
## positions in tests and tools. Returns false if no piece is at `from`.
func relocate(player: int, from: int, to: int) -> bool:
	for i in PIECES:
		if _progress[player * PIECES + i] == from:
			_progress[player * PIECES + i] = to
			return true
	return false


## The current player's moves for a roll, ordered by starting progress. Empty
## if the roll is 0, nothing can move, or the game is over.
func legal_moves(roll: int) -> Array[UrMove]:
	var moves: Array[UrMove] = []
	if roll <= 0 or winner != NOBODY:
		return moves
	var opponent := other(current)
	for from in HOME:
		if count_at(current, from) == 0:
			continue
		var to := from + roll
		# Bearing off needs the exact roll.
		if to > HOME:
			continue
		if to < HOME and count_at(current, to) > 0:
			continue
		var captures := is_shared(to) and count_at(opponent, to) > 0
		# A piece on a rosette cannot be captured.
		if captures and is_rosette(to):
			continue
		var move := UrMove.new(from, to)
		move.captures = captures
		move.rosette = is_rosette(to)
		moves.append(move)
	return moves


## Plays a move returned by legal_moves() and passes the turn, unless it landed
## on a rosette or won the game.
func apply(move: UrMove) -> void:
	relocate(current, move.from, move.to)
	if move.captures:
		relocate(other(current), move.to, 0)
	if count_at(current, HOME) == PIECES:
		winner = current
	elif not move.rosette:
		pass_turn()


func pass_turn() -> void:
	current = other(current)
