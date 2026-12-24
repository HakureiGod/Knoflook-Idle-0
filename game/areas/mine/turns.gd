class_name MineTurns
extends RefCounted
## Takes turns between a few kinds of surprises, so you see all of them before one comes back.


## The kind for the one with this number, counted from 0. The first round always has the given order.
static func pick(kinds: Array, number: int, seed_number: int) -> String:
	var order := kinds.duplicate()
	var part := number / kinds.size()
	if part > 0:
		var luck := RandomNumberGenerator.new()
		luck.seed = hash(Vector3i(seed_number, part, 5))
		for last: int in range(order.size() - 1, 0, -1):
			var other := luck.randi_range(0, last)
			var kept: String = order[last]
			order[last] = order[other]
			order[other] = kept
	return order[number % order.size()]
