class_name ForestYou
extends RefCounted
## You in the Forest: walking to where you tapped, and chopping the tree you chose.

## You stand beside the tree and the axe starts.
signal arrived(tree: int)

const NONE := -1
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
var _way := PackedVector2Array()
var _walked_for := 0.0


func _init(rules: ForestRules) -> void:
	_rules = rules
	var content := AreaList.content("forest")
	swing = ForestSwing.new(content.swing)
	swing.struck.connect(_on_struck)
	at = rules.you_at if rules.paths().can_stand(rules.you_at) else rules.start()


func walk_to(place: Vector2) -> void:
	_stop()
	_way = _rules.paths().way(at, place)


## Walks to the side of the tree where nobody stands, or the nearest one.
func go_chop(number: int) -> void:
	if tree == number and (is_chopping or is_walking()):
		return
	_stop()
	var found := _rules.way_to_tree(at, number) if _rules.can_chop(number) or not _rules.is_fallen(number) else {}
	if found.is_empty():
		_way = _rules.paths().way(at, _rules.trees[number].foot + Vector2(0.0, 1.3 if _rules.is_fallen(number) else 0.0))
		return
	tree = number
	_rules.your_tree = tree
	_way = found.way
	if _way.is_empty():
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
	_rules.you_at = at
	if not is_walking():
		_walked_for = 0.0
		if tree != NONE:
			_start_chopping()


func _start_chopping() -> void:
	if not _rules.can_chop(tree):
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
	_rules.your_tree = NONE
	is_chopping = false


func _on_struck(times: float, _is_good: bool, is_big: bool) -> void:
	struck_for = 0.0
	_rules.chop(tree, times, is_big)
