class_name MineOres
extends RefCounted
## What is hidden in the dirt. Ores lie in veins: a few blocks of the same kind that touch each other.
## The same seed always gives the same mine, so only the seed is saved.

## Kinds to pick from.
const PLAIN := "plain"
const GEMS := "gems"
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]

var _content: Dictionary = AreaList.content("mine")
## 0 is a mine without ores.
var _seed: int
var _room_rows: int
## The rooms that were asked for: {cell: ore}
var _rooms: Dictionary[int, Dictionary] = {}


func _init(seed_number: int, room_rows: int) -> void:
	_seed = seed_number
	_room_rows = room_rows


## The ore in the block that started in this cell, or "" for plain dirt.
func ore_at(cell: Vector2i) -> String:
	if _seed == 0 or cell.y < 0:
		return ""
	var room := cell.y / (_room_rows + 1)
	if not _rooms.has(room):
		_rooms[room] = _fill(room)
	return _rooms[room].get(cell, "")


## Any ore of this kind, the common ones more often.
## row: how deep you are, because some ores only lie deeper.
static func pick(luck: RandomNumberGenerator, which := PLAIN, row := 0) -> String:
	var ores: Dictionary = AreaList.content("mine").ores
	return _pick_from(names_at(row).filter(func(ore: String) -> bool: return (ores[ore].sound == "gem") == (which == GEMS)), luck)


## Every ore that lies this deep.
static func names_at(row: int) -> Array:
	var ores: Dictionary = AreaList.content("mine").ores
	return ores.keys().filter(func(ore: String) -> bool: return row >= int(ores[ore].get("from", 0)))


static func _pick_from(names: Array, luck: RandomNumberGenerator) -> String:
	var ores: Dictionary = AreaList.content("mine").ores
	return names[luck.rand_weighted(PackedFloat32Array(names.map(func(ore: String) -> float: return ores[ore].chance)))]


func _fill(room: int) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector2i(_seed, room))
	var top := room * (_room_rows + 1)
	var free: Array[Vector2i] = []
	for row: int in _room_rows:
		for column: int in MineGround.COLUMNS:
			free.append(Vector2i(column, top + row))
	var found: Dictionary = {}
	if room == 0:
		# Everyone's first find is close to where they start.
		var first: Dictionary = _content.first_vein
		_add_vein(first.ore, Vector2i(int(first.at[0]), int(first.at[1])), free, found, luck)
	for number: int in luck.randi_range(int(_content.veins[0]), int(_content.veins[1])):
		_add_vein(_pick_from(names_at(top), luck), free[luck.randi_range(0, free.size() - 1)], free, found, luck)
	return found


## Grows from the start to blocks beside it. A vein with too little room is left out.
func _add_vein(
		ore: String, start: Vector2i, free: Array[Vector2i], found: Dictionary, luck: RandomNumberGenerator) -> void:
	var sizes: Array = _content.ores[ore].vein
	var size := luck.randi_range(int(sizes[0]), int(sizes[1]))
	var vein: Array[Vector2i] = [start]
	while vein.size() < size:
		var beside: Array[Vector2i] = []
		for cell: Vector2i in vein:
			for side: Vector2i in SIDES:
				if cell + side in free and cell + side not in vein:
					beside.append(cell + side)
		if beside.is_empty():
			break
		vein.append(beside[luck.randi_range(0, beside.size() - 1)])
	if vein.size() < int(sizes[0]):
		return
	for cell: Vector2i in vein:
		found[cell] = ore
		free.erase(cell)


## All blocks of the vein this block belongs to.
func vein_at(cell: Vector2i) -> Array[Vector2i]:
	var ore := ore_at(cell)
	var vein: Array[Vector2i] = []
	if not ore.is_empty():
		vein.append(cell)
	for known: Vector2i in vein:  # it grows while we look
		for side: Vector2i in SIDES:
			if known + side not in vein and ore_at(known + side) == ore:
				vein.append(known + side)
	return vein
