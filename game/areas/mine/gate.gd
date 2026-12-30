class_name MineGate
extends RefCounted
## The gate of the first boss: what it needs before it wakes up, where you go when it is over, and what you get.
## While something is missing, its room fills up again so you can dig on. Losing throws you
## back into the room above it, which fills up again and again until you go down for another fight.

## You are suddenly in another room. is_down: you dropped straight down into it.
signal moved(is_down: bool)
## New dirt fell into the room above the boss, or into the room of the gate.
signal refilled
## You cleared the room of the gate. filled: what goes into its sockets now.
signal knocked(filled: Array)

const HANDLE := "handle"
const LEVEL := "level"
const NEEDS: Array[String] = [HANDLE, LEVEL]
const TROPHY := "gatekeeper"
const PART := "heavy"
const EXTRA_CRYSTALS := 1
## Each time, there are other ores in the dirt.
const OTHER_SEED := 7919

## You found the old gate handle.
var has_handle := false

var _content: Dictionary = AreaList.content("mine").boss
## What is in its sockets.
var _filled: Array[String] = []
var _luck := RandomNumberGenerator.new()
## How many things about the gate you have looked at.
var _seen := 0
var _rules: MineRules
var _ground: MineGround
## How many times the room above filled up. 0 before you ever lost.
var _refills := 0
## What was dug at the place you came from for another fight, or {}. See place_to_data.
var _home: Dictionary = {}
## A chest you didn't open yet, with the seconds your fight took: {seconds}, or {}.
var _chest: Dictionary = {}


func _init(rules: MineRules) -> void:
	_rules = rules
	_ground = rules.ground


## What goes into its sockets, from left to right.
func needs() -> Array[String]:
	return NEEDS


func has(need: String) -> bool:
	return has_handle if need == HANDLE else has_level()


## Nobody digs through it.
func is_closed() -> bool:
	return not is_beaten()


func room() -> int:
	return _ground.room_of(int(_content.row))


## The numbers of the gate.
func content() -> Dictionary:
	return AreaList.content("mine").gate


static func needed_level() -> int:
	return int(AreaList.content("mine").gate.level)


## What the signs say.
func depth() -> int:
	return int(_content.get("depth", _content.row))


## You are in its room.
func is_here() -> bool:
	return _ground.room == room()


func level() -> int:
	return _rules.skills.level(MineRules.SKILL)


func has_level() -> bool:
	return level() >= needed_level()


## You have everything it needs.
func is_ready() -> bool:
	return is_beaten() or (has_handle and has_level())


func is_filled(need: String) -> bool:
	return is_beaten() or need in _filled


func fill_seconds() -> float:
	return float(content().fill_seconds)


## If the next side cave you open has the handle.
func is_near_handle() -> bool:
	return not has_handle and not is_beaten() and _ground.top() >= int(content().handle_from)


## In the first room where that is so.
func is_first_with_handle() -> bool:
	return is_near_handle() and 2 * _ground.top() - _ground.floor_row() - 1 < int(content().handle_from)


## The room of the gate is empty. True when the boss wakes up. False when something is missing, or it is beaten.
func knock() -> bool:
	if not is_here() or is_beaten():
		return false
	var filled := _fill()
	knocked.emit(filled)
	if is_ready():
		_leave_waiting_room()
		_rules.boss.start(filled.size() * fill_seconds())
	return is_ready()


func _fill() -> Array[String]:
	var filled: Array[String] = []
	for need: String in needs():
		if need not in _filled and has(need):
			filled.append(need)
	_filled.append_array(filled)
	return filled


## Seconds before the floor of an empty room breaks. The gate takes its time.
func opens_after() -> float:
	return float(content().opens_seconds if is_here() and is_beaten() else AreaList.content("mine").collapse_seconds)


func is_opening() -> bool:
	return is_here() and is_beaten() and not _rules.boss.is_here() and _rules.floor_cracks() > 0.0


## Through the broken floor. Behind the gate you fall a long way.
func go_down() -> void:
	var rooms := int(content().rooms_down) if is_here() else 1
	_leave_waiting_room()
	_ground.go_to_room(_ground.room + rooms)


## You know about the gate once you cleared your first room.
func is_known() -> bool:
	return _ground.room > 0


func has_news() -> bool:
	return _news() > _seen


func mark_seen() -> void:
	_seen = _news()


func _news() -> int:
	return 4 if is_beaten() else 1 + int(has_handle) + int(has_level())


func is_beaten() -> bool:
	return _rules.book.has_trophy(trophy())


## The trophy of its boss.
func trophy() -> String:
	return TROPHY


## In the room above the boss, after you lost.
func is_waiting_above() -> bool:
	return _ground.is_refilled and _ground.room == room() - 1


## If this room fills up when it is empty: while the gate misses something, or when you wait above the boss.
## Digging by yourself never goes on to the boss.
func fills_up() -> bool:
	if is_beaten():
		return false
	return is_here() or (_ground.room == room() - 1 and (_rules.arm.is_on or (is_waiting_above() and is_ready())))


## If the boss wakes up when this room is empty.
func is_boss_next() -> bool:
	return is_here() and not is_beaten() and is_ready()


## If the button for the fight should be there: you lost, or you got past the boss before it was there.
func offers_fight() -> bool:
	return can_fight() and not is_beaten() and is_ready() and (is_waiting_above() or _ground.room > room())


func can_fight() -> bool:
	return not _rules.is_fighting() and not _rules.caves.is_inside() and not _rules.door.is_here() and _rules.events.kind == ""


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
	var filled := _fill()
	knocked.emit(filled)
	_rules.boss.start(filled.size() * fill_seconds())
	moved.emit(_home.is_empty())


## The fight is over, and you go on: down through the broken floor, back up, or back to where you came from.
func go_on(is_won: bool) -> void:
	if not _home.is_empty():
		var home := _home
		_home = {}
		_ground.go_to_room(int(home.room))
		if home.waits:
			_rules.gate_here().make_waiting_room()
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
	make_waiting_room()
	if is_near_handle() and is_here():
		_rules.caves.ask_here()  # so you never get stuck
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
	_chest = {"seconds": seconds, "is_first": not is_beaten(), "is_best": _rules.book.is_best(trophy(), seconds)}
	_choose_prize()
	_rules.book.add_trophy(trophy(), seconds)


## What the reel in its chest can stop at now.
func prizes() -> Array[Dictionary]:
	return MineChestPrizes.all(_content, _rules.book, _rules.tickets != null and _rules.tickets.is_on())


## What the reel will stop at. It is yours when the chest opens.
func prize() -> Dictionary:
	return _chest.get("prize", {})


func _choose_prize() -> void:
	_chest.prize = MineChestPrizes.pick(prizes(), _luck)


## {seconds, is_first, is_best, items: always in it, prize: what the reel stops at, part: yours from now on, or ""}.
## {} when there is no chest.
func open_chest() -> Dictionary:
	if _chest.is_empty():
		return {}
	if not _chest.has("prize"):  # saved before 0.3.11
		_choose_prize()
	var result := _chest
	_chest = {}
	var reward: Dictionary = _content.first_chest if result.is_first else _content.chest
	result.items = {Bag.GOLD: _rules.book.more(Book.GOLD, int(reward.gold))}
	for ore: String in reward.ores:
		result.items[ore] = int(reward.ores[ore])
	if _luck.randf() < float(reward.gem_chance):
		result.items[reward.get("gem", MineOres.pick(_luck, MineOres.GEMS))] = 1
	for item: String in result.items:
		_rules.earn(item, result.items[item])
	result.part = _give_part()
	if result.prize.item == Tickets.ITEM:
		_rules.tickets.gain()
	else:
		_rules.earn(result.prize.item, int(result.prize.count))
	return result


## The part of your pickaxe that is in the chest, or "".
func _give_part() -> String:
	var part := "" if _rules.pickaxe.is_made(PART) else PART
	_rules.pickaxe.get_part(PART)
	_give_crystal()
	return part


## Where the game should start again: {digger, room, by_itself, waits: it is a room that fills up, added, rows}. In another fight, that is where you came from.
func place_to_data() -> Dictionary:
	return _place() if _home.is_empty() else _home


func to_data() -> Dictionary:
	return {"refills": _refills, "chest": _chest, "handle": has_handle, "filled": _filled.duplicate(), "seen": _seen}


## Call this when you are in your room, before its blocks are filled in.
func from_data(data: Dictionary) -> void:
	_refills = int(data.get("refills", 0))
	# Before 0.1.19 there was no handle. Who fought the boss already, has it.
	has_handle = data.get("handle", _refills > 0)
	_filled.assign(data.get("filled", []))
	_seen = int(data.get("seen", 0))
	_home = {}
	_chest = data.get("chest", {}).duplicate()
	if is_beaten():
		_give_crystal()
	open_chest()


func _place() -> Dictionary:
	return {"digger": [_rules.digger.x, _rules.digger.y], "room": _ground.room, "by_itself": _ground.is_by_itself, "waits": _ground.is_refilled, "added": _ground.added_to_data(),
		"rows": _ground.to_data()}


func _give_crystal() -> void:
	_rules.charges.extra = EXTRA_CRYSTALS


## The dirt that fell in last. Call it before you say what was dug of it.
func make_waiting_room() -> void:
	_ground.is_refilled = true
	_ground.ores = _rules.make_ores(_refills * OTHER_SEED)


func _leave_waiting_room() -> void:
	if _ground.is_refilled:
		_ground.is_refilled = false
		_ground.ores = _rules.make_ores(0)


## For the test menu: in the room of the closed gate, with two blocks left.
func test_again() -> void:
	_rules.book.forget_trophy(TROPHY)
	_filled.clear()
	_home = {}
	_leave_waiting_room()
	_ground.go_to_room(room())
	for cell: Vector2i in _ground.dirt_left().slice(0, -2):
		_ground.take_hits(cell, _ground.hits_left(cell))
	_rules.arrive(Vector2i(MineRules.START.x, _ground.floor_row() - 1))
