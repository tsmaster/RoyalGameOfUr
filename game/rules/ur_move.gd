class_name UrMove
extends RefCounted
## One legal move: a piece advancing along its owner's path.

## Progress the piece starts from (0 is the reserve).
var from := 0
## Progress the piece ends on (UrState.HOME means borne off).
var to := 0
## An opposing piece on the destination goes back to its reserve.
var captures := false
## The destination is a rosette, so the same player goes again.
var rosette := false


func _init(p_from := 0, p_to := 0) -> void:
	from = p_from
	to = p_to


func bears_off() -> bool:
	return to == UrState.HOME
