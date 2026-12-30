class_name MineCaves
extends RefCounted
## The side caves: in some rooms there is a crack in the wall beside the shaft. A dash along that row opens
## it, and you walk into a small cave. While you are inside, the shaft waits.
## Cells go on from the shaft: column 6 and up on the right, -1 and down on the left.

## The room is empty, but its floor waits for this cave. gave: you got a crystal to open it with.
signal held(gave: bool)

const VEIN := "vein"
const CHEST := "chest"
const FIND := "find"
const CAMP := "camp"
const HANDLE := "handle"
const FORGE := "forge"
const DRILL := "drill"
const ROCK := "rock"
const TRAPPED := "trapped"
## Only in The Caverns. See MineCaveGames.
const IRON_VEIN := "iron_vein"
const POOL := "pool"
const NEST := "nest"
## The shape of a cave from its entrance: the steps away from the shaft, and the rows up.
const SHAPE: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0),
	Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1),
	Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2),
]
## The middle of a cave, in steps from the wall.
const MIDDLE := 4
## A vein fills the back. You dig it from the top down, so nothing hangs in the air.
const VEIN_STEPS: Array[Vector2i] = [
	Vector2i(4, 1), Vector2i(4, 0), Vector2i(5, 1), Vector2i(5, 0), Vector2i(6, 1), Vector2i(6, 0)]
## A pile of rocks, with the trapped Workers behind it.
const ROCK_STEPS: Array[Vector2i] = [Vector2i(3, 1), Vector2i(4, 1), Vector2i(3, 0), Vector2i(4, 0)]
const NO_ROOM := -1

## How many you have opened, and how many of them in The Caverns.
var opened := 0
var opened_deep := 0

var _content: Dictionary = AreaList.content("mine").caves
var _ground: MineGround
## 0 is a mine without caves.
var _seed := 0
## The room whose crack is gone, because you opened or skipped it.
var _opened_room := NO_ROOM
var _is_skipped := false
## You can ask for a cave in this room.
var _asked_room := NO_ROOM
## The cave you are in: {side, row, spots}, or {}. Each spot is one thing to do: {kind, at, ...}.
var _inside: Dictionary = {}


func _init(ground: MineGround) -> void:
	_ground = ground


func set_seed(number: int) -> void:
	_seed = number


## If this room has a cave: one in every few rooms.
func is_in_room(room: int) -> bool:
	if room == _asked_room:
		return true
	if _seed == 0 or _ground.is_quiet(room):
		return false
	var every := int(_content.every)
	var part := room / every
	return room == part * every + (int(_content.first_room) if part == 0 else _number(part, 1) % (every - 1))


## The crack in the wall of your room: {side: -1 or 1, row}. {} when there is none.
func crack() -> Dictionary:
	var room := _ground.room
	if room == _opened_room or _ground.is_by_itself or not is_in_room(room):
		return {}
	return _place_in(room)


func _place_in(room: int) -> Dictionary:
	var rows := _ground.floor_row() - _ground.top()
	# Not in the highest row: a cave needs rock over it.
	return {"side": 1 if _number(room, 2) % 2 == 0 else -1, "row": _ground.top() + 1 + _number(room, 3) % (rows - 1)}


## If a flick goes for the crack: every one to its side does, wherever your finger starts.
func is_aimed(way: Vector2i) -> bool:
	var there := crack()
	return not there.is_empty() and way == Vector2i(there.side, 0)


## The room is empty, and its floor waits until you opened the cave or skipped it.
func holds_floor() -> bool:
	return _ground.blocks_left() == 0 and not crack().is_empty()


## The room just got empty. Without a crystal you get one, because there is nothing left to earn it with.
func hold(charges: MineCharges) -> void:
	var gives := charges.count() == 0
	if gives:
		charges.fill_one()
	held.emit(gives)


## Leaves the cave closed, and goes on down.
func skip(rules: MineRules) -> void:
	_opened_room = _ground.room
	_is_skipped = true
	rules.check_cleared()


## A cave in this room, for the test menu and MineArm.
func ask_here() -> void:
	_ground.is_by_itself = false
	_asked_room = _ground.room
	_opened_room = NO_ROOM
	_is_skipped = false


func is_inside() -> bool:
	return not _inside.is_empty()


func side() -> int:
	return _inside.get("side", 0)


func row() -> int:
	return _inside.get("row", 0)


## All cells of the cave you are in, with what is still in the way. The first is its entrance, which stays
## open when you are back in the shaft.
func cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if not is_inside() and _ground.room == _opened_room and not _is_skipped:
		var there := _place_in(_opened_room)
		found.append(Vector2i(MineGround.COLUMNS if there.side > 0 else -1, there.row))
	if is_inside():
		for step: Vector2i in SHAPE:
			found.append(_cell(step))
	return found


func spots() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	found.assign(_inside.get("spots", []))
	return found


## The block of ore or rock in this cell of the cave, or {}.
func ore_at(cell: Vector2i) -> Dictionary:
	for spot: Dictionary in spots():
		if spot.kind in [VEIN, ROCK] and spot.at == cell:
			return spot
	return {}


func is_open(cell: Vector2i) -> bool:
	return cell in cells() and ore_at(cell).is_empty()


## Opens the cave behind the crack. find: something for your book that you don't have, or "".
## has_handle: the handle of the gate lies in front. trapped: who waits in here to be freed.
## special: FORGE or DRILL when that stands in the back, or "".
func open(tough: int, find: String, has_handle := false, trapped: Array[Worker] = [], special := "") -> void:
	var there := crack()
	if not trapped.is_empty():
		_inside = {"side": there.side, "row": there.row, "spots": []}
		_trap(tough, trapped)
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector3i(_seed, _ground.room, 4))
	var is_deep := _ground.is_behind_gate(_ground.top())
	var kind := MineTurns.pick(_content.deep_kinds, opened_deep, _seed) if is_deep else MineTurns.pick(_content.kinds, opened, _seed)
	if has_handle:
		find = ""
	if special != "":
		kind = special
	elif kind == FIND and find.is_empty():
		kind = CHEST
	_inside = {"side": there.side, "row": there.row, "spots": []}
	if has_handle:
		_inside.spots.append({"kind": HANDLE, "at": _cell(Vector2i(3, 0))})
	if kind == POOL:
		_inside.spots.append(MineCaveGames.make_pool(_cell(Vector2i(4, 0)), luck, _ground.top(), find))
	elif kind == NEST:
		_inside.spots.append(MineCaveGames.make_nest(_cell(Vector2i(4, 0))))
	elif not find.is_empty() and (kind == FIND or luck.randf() < float(_content.extra_find)):
		_inside.spots.append({"kind": FIND, "at": _cell(Vector2i(4 if kind == FIND else 3, 0)), "find": find})
	if kind in [CHEST, NEST]:
		var more := int(_content.nest.more_ores) if kind == NEST else 0
		_inside.spots.append({"kind": CHEST, "at": _cell(Vector2i(5, 0)), "gives": _chest(luck, more)})
	elif kind in [CAMP, FORGE, DRILL]:
		_inside.spots.append({"kind": kind, "at": _cell(Vector2i(5, 0))})
	elif kind == IRON_VEIN:
		_fill_iron_vein(tough)
	elif kind == VEIN:
		var ore := MineOres.pick(luck, MineOres.PLAIN, _ground.top())
		var has_gem := luck.randf() < float(_content.vein_gem)
		for number: int in VEIN_STEPS.size():
			var is_gem := has_gem and number == VEIN_STEPS.size() - 1
			var inside := MineOres.pick(luck, MineOres.GEMS, _ground.top()) if is_gem else ore
			var hits := tough + int(AreaList.content("mine").ores[inside].extra_hits)
			_inside.spots.append({"kind": VEIN, "at": _cell(VEIN_STEPS[number]), "ore": inside,
				"count": 1 if is_gem else int(_content.vein_ore), "whole": hits, "left": hits})
	opened += 1
	opened_deep += 1 if is_deep else 0
	_opened_room = _ground.room
	_is_skipped = false


## All iron, with amber at the bottom of the back.
func _fill_iron_vein(tough: int) -> void:
	for number: int in VEIN_STEPS.size():
		var ore := "amber" if number >= VEIN_STEPS.size() - int(_content.iron_vein.ambers) else "iron_ore"
		var hits := tough + int(AreaList.content("mine").ores[ore].extra_hits)
		_inside.spots.append({"kind": VEIN, "at": _cell(VEIN_STEPS[number]), "ore": ore,
			"count": int(_content.iron_vein[ore]), "whole": hits, "left": hits})


func _trap(tough: int, trapped: Array[Worker]) -> void:
	var hits := tough * int(AreaList.content("mine").helper.rocks_tougher)
	for step: Vector2i in ROCK_STEPS:
		_inside.spots.append({"kind": ROCK, "at": _cell(step), "ore": "", "count": 0, "whole": hits, "left": hits})
	_inside.spots.append({"kind": TRAPPED, "at": _cell(Vector2i(4, 0)),
		"who": trapped.map(func(worker: Worker) -> Dictionary: return worker.to_data())})
	opened += 1
	_opened_room = _ground.room
	_is_skipped = false


## The next thing to do in here, or {}.
func next() -> Dictionary:
	return spots()[0] if not spots().is_empty() else {}


## Does the next thing: hits the ore, or takes what is there. Returns its spot with done, and full: the set of
## your book it finished, or "". choice: which of the trapped Workers joins you, or which slime you tap.
func do_next(rules: MineRules, choice := 0) -> Dictionary:
	var spot := next()
	var is_done := true
	if spot.kind in [VEIN, ROCK]:
		rules.charges.fill(rules.book.more(Book.POWER, 1))
		spot.left = maxi(0, spot.left - maxi(1, roundi(rules.power() / rules.pickaxe.hardness(spot.ore))))
		is_done = spot.left == 0
	elif spot.kind in [POOL, NEST]:
		return MineCaveGames.play(rules, spot, choice, _inside.spots)
	var result := spot.duplicate()
	result.done = is_done
	result.full = ""
	if not is_done:
		return result
	_inside.spots.pop_front()
	match spot.kind:
		VEIN, ROCK:
			rules.break_open(rules.ground.toughness(rules.ground.top()), spot.ore, spot.count)
		CHEST:
			for item: String in spot.gives:
				result.gives[item] = rules.book.more(Book.GOLD if item == Bag.GOLD else Book.ORE, spot.gives[item])
				rules.earn(item, result.gives[item])
		CAMP:
			rules.charges.fill_all()
		TRAPPED:
			for number: int in spot.who.size():
				var worker := Worker.from_data(spot.who[number])
				if number == choice:
					worker.job = MineHelper.AREA
					rules.crew.add(worker)
				else:
					rules.crew.at_home.append(worker)
		HANDLE:
			rules.gate.has_handle = true
		FORGE:
			rules.forge.find()
		DRILL:
			rules.drill.find()
		FIND:
			result.full = rules.book.add(spot.find)
	if rules.tickets and (spot.kind == CHEST or _inside.spots.is_empty()):
		rules.tickets.try("chest" if spot.kind == CHEST else "cave")
	return result


## The next thing is over, without anything for you.
func drop_next() -> void:
	_inside.spots.pop_front()


## You are somewhere else in the mine now, so this cave is far away.
func forget() -> void:
	_inside = {}


## Back to the shaft, where the floor of an empty room can break now.
func leave(rules: MineRules) -> void:
	_inside = {}
	rules.check_cleared()


func to_data() -> Dictionary:
	var saved := _inside.duplicate(true)
	for spot: Dictionary in saved.get("spots", []):
		spot.at = [spot.at.x, spot.at.y]
	return {"opened": opened, "deep": opened_deep, "room": _opened_room, "skipped": _is_skipped, "asked": _asked_room, "inside": saved}


func from_data(data: Dictionary) -> void:
	opened = int(data.get("opened", 0))
	opened_deep = int(data.get("deep", 0))
	_opened_room = int(data.get("room", NO_ROOM))
	_is_skipped = data.get("skipped", false)
	_asked_room = int(data.get("asked", NO_ROOM))
	_inside = data.get("inside", {}).duplicate(true)
	if not is_inside():
		return
	_inside.side = int(_inside.side)
	_inside.row = int(_inside.row)
	for spot: Dictionary in _inside.spots:
		spot.at = Vector2i(int(spot.at[0]), int(spot.at[1]))
		for key: String in ["left", "whole", "count"]:
			if spot.has(key):
				spot[key] = int(spot[key])
		MineCaveGames.repair(spot)
		for item: String in spot.get("gives", {}):
			spot.gives[item] = int(spot.gives[item])


func _cell(step: Vector2i) -> Vector2i:
	var first := MineGround.COLUMNS - 1 if _inside.side > 0 else 0
	return Vector2i(first + step.x * _inside.side, _inside.row - step.y)


func _chest(luck: RandomNumberGenerator, more_ores := 0) -> Dictionary:
	var gives := {Bag.GOLD: int(_content.chest_gold) + _ground.top() / int(_content.chest_gold_rows)}
	for number: int in int(_content.chest_ores) + more_ores:
		var ore := MineOres.pick(luck, MineOres.PLAIN, _ground.top())
		gives[ore] = gives.get(ore, 0) + 1
	if luck.randf() < float(_content.chest_gem):
		gives[MineOres.pick(luck, MineOres.GEMS, _ground.top())] = 1
	return gives


## A number that is always the same for this seed.
func _number(about: int, use_for: int) -> int:
	return absi(hash(Vector3i(_seed, about, use_for)))
