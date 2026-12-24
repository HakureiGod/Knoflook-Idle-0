class_name MineCaves
extends RefCounted
## The side caves: in some rooms there is a crack in the wall beside the shaft. A dash along that row opens
## it, and you walk into a small cave. While you are inside, the shaft waits.
## Cells go on from the shaft: column 6 and up on the right, -1 and down on the left.

const VEIN := "vein"
const CHEST := "chest"
const FIND := "find"
const CAMP := "camp"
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
const NO_ROOM := -1

## How many you have opened.
var opened := 0

var _content: Dictionary = AreaList.content("mine").caves
var _ground: MineGround
## 0 is a mine without caves.
var _seed := 0
var _opened_room := NO_ROOM
## The test menu can ask for a cave in this room.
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
	if _seed == 0:
		return false
	var every := int(_content.every)
	var part := room / every
	return room == part * every + (int(_content.first_room) if part == 0 else _number(part, 1) % (every - 1))


## The crack in the wall of your room: {side: -1 or 1, row}. {} when there is none.
func crack() -> Dictionary:
	var room := _ground.room
	if room == _opened_room or not is_in_room(room):
		return {}
	return _place_in(room)


func _place_in(room: int) -> Dictionary:
	var rows := _ground.floor_row() - _ground.top()
	# Not in the highest row: a cave needs rock over it.
	return {"side": 1 if _number(room, 2) % 2 == 0 else -1, "row": _ground.top() + 1 + _number(room, 3) % (rows - 1)}


## If a dash from this cell goes for the crack. A row too high or too low is close enough.
func is_aimed(way: Vector2i, cell: Vector2i) -> bool:
	var there := crack()
	return not there.is_empty() and way == Vector2i(there.side, 0) and absi(cell.y - there.row) <= 1


## For the test menu.
func ask_here() -> void:
	_asked_room = _ground.room
	_opened_room = NO_ROOM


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
	if not is_inside() and _ground.room == _opened_room:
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


## The block of ore in this cell of the cave, or {}.
func ore_at(cell: Vector2i) -> Dictionary:
	for spot: Dictionary in spots():
		if spot.kind == VEIN and spot.at == cell:
			return spot
	return {}


func is_open(cell: Vector2i) -> bool:
	return cell in cells() and ore_at(cell).is_empty()


## Opens the cave behind the crack. find: something for your book that you don't have, or "".
func open(tough: int, find: String) -> void:
	var there := crack()
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector3i(_seed, _ground.room, 4))
	var kind := _next_kind(luck)
	if kind == FIND and find.is_empty():
		kind = CHEST
	_inside = {"side": there.side, "row": there.row, "spots": []}
	if not find.is_empty() and (kind == FIND or luck.randf() < float(_content.extra_find)):
		_inside.spots.append({"kind": FIND, "at": _cell(Vector2i(4 if kind == FIND else 3, 0)), "find": find})
	if kind == CHEST:
		_inside.spots.append({"kind": CHEST, "at": _cell(Vector2i(5, 0)), "gives": _chest(luck)})
	elif kind == CAMP:
		_inside.spots.append({"kind": CAMP, "at": _cell(Vector2i(5, 0))})
	elif kind == VEIN:
		var ore := _pick_ore(luck, false)
		var has_gem := luck.randf() < float(_content.vein_gem)
		for number: int in VEIN_STEPS.size():
			var is_gem := has_gem and number == VEIN_STEPS.size() - 1
			var inside := _pick_ore(luck, true) if is_gem else ore
			var hits := tough + int(AreaList.content("mine").ores[inside].extra_hits)
			_inside.spots.append({"kind": VEIN, "at": _cell(VEIN_STEPS[number]), "ore": inside,
				"count": 1 if is_gem else int(_content.vein_ore), "whole": hits, "left": hits})
	opened += 1
	_opened_room = _ground.room


## The next thing to do in here, or {}.
func next() -> Dictionary:
	return spots()[0] if not spots().is_empty() else {}


## Does the next thing: hits the ore, or takes what is there. Returns its spot with done, and full: the set of
## your book it finished, or "".
func do_next(rules: MineRules) -> Dictionary:
	var spot := next()
	var is_done := true
	if spot.kind == VEIN:
		rules.charges.fill(rules.book.more(Book.POWER, 1))
		spot.left = maxi(0, spot.left - rules.power())
		is_done = spot.left == 0
	var result := spot.duplicate()
	result.done = is_done
	result.full = ""
	if not is_done:
		return result
	_inside.spots.pop_front()
	match spot.kind:
		VEIN:
			rules.break_open(rules.ground.toughness(rules.ground.top()), spot.ore, spot.count)
		CHEST:
			for item: String in spot.gives:
				result.gives[item] = rules.book.more(Book.GOLD if item == Bag.GOLD else Book.ORE, spot.gives[item])
				rules.earn(item, result.gives[item])
		CAMP:
			rules.charges.fill_all()
		FIND:
			result.full = rules.book.add(spot.find)
	return result


func leave() -> void:
	_inside = {}


func to_data() -> Dictionary:
	var saved := _inside.duplicate(true)
	for spot: Dictionary in saved.get("spots", []):
		spot.at = [spot.at.x, spot.at.y]
	return {"opened": opened, "room": _opened_room, "inside": saved}


func from_data(data: Dictionary) -> void:
	opened = int(data.get("opened", 0))
	_opened_room = int(data.get("room", NO_ROOM))
	_asked_room = NO_ROOM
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
		for item: String in spot.get("gives", {}):
			spot.gives[item] = int(spot.gives[item])


func _cell(step: Vector2i) -> Vector2i:
	var first := MineGround.COLUMNS - 1 if _inside.side > 0 else 0
	return Vector2i(first + step.x * _inside.side, _inside.row - step.y)


## Every four caves you see each kind once. The first four always come in the order of the content.
func _next_kind(luck: RandomNumberGenerator) -> String:
	var kinds: Array = _content.kinds.duplicate()
	var part := opened / kinds.size()
	if part > 0:
		var order := RandomNumberGenerator.new()
		order.seed = hash(Vector3i(_seed, part, 5))
		for last: int in range(kinds.size() - 1, 0, -1):
			var other := order.randi_range(0, last)
			var kept: String = kinds[last]
			kinds[last] = kinds[other]
			kinds[other] = kept
	return kinds[opened % kinds.size()]


func _chest(luck: RandomNumberGenerator) -> Dictionary:
	var gives := {Bag.GOLD: int(_content.chest_gold) + _ground.top() / int(_content.chest_gold_rows)}
	for number: int in int(_content.chest_ores):
		var ore := _pick_ore(luck, false)
		gives[ore] = gives.get(ore, 0) + 1
	if luck.randf() < float(_content.chest_gem):
		gives[_pick_ore(luck, true)] = 1
	return gives


func _pick_ore(luck: RandomNumberGenerator, is_gem: bool) -> String:
	var ores: Dictionary = AreaList.content("mine").ores
	var names := ores.keys().filter(func(ore: String) -> bool: return (ores[ore].sound == "gem") == is_gem)
	var chances := PackedFloat32Array(names.map(func(ore: String) -> float: return ores[ore].chance))
	return names[luck.rand_weighted(chances)]


## A number that is always the same for this seed.
func _number(about: int, use_for: int) -> int:
	return absi(hash(Vector3i(_seed, about, use_for)))
