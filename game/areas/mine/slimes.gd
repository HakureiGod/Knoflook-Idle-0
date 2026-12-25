class_name MineSlimes
extends RefCounted
## In The Caverns a slime sometimes jumps out of a broken block. It hops around on top of the dirt for a while. Tap it a
## few times, and you get what it ate. It never hurts you.

signal came(slime: Dictionary)
signal hopped(slime: Dictionary)
## gives: {item: count} when that was the last tap, else {}.
signal struck(slime: Dictionary, gives: Dictionary)
signal went(slime: Dictionary)

## How many you got so far.
var beaten := 0
## {column, taps: that it still takes, stays: seconds, hops_in: seconds}
var here: Array[Dictionary] = []

var _content: Dictionary = AreaList.content("mine").slimes
var _rules: MineRules
var _luck := RandomNumberGenerator.new()


func _init(rules: MineRules) -> void:
	_rules = rules


func may_come(column: int) -> void:
	if _rules.ground.is_behind_gate(_rules.ground.top()) and _luck.randf() < chance():
		come(column)


## For each broken block. The cave animals in your book make it higher.
func chance() -> float:
	return float(_content.chance) * (1.0 + _rules.book.percent(Book.SLIMES) / 100.0)


## Also for the test menu.
func come(column: int) -> void:
	if here.size() >= int(_content.most):
		return
	var slime := {"column": column, "taps": int(_content.taps), "stays": float(_content.stays), "hops_in": _next_hop()}
	here.append(slime)
	came.emit(slime)


## One tap. It hops away a little later than it wanted.
func strike(slime: Dictionary) -> void:
	if slime not in here:
		return
	slime.taps -= 1
	if slime.taps > 0:
		struck.emit(slime, {})
		return
	here.erase(slime)
	beaten += 1
	var gives := _gives()
	for item: String in gives:
		_rules.earn(item, gives[item])
	struck.emit(slime, gives)


func seconds_to_next() -> float:
	var next := INF
	for slime: Dictionary in here:
		next = minf(next, maxf(0.0, minf(slime.stays, slime.hops_in)))
	return next


func run(seconds: float) -> void:
	for slime: Dictionary in here.duplicate():
		slime.stays -= seconds
		slime.hops_in -= seconds
		if slime.stays <= Clock.SAME_MOMENT:
			here.erase(slime)
			went.emit(slime)
		elif slime.hops_in <= Clock.SAME_MOMENT:
			slime.hops_in = _next_hop()
			var way := 1 if _luck.randf() < 0.5 else -1
			slime.column = slime.column + way if _rules.ground.is_inside(Vector2i(slime.column + way, 0)) else slime.column - way
			hopped.emit(slime)


func clear() -> void:
	here.clear()


func _next_hop() -> float:
	return _luck.randf_range(float(_content.hops_every[0]), float(_content.hops_every[1]))


func _gives() -> Dictionary:
	var row := _rules.ground.top()
	var gives := {Bag.GOLD: int(_content.gold) + row / int(_content.gold_rows),
		MineOres.pick(_luck, MineOres.PLAIN, row): int(_content.ores) + (int(_content.more_ores) if _rules.book.percent(Book.SLIMES) > 0 else 0)}
	if _luck.randf() < float(_content.gem_chance):
		gives[MineOres.pick(_luck, MineOres.GEMS, row)] = 1
	return gives
