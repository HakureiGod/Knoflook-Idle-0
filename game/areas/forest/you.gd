class_name ForestYou
extends RefCounted
## You in the Forest: walking to where you tapped, and chopping the tree you chose.

## You stand beside the tree and the axe starts.
signal arrived(tree: int)

const NONE := -1
const BESIDE := 1.15  # metres from the middle of the tree
const IN_FRONT := 0.12
const HOPS := 3.2  # per second
const HOP := 0.13  # metres
const STRIKES_FOR := 0.16

var at := Vector2.ZERO
var faces_right := true
var swing: ForestSwing
## The tree you walk to or chop, or NONE.
var tree := NONE
var is_chopping := false
## Since the axe came down, in seconds.
var struck_for := 9.0

var _rules: ForestRules
var _paths: ForestPaths
var _way := PackedVector2Array()
var _walked_for := 0.0


func _init(rules: ForestRules, paths: ForestPaths) -> void:
	_rules = rules
	_paths = paths
	var content := AreaList.content("forest")
	swing = ForestSwing.new(content.swing)
	swing.struck.connect(_on_struck)
	at = Vector2(content.clearing.start[0], content.clearing.start[1])


func walk_to(place: Vector2) -> void:
	_stop()
	_way = _paths.way(at, place)


## Walks to the side of the tree where you are, or the other one if that is quicker to reach.
func go_chop(number: int) -> void:
	if tree == number and (is_chopping or is_walking()):
		return
	_stop()
	var foot: Vector2 = _rules.trees[number].foot
	var best := INF
	for side: float in [-1.0, 1.0]:
		var place := foot + Vector2(side * BESIDE, IN_FRONT)
		if not _paths.can_stand(place):
			continue
		var way := _paths.way(at, place)
		var far := _length(way)
		if far < best:
			best = far
			_way = way
	tree = number if best < INF else NONE
	if tree != NONE and at.distance_to(_way[-1]) < 0.05:
		_way.clear()
		_start_chopping()


func is_walking() -> bool:
	return not _way.is_empty()


## Where you are going.
func goal() -> Vector2:
	return _way[-1] if is_walking() else at


## How high you are in a hop, in metres.
func hop() -> float:
	return absf(sin(_walked_for * PI * HOPS)) * HOP if is_walking() else 0.0


func pass_time(delta: float) -> void:
	struck_for += delta
	if is_walking():
		_walked_for += delta
		_walk(float(AreaList.content("forest").walk_speed) * delta)
	elif is_chopping:
		if not _rules.is_standing(tree):
			_stop()
		else:
			swing.pass_time(delta)


func _walk(far: float) -> void:
	while far > 0.0 and is_walking():
		var next := _way[0]
		if absf(next.x - at.x) > 0.05:
			faces_right = next.x > at.x
		var left := at.distance_to(next)
		at = at.move_toward(next, far)
		far -= left
		if at.is_equal_approx(next):
			_way.remove_at(0)
	if not is_walking():
		_walked_for = 0.0
		if tree != NONE:
			_start_chopping()


func _start_chopping() -> void:
	if not _rules.is_standing(tree):
		_stop()
		return
	faces_right = _rules.trees[tree].foot.x > at.x
	is_chopping = true
	swing.start()
	arrived.emit(tree)


func _stop() -> void:
	_way.clear()
	_walked_for = 0.0
	tree = NONE
	is_chopping = false


func _on_struck(times: float, _is_good: bool, is_big: bool) -> void:
	struck_for = 0.0
	_rules.chop(tree, times, is_big)


func _length(way: PackedVector2Array) -> float:
	var total := 0.0
	var here := at
	for place: Vector2 in way:
		total += here.distance_to(place)
		here = place
	return total if not way.is_empty() else INF
