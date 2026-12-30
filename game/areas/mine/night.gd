class_name MineNight
extends RefCounted
## Digging while the game is closed: your Workers, your Drill until its coal is gone, and your own Steady arm a little. First they go some rooms
## deeper, and then they dig ore from the walls. Caves, doors and events are only there when you play.

const LIMIT_IN := 3600.0  # seconds in an hour
const NUGGET := "nugget"
const LUMP := "lump"
const GEM := "gem"

var is_on := false

var _content: Dictionary = AreaList.content("mine").night
var _rules: MineRules
var _luck := RandomNumberGenerator.new()
## Everyone who digs: {who: a Worker, or null for your arm, cell: their block, or NOWHERE in the walls, ore, left:
## seconds until it breaks, drill: if they ride it, burned: the coal this block takes}.
var _diggers: Array[Dictionary] = []
## The blocks of this room nobody works on yet.
var _blocks: Array[Vector2i] = []
var _last_room := 0
var _goes_down := false
var _is_moved := false
## What to tell when you come back. See stop().
var _story: Dictionary = {}
## Seconds since you left.
var _for := 0.0


func _init(rules: MineRules) -> void:
	_rules = rules


## How much of a whole night this is: 1 is the longest time away without a Storehouse.
static func share_of(seconds: float) -> float:
	return clampf(seconds / (float(Content.file("time").away_hours) * LIMIT_IN), 0.0, 2.0)


## How many rooms deeper they go in this time.
func rooms_in(seconds: float) -> int:
	var content := AreaList.content("mine")
	var layer := float(content.boss.row)
	if _rules.ground.room > _rules.gate.room():
		layer = float(content.deep_gate.row) - layer
	return floori(ceilf(float(_content.layer_share) * layer / (int(content.room_rows) + 1)) * share_of(seconds) + 0.001)


func start(seconds: float) -> void:
	_diggers.clear()
	_blocks.clear()
	_is_moved = false
	_for = 0.0
	_story = {"from": _rules.depth(), "gate": false, "workers": [], "find": {}}
	if _rules.crew:
		for number: int in _rules.crew.workers.size():
			var who := _rules.crew.workers[number]
			var rides := who == _rules.drill.rider()
			if who.job == MineHelper.AREA or (rides and _rules.drill.has_coal()):
				_diggers.append({"who": who, "drill": rides})
				_story.workers.append({"number": number, "was": who.level()})
	if _rules.arm.level > 0:
		_diggers.append({"who": null})
	is_on = not _diggers.is_empty()
	if not is_on:
		return
	_choose_last_room(seconds)
	if _goes_down:
		_rules.arm.owe_here()
		_blocks = _rules.ground.dirt_left()
	for digger: Dictionary in _diggers:
		_take_block(digger)
	if not _story.workers.is_empty() and _luck.randf() < float(_content.find_chance) * share_of(seconds):
		_find()


## Never into the room of a gate that is still closed. Where something waits for you, they leave the room alone.
func _choose_last_room(seconds: float) -> void:
	var room := _rules.ground.room
	var gate := _rules.gate_here()
	_last_room = room + rooms_in(seconds)
	if gate.is_closed() and room <= gate.room() and _last_room >= gate.room():
		_story.gate = true
		_last_room = gate.room() - 1
	_goes_down = _last_room > room and not _rules.is_waiting()


func seconds_to_next() -> float:
	var soonest := INF
	for digger: Dictionary in _diggers:
		soonest = minf(soonest, maxf(0.0, digger.left))
	return soonest


func run(seconds: float) -> void:
	_for += seconds
	for digger: Dictionary in _diggers:
		digger.left -= seconds
		if digger.left <= Clock.SAME_MOMENT:
			if digger.get("is_out", false):
				digger.left = INF
				_story.drill = {"stopped": _for}
				continue
			_break(digger)
			_take_block(digger)


## You are back. Returns {from, to: metres, gate: if it stopped them, workers: [{number: in the crew, was: their
## level before}], find: {item, count} or {}}, or {} when nobody dug.
func stop() -> Dictionary:
	if not is_on:
		return {}
	is_on = false
	if _is_moved:
		_rules.arrive(Vector2i(MineRules.START.x, _rules.ground.top() - 1))
	elif _goes_down:
		_rules.arrive(_rules.digger)
	_story.to = _rules.depth()
	return _story


func _take_block(digger: Dictionary) -> void:
	if _goes_down and _blocks.is_empty() and _diggers.all(func(other: Dictionary) -> bool:
			return other == digger or other.get("cell", MineRules.NOWHERE) == MineRules.NOWHERE):
		_go_deeper()
	var ground := _rules.ground
	var hits := 0
	if _goes_down and not _blocks.is_empty():
		digger.cell = _blocks.pop_front()
		digger.ore = ground.ore_at(digger.cell)
		hits = ground.hits_left(digger.cell)
	else:
		digger.cell = MineRules.NOWHERE
		digger.ore = MineOres.pick(_luck, MineOres.PLAIN, _rules.ground.top()) if _luck.randf() < float(_content.wall_ore) else ""
		hits = _wall_hits(digger.ore)
	digger.left = _seconds_for(digger, hits)
	if digger.cell == MineRules.NOWHERE:
		digger.left *= float(_content.wall_tougher)
	if digger.get("drill", false):
		_burn(digger)


## The coal for this block. Without enough of it the Drill stops halfway, and leaves the block to the others.
func _burn(digger: Dictionary) -> void:
	var drill := _rules.drill
	var most := drill.lasts() / float(_content.pace)
	if digger.left <= most:
		drill.coal = maxf(0.0, drill.coal - digger.left * float(_content.pace) * drill.burns())
		return
	drill.coal = 0.0
	digger.left = most
	digger.is_out = true
	if digger.cell != MineRules.NOWHERE:
		_blocks.push_front(digger.cell)
		digger.cell = MineRules.NOWHERE


func _go_deeper() -> void:
	_rules.gate_here().go_down()
	_is_moved = true
	_goes_down = _rules.ground.room < _last_room
	if _goes_down:
		_blocks = _rules.ground.dirt_left()


func _seconds_for(digger: Dictionary, hits: int) -> float:
	var who: Worker = digger.who
	var damage := _rules.power() / _rules.pickaxe.hardness(digger.ore)
	var each := _rules.arm.hit_seconds()
	if digger.get("drill", false):
		return hits / _rules.drill.power(who, digger.ore != "") / who.gear_times("night") / _rules.events.slowness() / float(_content.pace)
	if who:
		damage *= who.damage() * (who.strength("ore_damage") if digger.ore != "" else 1.0)
		var chosen := who.talents.filter(func(talent: String) -> bool: return talent != "").size()
		each = _rules.helper.hit_seconds_of(who) / (1.0 + chosen * float(_content.talent)) / who.gear_times("night")
	return ceilf(hits / damage) * each / _rules.events.slowness() / float(_content.pace)


func _break(digger: Dictionary) -> void:
	var ground := _rules.ground
	var who: Worker = digger.who
	var tough := _wall_hits(digger.ore)
	var count := ground.ore_times(ground.top())
	if digger.cell != MineRules.NOWHERE:
		tough = ground.whole_hits(ground.origin(digger.cell))
		ground.take_hits(digger.cell, ground.hits_left(digger.cell))
	if who:
		count *= _rules.drill.pieces(who) if digger.get("drill", false) else 2 if _luck.randf() < who.strength("extra_ore", 0.0) else 1
		who.blocks += 1
		who.experience += _rules.experience_for(tough)
		who.ores += count if digger.ore != "" else 0
		if who.finds_gem("gem_every", who.blocks):
			_rules.earn(MineOres.pick(_luck, MineOres.GEMS, ground.top()), 1)
	_rules.break_open(tough, digger.ore, count, who == null)


func _wall_hits(ore: String) -> int:
	return _rules.ground.toughness(_rules.ground.top()) + (0 if ore == "" else int(AreaList.content("mine").ores[ore].extra_hits))


## Something special for when you come back.
func _find() -> void:
	var item := Bag.GOLD
	var count := 1
	match [GEM, NUGGET, LUMP][_luck.randi_range(0, 2)]:
		GEM:
			item = MineOres.pick(_luck, MineOres.GEMS, _rules.ground.top())
		NUGGET:
			count = _luck.randi_range(int(_content.nugget[0]), int(_content.nugget[1]))
		LUMP:
			item = MineOres.pick(_luck, MineOres.PLAIN, _rules.ground.top())
			count = _luck.randi_range(int(_content.lump[0]), int(_content.lump[1]))
	_rules.earn(item, count)
	_story.find = {"item": item, "count": count}
