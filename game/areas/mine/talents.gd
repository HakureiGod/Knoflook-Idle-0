class_name MineTalents
extends RefCounted
## What the talents of your Worker do in the mine. MineHelper asks here before and after every hit.

const TWICE := 2.0
const AT_ONCE := 0.12  # seconds

var _rules: MineRules
var _luck := RandomNumberGenerator.new()
var _hits := 0
## Hits on this column.
var _streak := 0
## Seconds that they still go twice as fast.
var _fast_for := 0.0


func _init(rules: MineRules) -> void:
	_rules = rules


func has(id: String) -> bool:
	return _rules.helper.worker() != null and id in _rules.helper.worker().talents


func run(seconds: float) -> void:
	_fast_for = maxf(0.0, _fast_for - seconds)


func start_column() -> void:
	_streak = 0


## You did a power move.
func cheer() -> void:
	if has("team_spirit"):
		_fast_for = maxf(_fast_for, float(_data("team_spirit").seconds))


func is_fast() -> bool:
	return _fast_for > 0.0


## Seconds until the next hit, when it normally takes this many.
func wait(seconds: float) -> float:
	if has("double_tap") and _luck.randf() < float(_data("double_tap").chance):
		return minf(AT_ONCE, seconds)
	if is_fast():
		seconds /= TWICE
	if has("nose_for_ore") and _ores_in(_rules.helper.column) > 0:
		seconds /= float(_data("nose_for_ore").times)
	if has("rhythm"):
		seconds /= 1.0 + minf(_streak * float(_data("rhythm").each), float(_data("rhythm").most))
	if has("whirlwind") and _is_whirling():
		seconds /= float(_data("whirlwind").times)
	return seconds


## The hit goes on a new column, with quick feet.
func lands() -> bool:
	return has("quick_feet") and _streak == 0


## The extra hits that come after this one: {cell, times, talent}. had: what the block had left before it.
## tops: the highest block of every column they may dig in.
func after(hit: Dictionary, had: int, tops: Array[Vector2i]) -> Array[Dictionary]:
	_hits += 1
	_streak += 1
	var column: int = hit.cell.x
	var more: Array[Dictionary] = []
	var others := tops.filter(func(top: Vector2i) -> bool: return top.x != column)
	var own := tops.filter(func(top: Vector2i) -> bool: return top.x == column)
	if has("whole_row") and _is_turn("whole_row", _hits):
		for top: Vector2i in others:
			more.append({"cell": Vector2i(top.x, hit.cell.y), "times": 1.0, "talent": "whole_row"})
	if has("rock_throw") and _is_turn("rock_throw", _hits) and not others.is_empty():
		others.sort_custom(func(one: Vector2i, other: Vector2i) -> bool: return one.y < other.y)
		more.append({"cell": others[0], "times": 1.0, "talent": "rock_throw"})
	if has("crushing_blow") and _is_turn("crushing_blow", _hits) and not own.is_empty():
		more.append({"cell": own[0], "times": float(_data("crushing_blow").times), "talent": "crushing_blow"})
	if not hit.broke:
		return more
	if hit.ore != "":
		if has("shatter") and not own.is_empty():
			more.append({"cell": own[0], "times": whole(own[0]), "talent": "shatter"})
		if has("lucky_vein") and _luck.randf() < float(_data("lucky_vein").chance):
			_grow(hit.cell, hit.ore)
	if has("follow_through") and hit.damage > had and not own.is_empty() and not (has("shatter") and hit.ore != ""):
		more.append({"cell": own[0], "times": float(hit.damage - had) / _rules.power() / _rules.helper.worker().damage(), "talent": "follow_through"})
	if own.is_empty():
		if has("second_wind"):
			_fast_for = maxf(_fast_for, float(_data("second_wind").seconds))
		if has("quake"):
			for top: Vector2i in others:
				more.append({"cell": top, "times": float(_data("quake").times), "talent": "quake"})
	return more


## Extra gold for what was in this block.
func gold_for(hit: Dictionary) -> int:
	if hit.ore == "" or not has("gold_dust"):
		return 0
	var gold := _rules.book.more(Book.GOLD, int(_data("gold_dust").gold) * int(hit.ore_count))
	_rules.earn(Bag.GOLD, gold)
	return gold


func finds_gem() -> bool:
	return has("treasure") and _rules.helper.worker().blocks % int(_data("treasure").every) == 0


## If they go to this column rather than to the other one.
func prefers(column: int, other: int) -> bool:
	return has("nose_for_ore") and _ores_in(column) > _ores_in(other)


func _ores_in(column: int) -> int:
	return _rules.ground.dirt_left().filter(func(block: Vector2i) -> bool:
		return block.x == column and _rules.ground.ore_at(block) != "").size()


## How hard they have to hit this block to break it at once.
func whole(block: Vector2i) -> float:
	return float(_rules.ground.hits_left(block)) / _rules.power()


## Turns plain dirt next to this cell into ore.
func _grow(cell: Vector2i, ore: String) -> void:
	for step: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _rules.ground.is_dirt(cell + step) and _rules.ground.ore_at(cell + step) == "":
			_rules.ground.put_ore(cell + step, ore)
			return


func _is_turn(id: String, number: int) -> bool:
	return number % int(_data(id).every) == 0


func _is_whirling() -> bool:
	var whole := int(_data("whirlwind").every) + int(_data("whirlwind").count)
	return _hits % whole >= int(_data("whirlwind").every)


func _data(id: String) -> Dictionary:
	return Worker.talent_data(id)
