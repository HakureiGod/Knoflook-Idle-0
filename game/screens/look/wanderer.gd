class_name Wanderer
extends RefCounted
## A Worker who strolls from square to square and rests now and then. Only for the look test: real
## Workers get their jobs in Milestone 2.

const SPEED := 1.6
const REST := Vector2(0.6, 2.5)
const HOPS_PER_SECOND := 3.0
const HOP_HEIGHT := 2.0 / 16.0

## The Worker's feet, in metres.
var foot := Vector3.ZERO
var faces_right := false

var _map: GroundMap
var _luck: RandomNumberGenerator
var _square: Vector2i
var _goal: Vector2
var _rest := 0.0
var _walked := 0.0


func _init(map: GroundMap, square: Vector2i, luck: RandomNumberGenerator) -> void:
	_map = map
	_luck = luck
	_square = square
	_goal = _middle(square)
	foot = Vector3(_goal.x, 0.0, _goal.y)
	_rest = luck.randf_range(REST.x, REST.y)


func step(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		return
	var at := Vector2(foot.x, foot.z)
	if at.is_equal_approx(_goal):
		foot.y = 0.0
		_choose_next()
		return
	var next := at.move_toward(_goal, SPEED * delta)
	_walked += delta
	foot = Vector3(next.x, absf(sin(_walked * PI * HOPS_PER_SECOND)) * HOP_HEIGHT, next.y)


func _choose_next() -> void:
	_walked = 0.0
	if _luck.randf() < 0.3:
		_rest = _luck.randf_range(REST.x, REST.y)
	var sides: Array[Vector2i] = []
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if _map.can_walk(_square.x + side.x, _square.y + side.y):
			sides.append(side)
	if sides.is_empty():
		return
	var chosen := sides[_luck.randi() % sides.size()]
	_square += chosen
	_goal = _middle(_square)
	if chosen.x != 0:
		faces_right = chosen.x > 0


func _middle(square: Vector2i) -> Vector2:
	return Vector2(square) + Vector2(0.5, 0.5)
