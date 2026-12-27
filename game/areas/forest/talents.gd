class_name ForestTalents
extends RefCounted
## What the talents of your Workers do with trees. ForestHelpers asks here before and after every swing.

const TWICE := 2.0
const AT_ONCE := 0.15  # seconds
const TOUGH := 15.0  # health
const GEM := "amber"

var _rules: ForestRules
var _luck := RandomNumberGenerator.new()
## For each: {hits, streak: on this tree, fast_for: seconds that they still go twice as fast}.
var _states: Dictionary[Worker, Dictionary] = {}


func _init(rules: ForestRules) -> void:
	_rules = rules


func run(seconds: float) -> void:
	for who: Worker in _states:
		_states[who].fast_for = maxf(0.0, _states[who].fast_for - seconds)


func start_tree(who: Worker) -> void:
	_state(who).streak = 0


## You did a big swing.
func cheer() -> void:
	for who: Worker in _rules.helpers.crew():
		if has(who, "team_spirit"):
			_state(who).fast_for = maxf(_state(who).fast_for, _number("team_spirit", "seconds"))


static func has(who: Worker, id: String) -> bool:
	return id in who.talents


## Seconds until the next swing, when it normally takes this many.
func wait(who: Worker, seconds: float, tree: int) -> float:
	var state := _state(who)
	if has(who, "double_tap") and state.streak > 0 and _luck.randf() < _number("double_tap", "chance"):
		return minf(AT_ONCE, seconds)
	if state.fast_for > 0.0:
		seconds /= TWICE
	if has(who, "nose_for_ore") and _rules.trees[tree].most >= TOUGH:
		seconds /= _number("nose_for_ore", "times")
	if has(who, "rhythm"):
		seconds /= 1.0 + minf(state.streak * _number("rhythm", "each"), _number("rhythm", "most"))
	if has(who, "whirlwind") and state.hits % int(_number("whirlwind", "every") + _number("whirlwind", "count")) >= int(_number("whirlwind", "every")):
		seconds /= _number("whirlwind", "times")
	return seconds


## One swing, with everything that comes with it.
func hit(who: Worker, tree: int, from: Vector2) -> void:
	var state := _state(who)
	var damage: float = _rules.helpers.damage(who)
	var hard: float = damage * (_number("quick_feet", "tree_times") if has(who, "quick_feet") and state.streak == 0 else 1.0)
	state.hits += 1
	state.streak += 1
	if has(who, "crushing_blow") and _is_turn("crushing_blow", state.hits):
		hard += damage * _number("crushing_blow", "times")
	var spare: float = hard - _rules.trees[tree].health
	_rules.strike(tree, hard, who, from)
	var beside: Array[int] = _rules.beside(tree)
	if has(who, "whole_row") and _is_turn("whole_row", state.hits):
		_hit_all(beside, damage, who, from)
	if has(who, "rock_throw") and _is_turn("rock_throw", state.hits):
		_hit_all(beside.slice(0, 1), damage, who, from)
	if not _rules.is_standing(tree):
		_after_fall(who, tree, spare, damage, from)


func _after_fall(who: Worker, tree: int, spare: float, damage: float, from: Vector2) -> void:
	var beside: Array[int] = _rules.beside(tree)
	if has(who, "second_wind"):
		_state(who).fast_for = maxf(_state(who).fast_for, _number("second_wind", "seconds"))
	if has(who, "shatter"):
		_hit_all(beside.slice(0, 1), damage * _number("shatter", "tree_times"), who, from)
	if has(who, "follow_through") and spare > 0.0:
		_hit_all(beside.slice(0, 1), spare, who, from)
	if has(who, "quake"):
		_hit_all(beside, damage * _number("quake", "times"), who, from)
	if has(who, "gold_dust"):
		_rules.earn(Bag.GOLD, _rules.book.more(Book.GOLD, int(_number("gold_dust", "gold")) * int(_rules.tree_data(tree).logs)))
	if has(who, "lucky_vein") and _luck.randf() < _number("lucky_vein", "chance"):
		_rules.grow_now(tree)
	if has(who, "treasure") and who.trees % int(_number("treasure", "every_trees")) == 0:
		_rules.earn(GEM, 1)


func _hit_all(trees: Array[int], damage: float, who: Worker, from: Vector2) -> void:
	for tree: int in trees:
		_rules.strike(tree, damage, who, from)


func _state(who: Worker) -> Dictionary:
	if not _states.has(who):
		_states[who] = {"hits": 0, "streak": 0, "fast_for": 0.0}
	return _states[who]


func _is_turn(id: String, hits: int) -> bool:
	return hits % int(_number(id, "every")) == 0


func _number(id: String, of: String) -> float:
	return float(Worker.talent_data(id)[of])
