class_name MineGate
extends RefCounted
## The gate of the first boss: when it wakes up, where you go when it is over, and what you get. Losing throws you
## back into the room above it, which fills up again and again until you go down for another fight.

## You are suddenly in another room. is_down: you dropped straight down into it.
signal moved(is_down: bool)
## New dirt fell into the room above the boss.
signal refilled

const TROPHY := "gatekeeper"
const PART := "heavy"
const EXTRA_CRYSTALS := 1
## Each time, there are other ores in the dirt.
const OTHER_SEED := 7919

var _content: Dictionary = AreaList.content("mine").boss
var _rules: MineRules
var _ground: MineGround
## How many times the room above filled up. 0 before you ever lost.
var _refills := 0
## What was dug at the place you came from for another fight: {digger, room, added, rows}, or {}.
var _home: Dictionary = {}
## A chest you didn't open yet, with the seconds your fight took: {seconds}, or {}.
var _chest: Dictionary = {}


func _init(rules: MineRules) -> void:
	_rules = rules
	_ground = rules.ground


func room() -> int:
	return _ground.room_of(int(_content.row))


func is_beaten() -> bool:
	return _rules.book.has_trophy(TROPHY)


## In the room above the boss, after you lost.
func is_waiting_above() -> bool:
	return _ground.is_refilled


## If this room fills up when it is empty. Digging by yourself never goes on to the boss.
func fills_up() -> bool:
	return is_waiting_above() or (_rules.arm.is_on and _ground.room == room() - 1 and not is_beaten())


## If the boss is the floor of the room you just cleared.
func is_boss_next() -> bool:
	return _ground.room == room() and not is_beaten()


## If the button for the fight should be there: you lost, or you got past the boss before it was there.
func offers_fight() -> bool:
	return can_fight() and not is_beaten() and (is_waiting_above() or _ground.room > room())


func can_fight() -> bool:
	return not _rules.boss.is_here() and not _rules.caves.is_inside() and not _rules.door.is_here() and _rules.events.kind == ""


## Straight to the boss. From deeper down, or once it is beaten, you come back to where you were after it.
func fight() -> void:
	if not _rules.boss.is_here():
		if is_beaten() or _ground.room > room():
			_home = _place()
		_leave_waiting_room()
		_ground.go_to_room(room())
		for cell: Vector2i in _ground.dirt_left():
			_ground.take_hits(cell, _ground.hits_left(cell))
		_rules.arrive(Vector2i(MineRules.START.x, _ground.floor_row() - 1))
	_rules.boss.start()
	moved.emit(_home.is_empty())


## The fight is over, and you go on: down through the broken floor, back up, or back to where you came from.
func go_on(is_won: bool) -> void:
	if not _home.is_empty():
		var home := _home
		_home = {}
		_ground.go_to_room(int(home.room))
		_ground.is_by_itself = home.by_itself
		_ground.added_from_data(home.added)
		_ground.from_data(home.rows)
		_rules.arrive(Vector2i(int(home.digger[0]), int(home.digger[1])))
		moved.emit(false)
	elif not is_won:
		_ground.go_to_room(room() - 1)
		refill()
	_rules.check_cleared()


## A whole new room of dirt falls in, and you end up on top of it.
func refill() -> void:
	_refills += 1
	_ground.go_to_room(_ground.room)
	_make_waiting_room()
	var from := _rules.digger
	_rules.arrive(Vector2i(from.x, _ground.top() - 1))
	var rows: Array[int] = []
	for row: int in range(_ground.floor_row() - 1, _ground.top() - 1, -1):
		rows.append(row)
	for column: int in MineRules.COLUMNS:
		_rules.fell.emit({"column": column, "by": int(_content.refill_height), "rows": rows, "carried": column == from.x, "from": from})
	refilled.emit()


## The boss is beaten. Your trophy counts at once, the rest is in the chest.
func win(seconds: float) -> void:
	_chest = {"seconds": seconds, "is_first": not is_beaten(), "is_best": _rules.book.is_best(TROPHY, seconds)}
	_rules.book.add_trophy(TROPHY, seconds)


## {seconds, is_first, is_best, items, part: yours from now on, or ""}. {} when there is no chest.
func open_chest() -> Dictionary:
	if _chest.is_empty():
		return {}
	var result := _chest
	_chest = {}
	var reward: Dictionary = _content.first_chest if result.is_first else _content.chest
	var luck := RandomNumberGenerator.new()
	result.items = {Bag.GOLD: _rules.book.more(Book.GOLD, int(reward.gold))}
	for ore: String in reward.ores:
		result.items[ore] = int(reward.ores[ore])
	if luck.randf() < float(reward.gem_chance):
		result.items[MineOres.pick(luck, MineOres.GEMS)] = 1
	for item: String in result.items:
		_rules.earn(item, result.items[item])
	result.part = "" if _rules.pickaxe.is_made(PART) else PART
	_rules.pickaxe.get_part(PART)
	_give_crystal()
	return result


## Where the game should start again. In another fight, that is where you came from.
func place_to_data() -> Dictionary:
	return _place() if _home.is_empty() else _home


func to_data() -> Dictionary:
	return {"refills": _refills, "waits": is_waiting_above(), "chest": _chest}


## Call this when you are in your room, before its blocks are filled in.
func from_data(data: Dictionary) -> void:
	_refills = int(data.get("refills", 0))
	_home = {}
	if data.get("waits", false):
		_make_waiting_room()
	_chest = data.get("chest", {}).duplicate()
	if is_beaten():
		_give_crystal()
	open_chest()


func _place() -> Dictionary:
	return {"digger": [_rules.digger.x, _rules.digger.y], "room": _ground.room, "by_itself": _ground.is_by_itself, "added": _ground.added_to_data(),
		"rows": _ground.to_data()}


func _give_crystal() -> void:
	_rules.charges.extra = EXTRA_CRYSTALS


func _make_waiting_room() -> void:
	_ground.is_refilled = true
	_ground.ores = _rules.make_ores(_refills * OTHER_SEED)


func _leave_waiting_room() -> void:
	if is_waiting_above():
		_ground.ores = _rules.make_ores(0)
