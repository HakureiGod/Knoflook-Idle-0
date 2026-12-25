class_name MineFinds
extends RefCounted
## Things for your collection book that lie hidden in the dirt. Never in a room that has a side cave.

const NO_CELL := Vector2i(-1, -100)

var _content: Dictionary = AreaList.content("mine").finds
var _ground: MineGround
var _caves: MineCaves
var _seed := 0
## The rooms that were asked for.
var _cells: Dictionary[int, Vector2i] = {}


func _init(ground: MineGround, caves: MineCaves) -> void:
	_ground = ground
	_caves = caves


func set_seed(number: int) -> void:
	_seed = number
	_cells.clear()


## Where in this room something lies, counted before anything fell, or NO_CELL.
func cell_in(room: int) -> Vector2i:
	if _seed == 0 or _ground.is_refilled or _ground.is_by_itself or _caves.is_in_room(room):
		return NO_CELL
	if not _cells.has(room):
		_cells[room] = _choose_cell(room)
	return _cells[room]


func _choose_cell(room: int) -> Vector2i:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector3i(_seed, room, 6))
	if room != int(_content.first_room) and luck.randf() >= float(_content.chance):
		return NO_CELL
	# Not in the top row, so you don't see it before you dig.
	var rows := _ground.floor_row() - _ground.top()
	var top := room * (rows + 1)
	for attempt: int in 30:
		var cell := Vector2i(luck.randi_range(0, MineGround.COLUMNS - 1), top + luck.randi_range(1, rows - 1))
		if _ground.ores.ore_at(cell).is_empty():
			return cell
	return NO_CELL


## The find in the block of this cell, or "".
func find_at(cell: Vector2i, book: Book) -> String:
	if not _ground.is_dirt(cell) or _ground.room_of(cell.y) != _ground.room:
		return ""
	return pick(book) if _ground.origin(cell) == cell_in(_ground.room) else ""


## The find of your room: always the same one until you have it.
func pick(book: Book) -> String:
	return book.pick_missing(hash(Vector3i(_seed, _ground.room, 7)), _ground.is_behind_gate(_ground.top()))
