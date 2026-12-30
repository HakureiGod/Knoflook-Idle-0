class_name MineDrill
extends RefCounted
## Your Drill: it takes a whole column of its own from the top down, with one of your Workers on it. It burns coal
## that you put in its tank, and stands still without it. Its parts are gear, see the content of the Workshop.

signal moved(from: Vector2i, to: Vector2i)
## It dug a little. The same as what you get from a hit of your own.
signal struck(hit: Dictionary)
signal leveled(who: Worker)
## The tank is empty.
signal stopped

## The job of who rides it.
const JOB := "drill"
const NEEDS := "old_drill"
const GEAR := "drill"
const COAL := "coal"
const NONE := -1

## The screen turns this on. For digging while the game is closed, see MineNight.
var is_on := false
var column := 0
## What is left in the tank, also halfway a piece.
var coal := 0.0

var _content: Dictionary = AreaList.content("mine").drill
var _rules: MineRules
var _luck := RandomNumberGenerator.new()
var _next_in := 0.0
## What is left of a hit that was not a whole number.
var _spare := 0.0


func _init(rules: MineRules) -> void:
	_rules = rules


## If the next side cave you open has the broken Drill.
func is_near() -> bool:
	return _rules.gear != null and _rules.forge.is_found() and not _rules.gear.has(NEEDS) and not _rules.gear.has(GEAR) \
		and not _rules.crew.workers.is_empty() and _rules.ground.top() >= int(_content.from)


func find() -> void:
	_rules.gear.add(NEEDS)


## It is repaired.
func is_yours() -> bool:
	return _rules.gear != null and _rules.gear.has(GEAR)


## Who sits on it, or null.
func rider() -> Worker:
	if not is_yours():
		return null
	var here := _rules.crew.working_in(JOB)
	return null if here.is_empty() else here[0]


func is_here() -> bool:
	return rider() != null


func has_coal() -> bool:
	return coal > Clock.SAME_MOMENT


## It could dig right now.
func works() -> bool:
	return is_on and is_here() and has_coal() and not _rules.helper.rests()


## How much coal fits in the tank.
func tank() -> int:
	return roundi(_rules.gear.most("tank", float(_content.tank)))


func is_low() -> bool:
	return coal <= float(_content.low)


## How much coal you can put in now.
func room() -> int:
	return mini(ceili(tank() - coal - 0.001), _rules.bag.amount(COAL))


## Puts in this much, or what fits. Returns how much.
func fill(count: int) -> int:
	count = mini(count, room())
	if count <= 0 or not _rules.spend({COAL: count}):
		return 0
	coal = minf(coal + count, tank())
	return count


## Coal it burns in one second of digging.
func burns() -> float:
	return _rules.gear.most("burns", 1.0) / float(_content.coal_seconds)


## Seconds it can dig with what is in the tank.
func lasts() -> float:
	return coal / burns()


## Damage in one second, with this one on it.
func power(who: Worker, is_ore := false) -> float:
	return _rules.power() / _rules.hold_seconds() * float(_content.percent) / 100.0 * who.speed() * who.own_damage() \
		* _rules.gear.most("drill_power", 1.0) * _rules.gear.most("drill_speed", 1.0) * (who.strength("ore_damage") if is_ore else 1.0)


## How many times the ore from one block.
func pieces(who: Worker) -> int:
	return 1 + (1 if _luck.randf() < who.strength("extra_ore", 0.0) else 0) + (1 if _luck.randf() < _rules.gear.most("cart", 0.0) else 0)


## Where it stands: always on top of its column.
func cell() -> Vector2i:
	return _rules.top_of(column)


## The column you should leave to it while there is another one, or NONE.
func own_column() -> int:
	return column if works() and _has_dirt(column) else NONE


func seconds_to_next() -> float:
	if not works():
		return INF
	var next := _best_column()
	return INF if next == NONE else maxf(0.0, _next_in) if next == column else 0.0


func run(seconds: float) -> void:
	if not works():
		return
	var next := _best_column()
	if next == NONE:
		return
	if next != column:
		var from := cell()
		column = next
		_next_in = float(_content.moves_seconds)
		moved.emit(from, cell())
		return
	_next_in -= seconds
	if _next_in <= Clock.SAME_MOMENT:
		_next_in = float(_content.bite_seconds)
		_bite()


func _bite() -> void:
	var who := rider()
	var block := cell() + Vector2i.DOWN
	var has_ore := not _rules.ground.ore_at(block).is_empty()
	_spare += power(who, has_ore) * float(_content.bite_seconds)
	var damage := floori(_spare + 0.0001)
	coal = maxf(0.0, coal - burns() * float(_content.bite_seconds))
	if damage > 0:
		_spare = maxf(0.0, _spare - damage)
		var level := who.level()
		var hit := _rules.help(block, damage, pieces(who))
		if hit.broke:
			who.blocks += 1
			who.experience += hit.experience
			who.ores += hit.ore_count if has_ore else 0
			if who.finds_gem("gem_every", who.blocks):
				_rules.earn(MineOres.pick(_luck, MineOres.GEMS, block.y), 1)
		struck.emit(hit)
		if who.level() > level:
			leveled.emit(who)
			_rules.crew.leveled.emit(who)
	if not has_coal():
		stopped.emit()


## Its own column to the end, else the one furthest from you. Your Worker's column only when nothing else is left, and
## of the last one you get the last block.
func _best_column() -> int:
	var yours := _rules.helper.your_column()
	if column != yours and _has_dirt(column):
		return column
	var best := NONE
	var theirs := _rules.helper.own_column()
	for other: int in MineRules.COLUMNS:
		if other != yours and other != theirs and _has_dirt(other) and (best == NONE or _far(other) > _far(best)):
			best = other
	if best == NONE and theirs != NONE and theirs != yours:
		return theirs
	if best == NONE and yours != NONE and _rules.helper.blocks_in(yours) > 1:
		return yours
	return best


func _far(other: int) -> int:
	return absi(other - _rules.digger.x)


func _has_dirt(other: int) -> bool:
	return _rules.ground.is_dirt(_rules.top_of(other) + Vector2i.DOWN)


func to_data() -> Dictionary:
	return {"coal": coal, "column": column}


func from_data(data: Dictionary) -> void:
	coal = float(data.get("coal", 0.0))
	column = int(data.get("column", 0))
