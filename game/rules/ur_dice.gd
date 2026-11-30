class_name UrDice
extends RefCounted
## Four two-sided dice: the roll is the number of marked corners showing.

const COUNT := 4
## PROBABILITY[n] is the chance of rolling n. A tree search can use this to
## weight its chance nodes.
const PROBABILITY: Array[float] = [0.0625, 0.25, 0.375, 0.25, 0.0625]


## Returns COUNT values, each 0 or 1.
static func roll(rng: RandomNumberGenerator) -> Array[int]:
	var dice: Array[int] = []
	for i in COUNT:
		dice.append(rng.randi_range(0, 1))
	return dice


static func total(dice: Array[int]) -> int:
	var sum := 0
	for value in dice:
		sum += value
	return sum
