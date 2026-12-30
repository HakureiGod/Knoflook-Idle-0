class_name MineHelper
extends RefCounted
## The Worker who digs with you: always from the top of a column of their own. They leave your column alone, unless
## it is the last one, and never take the last block of a room where something waits for you.

## They go to another column.
signal moved(from: Vector2i, to: Vector2i)
## They hit a block. The same as what you get from a hit of your own, with stand: where they are, and talent: the one
## that did this, or "".
signal struck(hit: Dictionary)
signal leveled(level: int)
## They found this gem.
signal found_gem(gem: String, at: Vector2i)

const AREA := "mine"
const NONE := -1

## The screen turns this on. For digging while the game is closed, see MineNight.
var is_on := false
var column := MineRules.COLUMNS - 1
var talents: MineTalents

var _content: Dictionary = AreaList.content("mine").helper
var _rules: MineRules
var _luck := RandomNumberGenerator.new()
var _next_in := 0.0
## Half a point of experience that you still get.
var _half := 0
## What is left of a hit that was not a whole number.
var _spare := 0.0


func _init(rules: MineRules) -> void:
	_rules = rules
	talents = MineTalents.new(rules)


## Who digs with you, or null.
func worker() -> Worker:
	if _rules.crew == null:
		return null
	var here := _rules.crew.working_in(AREA)
	return null if here.is_empty() else here[0]


func is_here() -> bool:
	return worker() != null


## Where they stand: always on top of their column.
func cell() -> Vector2i:
	return _rules.top_of(column)


## If the next side cave you open has the trapped Workers. The handle of the gate goes first.
func is_near_trapped() -> bool:
	return _rules.crew != null and _rules.crew.workers.is_empty() and _rules.ground.top() >= int(_content.from_depth) \
		and not _rules.gate.is_near_handle()


## The three you choose from.
func trapped() -> Array[Worker]:
	return Crew.make(int(_content.trapped), _rules.seed_number)


## Seconds between two hits.
func hit_seconds() -> float:
	return hit_seconds_of(worker())


func hit_seconds_of(who: Worker) -> float:
	return _rules.hold_seconds() * 100.0 / float(_content.percent) / who.speed()


## The column you should leave to them while there is another one, or NONE.
func own_column() -> int:
	return column if is_on and is_here() and _has_dirt(column) else NONE


func seconds_to_next() -> float:
	if not is_on or not is_here() or rests():
		return INF
	var next := _best_column()
	return INF if next == NONE else maxf(0.0, _next_in) if next == column else 0.0


func run(seconds: float) -> void:
	if not is_on or not is_here() or rests():
		return
	var next := _best_column()
	talents.run(seconds)
	if next == NONE:
		return
	if next != column:
		var from := cell()
		column = next
		talents.start_column()
		_next_in = float(_content.lands_seconds if talents.lands() else _content.moves_seconds)
		moved.emit(from, cell())
		return
	_next_in -= seconds
	if _next_in <= Clock.SAME_MOMENT:
		_hit()
		_next_in = talents.wait(hit_seconds())


## The last block is for you, because something waits in this room.
func rests() -> bool:
	return _rules.ground.blocks_left() <= 1 and _rules.arm.kept_for() != ""


## Half of the experience, without losing the odd points.
func half(experience: int) -> int:
	_half += experience
	var yours := _half / 2
	_half %= 2
	return yours


func _hit() -> void:
	var block := cell() + Vector2i.DOWN
	var had := _rules.ground.hits_left(block)
	var hit := _strike(block, maxf(1.0, talents.whole(block)), "quick_feet") if talents.lands() else _strike(block, 1.0, "")
	for more: Dictionary in talents.after(hit, had, own_dirt()):
		if rests():
			return
		if _rules.ground.is_dirt(more.cell):
			_strike(more.cell, more.times, more.talent)


## The tops of all columns that they may dig in, and not the one you work on.
func own_dirt() -> Array[Vector2i]:
	var tops: Array[Vector2i] = []
	for other: int in MineRules.COLUMNS:
		if other != your_column() and _has_dirt(other):
			tops.append(_rules.top_of(other) + Vector2i.DOWN)
	return tops


## One hit on this block, this many times as hard as normal.
func _strike(block: Vector2i, times: float, talent: String) -> Dictionary:
	var who := worker()
	var stand := cell()
	var has_ore := not _rules.ground.ore_at(block).is_empty()
	_spare += _rules.power_on(block) * who.damage() * times * (who.strength("ore_damage") if has_ore else 1.0)
	var damage := maxi(1, floori(_spare + 0.0001))
	_spare = maxf(0.0, _spare - damage)
	var pieces := 2 if _luck.randf() < who.strength("extra_ore", 0.0) else 1
	var hit := _rules.help(block, damage, pieces)
	hit.stand = stand
	hit.talent = talent
	var level := who.level()
	if hit.broke:
		who.blocks += 1
		who.experience += hit.experience
		who.ores += hit.ore_count if has_ore else 0
		hit.gold += talents.gold_for(hit)
	struck.emit(hit)
	for finds: bool in [hit.broke and talents.finds_gem(), hit.broke and who.finds_gem("gem_every", who.blocks)]:
		if not finds:
			continue
		var gem := MineOres.pick(_luck, MineOres.GEMS)
		_rules.earn(gem, 1)
		found_gem.emit(gem, block)
	if who.level() > level:
		leveled.emit(who.level())
		_rules.crew.leveled.emit(who)
	return hit


## Their own column while there is something left in it, else the one furthest away from you.
func _best_column() -> int:
	var yours := your_column()
	if column != yours and _has_dirt(column):
		return column
	# The column of the Drill only when there is no other one.
	for leaves: int in [_rules.drill.own_column(), NONE]:
		var best := NONE
		for other: int in MineRules.COLUMNS:
			if other == yours or other == leaves or not _has_dirt(other):
				continue
			if best == NONE or talents.prefers(other, best) or (not talents.prefers(best, other) and _far(other) > _far(best)):
				best = other
		if best != NONE:
			return best
	# The last column you share, but its last block is yours.
	return yours if yours != NONE and blocks_in(yours) > 1 else NONE


func _far(other: int) -> int:
	return absi(other - _rules.digger.x)


## The column you are working on, or NONE while you do nothing.
func your_column() -> int:
	return NONE if _rules.arm.is_on and not _rules.arm.digs() else _rules.last_column


func _has_dirt(other: int) -> bool:
	return _rules.ground.is_dirt(_rules.top_of(other) + Vector2i.DOWN)


func blocks_in(other: int) -> int:
	return _rules.ground.dirt_left().filter(func(block: Vector2i) -> bool: return block.x == other).size()
