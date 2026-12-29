class_name MineEvents
extends RefCounted
## Now and then something changes the next moments in the mine: first a warning, then it goes on for a while.
## An event can cost you time, but never gold or ore.

## The ground rumbles: this event is about to start.
signal warned(kind: String)
## It waits for you to start it, or kind is "" when no more can wait.
signal saved(kind: String)
signal started(kind: String)
signal ended(kind: String)
## You made it in time, just before it ends. gives: {item: count}
signal won(kind: String, gives: Dictionary)
## You blew at the gas. is_gone: all of it.
signal blown(is_gone: bool)

const RUSH := "rush"
const GAS := "gas"
const CAVE_IN := "cave_in"
const DARK := "dark"
## Only in The Caverns.
const BATS := "bats"
const FLOOD := "flood"
const WORMS := "worms"
const NO_ROOM := -1

## The event that goes on, or that you are warned about. "" for none.
var kind := ""
## How much gas there is: 0 to 1.
var gas := 0.0
## How many there have been, and how many of them in The Caverns.
var count := 0
var deep_count := 0
var bats := MineBats.new()
var trail: MineTrail
## The Storehouse makes room for more to wait. Null in some tests.
var base: Base
## The ones that wait for you to start them.
var waiting: Array[String] = []

var _content: Dictionary = AreaList.content("mine").events
var _ground: MineGround
var _caves: MineCaves
var _finds: MineFinds
## 0 is a mine without events.
var _seed := 0
var _luck := RandomNumberGenerator.new()
var _done_room := NO_ROOM
## The room this one started in.
var _room := NO_ROOM
var _warns := 0.0
var _left := 0.0
var _next_rock := 0.0
var _rocks := 0


func _init(ground: MineGround, caves: MineCaves, finds: MineFinds) -> void:
	_ground = ground
	_caves = caves
	_finds = finds
	trail = MineTrail.new(ground)


func set_seed(number: int) -> void:
	_seed = number
	_luck.seed = hash(Vector2i(number, 8))


## If something happens in this room: one in every few rooms, and never together with a side cave.
func is_in_room(room: int) -> bool:
	if _seed == 0 or _ground.is_quiet(room):
		return false
	var every := int(_content.every)
	var part := room / every
	var chosen := part * every
	chosen += int(_content.first_room) if part == 0 else absi(hash(Vector3i(_seed, part, 9))) % (every - 2)
	return room == (chosen + 1 if _caves.is_in_room(chosen) else chosen)


func is_warning() -> bool:
	return kind != "" and _warns > 0.0


func is_on(which: String) -> bool:
	return kind == which and _warns <= 0.0


## How much of its time is left, from 1 to 0.
func share_left() -> float:
	return 0.0 if kind == "" else _left / _seconds_of(kind)


func _seconds_of(which: String) -> float:
	return float(_content.seconds_of.get(which, _content.seconds))


## If the lights are out.
func is_dark() -> bool:
	return is_on(DARK) or is_on(WORMS)


## Takes turns between all kinds of your layer. The Caverns have more of them.
func _next_kind() -> String:
	if _ground.is_behind_gate(_ground.top()):
		return MineTurns.pick(_content.deep_kinds, deep_count, _seed)
	return MineTurns.pick(_content.kinds, count, _seed)


func _count_one() -> void:
	count += 1
	deep_count += 1 if _ground.is_behind_gate(_ground.top()) else 0


## Starts the event of your room, once you have dug a little. waits: it is kept for later.
func check(waits := false) -> void:
	var room := _ground.room
	if kind != "" or room == _done_room or not is_in_room(room):
		return
	var left := _ground.blocks_left()
	var next := _next_kind()
	if left > 0 and left <= int(_content.from_blocks_left[next]):
		if waits:
			_keep(next)
		else:
			warn(next)


## How many can wait for you.
func most_waiting() -> int:
	return base.of(Base.STOREHOUSE, "waiting", int(_content.most_waiting)) if base else int(_content.most_waiting)


func _keep(which: String) -> void:
	_done_room = _ground.room
	if waiting.size() >= most_waiting():
		saved.emit("")
		return
	_count_one()
	waiting.append(which)
	saved.emit(which)


## Starts one that waited, in the room you are in.
func start_waiting(number: int) -> void:
	if kind == "" and number < waiting.size():
		_begin(waiting.pop_at(number))


func warn(which: String) -> void:
	_count_one()
	_done_room = _ground.room
	_begin(which)


func _begin(which: String) -> void:
	kind = which
	_warns = float(_content.warning)
	_left = _seconds_of(which)
	_room = _ground.room
	_next_rock = 0.0
	_rocks = 0
	gas = 0.0
	bats.here.clear()
	trail.clear()
	warned.emit(kind)


func seconds_to_next() -> float:
	if kind == "":
		return INF
	if _warns > 0.0:
		return _warns
	return minf(_left, _next_rock) if kind == CAVE_IN else _left


func run(seconds: float, rules: MineRules) -> void:
	if kind == "":
		return
	if _warns > 0.0:
		_warns -= seconds
		if _warns <= Clock.SAME_MOMENT:
			_warns = 0.0
			if kind == DARK:
				add_dark_ores()
			elif kind == BATS:
				bats.come(_luck, _ground.top())
			started.emit(kind)
		return
	_left -= seconds
	if kind == GAS:
		gas = minf(1.0, gas + seconds / float(_content.gas_seconds))
	if kind == CAVE_IN:
		_next_rock -= seconds
		if _next_rock <= Clock.SAME_MOMENT:
			_next_rock = float(_content.rock_every)
			_rocks += 1 if _drop_rock(rules) else 0
		if _rocks == 0:
			_left += seconds  # its time starts when there is room for the first rock
	if _run_deep(seconds, rules) or _left <= Clock.SAME_MOMENT:
		stop()


## What the events of The Caverns do. True when one is over sooner.
func _run_deep(seconds: float, rules: MineRules) -> bool:
	match kind:
		BATS:
			bats.run(seconds)
			return bats.here.is_empty()
		FLOOD:
			if _ground.room == _room and _ground.blocks_left() > 0:
				return false
			_win(rules, {Bag.GOLD: int(_content.flood.gold) + _ground.top() / int(_content.flood.gold_rows),
				MineOres.pick(_luck, MineOres.PLAIN, _ground.top()): int(_content.flood.ores)})
			return true
		WORMS:
			if trail.prize == "":
				_left += seconds  # its time starts when there is dirt enough for a trail
				if _ground.blocks_left() >= int(_content.worms.length):
					var prizes: Array = _content.worms.prizes.keys()
					trail.lay(rules.digger.x, int(_content.worms.length), prizes[_luck.randi_range(0, prizes.size() - 1)], _luck)
			elif trail.is_done():
				_win(rules, {trail.prize: int(_content.worms.prizes[trail.prize])})
				return true
	return false


## The last block of the room broke. What you won with that is yours at once, also when a door is next.
func room_is_empty(rules: MineRules) -> void:
	if (is_on(FLOOD) or (is_on(WORMS) and trail.prize != "")) and _run_deep(0.0, rules):
		stop()


func _win(rules: MineRules, gives: Dictionary) -> void:
	for item: String in gives:
		rules.earn(item, gives[item])
	won.emit(kind, gives)


func stop() -> void:
	var was := kind
	kind = ""
	gas = 0.0
	bats.here.clear()
	trail.clear()
	ended.emit(was)


## How many times longer a hit takes in the gas.
func slowness() -> float:
	return lerpf(1.0, float(_content.gas_slows), gas)


## The gold in every block while there is a gold rush.
func gold_per_block() -> int:
	return int(_content.rush_gold) + _ground.top() / int(_content.rush_gold_rows) if is_on(RUSH) else 0


## A flick up. With a charge all gas is gone, and you get a bonus: {gold, experience}. Without one it gets less.
func blow(is_strong: bool) -> Dictionary:
	if not is_on(GAS):
		return {}
	gas = maxf(0.0, gas - float(_content.gas_small_blow))
	blown.emit(is_strong)
	if not is_strong:
		return {}
	stop()
	return _content.gas_bonus


## In the dark there is more ore: plain blocks of this room turn into it.
func add_dark_ores() -> void:
	var plain: Array[Vector2i] = _ground.dirt_left().filter(func(cell: Vector2i) -> bool:
		return _ground.ore_at(cell).is_empty() and _ground.origin(cell) != _finds.cell_in(_ground.room))
	for number: int in mini(int(_content.dark_ores), plain.size()):
		var cell: Vector2i = plain.pop_at(_luck.randi_range(0, plain.size() - 1))
		_ground.put_ore(cell, MineOres.pick(_luck, MineOres.PLAIN, _ground.top()))


## A loose rock with ore in it falls on a column that is not full, but never on you. False when there is
## no such column.
func _drop_rock(rules: MineRules) -> bool:
	var free: Array[int] = []
	for column: int in MineGround.COLUMNS:
		if column != rules.digger.x and rules.top_of(column).y >= _ground.top():
			free.append(column)
	if free.is_empty() or _ground.blocks_left() == 0:
		return false
	var cell := rules.top_of(free[_luck.randi_range(0, free.size() - 1)])
	_ground.put_rock(cell, MineOres.pick(_luck, MineOres.PLAIN, _ground.top()))
	var by := cell.y - _ground.top() + int(_content.rock_height)
	rules.fell.emit({"column": cell.x, "by": by, "rows": [cell.y] as Array[int], "carried": false, "from": rules.digger})
	return true


func to_data() -> Dictionary:
	return {"count": count, "deep": deep_count, "room": _done_room, "waiting": waiting.duplicate()}


## An event that was going on is over when you come back.
func from_data(data: Dictionary) -> void:
	count = int(data.get("count", 0))
	deep_count = int(data.get("deep", 0))
	waiting.assign(data.get("waiting", []))
	_done_room = int(data.get("room", NO_ROOM))
	kind = ""
	gas = 0.0
	bats.here.clear()
	trail.clear()
