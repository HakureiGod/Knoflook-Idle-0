class_name MineGround
extends RefCounted
## The blocks of the mine: how many hits each still takes, and where each was before it fell.
## Cells are (column, row). Row 0 is the first line of dirt.
## The mine is split into rooms: some rows of dirt with a stone floor under them. Everything above the
## room you are in is open, and the rooms below it are untouched.

const COLUMNS := 6
const NONE := -1

## The room you are in. The first one is 0.
var room := 0
var ores: MineOres

var _hits: int
var _room_rows: int
var _tougher_every: int
## For each row that changed: first the hits left of each block (0 is open), then how far each fell.
var _rows: Dictionary[int, PackedInt32Array] = {}


func _init(hits: int, tougher_every: int, room_rows: int) -> void:
	_hits = hits
	_room_rows = room_rows
	_tougher_every = tougher_every
	ores = MineOres.new(0, room_rows)


## The highest row of dirt of this room.
func top() -> int:
	return room * (_room_rows + 1)


func floor_row() -> int:
	return top() + _room_rows


func is_floor(row: int) -> bool:
	return row >= 0 and room_of(row) * (_room_rows + 1) + _room_rows == row


func room_of(row: int) -> int:
	return floori(float(row) / (_room_rows + 1))


## How many blocks of this room still have to go.
func blocks_left() -> int:
	return dirt_left().size()


## Opens the floor of this room and everything above it.
func go_to_room(number: int) -> void:
	room = number
	_rows.clear()


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS


func is_open(cell: Vector2i) -> bool:
	if not is_inside(cell):
		return false
	return cell.y < top() or (_rows.has(cell.y) and _rows[cell.y][cell.x] == 0)


func is_solid(cell: Vector2i) -> bool:
	return is_inside(cell) and not is_open(cell)


## A block that can be dug away, so not a stone floor.
func is_dirt(cell: Vector2i) -> bool:
	return is_solid(cell) and not is_floor(cell.y)


## Every block of this room that still has to go.
func dirt_left() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row: int in range(top(), floor_row()):
		for column: int in COLUMNS:
			if is_solid(Vector2i(column, row)):
				cells.append(Vector2i(column, row))
	return cells


## Where this block was before anything fell. It keeps its picture and what is in it.
func origin(cell: Vector2i) -> Vector2i:
	if not _rows.has(cell.y) or not is_inside(cell):
		return cell
	return cell - Vector2i(0, _rows[cell.y][COLUMNS + cell.x])


## What is hidden in this block, or "" for plain dirt.
func ore_at(cell: Vector2i) -> String:
	return ores.ore_at(origin(cell)) if is_solid(cell) else ""


## Hits a whole block takes that started in this cell. An ore makes it tougher.
func whole_hits(from: Vector2i) -> int:
	return toughness(from.y) + ores.extra_hits(from)


## Hits plain dirt of this row takes. Deeper is tougher.
func toughness(row: int) -> int:
	return _hits + maxi(0, row) / _tougher_every


func hits_left(cell: Vector2i) -> int:
	if cell.y < top() or not is_inside(cell):
		return 0
	return _rows[cell.y][cell.x] if _rows.has(cell.y) else whole_hits(cell)


func take_hits(cell: Vector2i, count: int) -> void:
	_touch(cell.y)[cell.x] -= mini(count, hits_left(cell))


## The lowest block in this column that hangs over an open place, or NONE.
func hanging(column: int) -> int:
	for row: int in range(floor_row() - 1, top(), -1):
		var cell := Vector2i(column, row)
		if is_open(cell) and is_solid(cell + Vector2i.UP):
			return row - 1
	return NONE


## How far that block can come down, in rows.
func drop_height(column: int, bottom: int) -> int:
	var by := 0
	while is_open(Vector2i(column, bottom + by + 1)):
		by += 1
	return by


## If there is dirt anywhere above this cell.
func is_under_dirt(cell: Vector2i) -> bool:
	for row: int in range(top(), cell.y):
		if is_solid(Vector2i(cell.x, row)):
			return true
	return false


## Lets everything on top of this block come down by a number of rows, with one hit each.
## Returns the new rows, from the lowest up.
func drop(column: int, bottom: int, by: int) -> Array[int]:
	var landed: Array[int] = []
	var row := bottom
	while is_solid(Vector2i(column, row)):
		var fallen: int = _touch(row)[COLUMNS + column] + by
		var left := maxi(1, hits_left(Vector2i(column, row)) - 1)
		_touch(row)[column] = 0
		_rows[row][COLUMNS + column] = 0
		_touch(row + by)[column] = left
		_rows[row + by][COLUMNS + column] = fallen
		landed.append(row + by)
		row -= 1
	return landed


func to_data() -> Dictionary:
	var rows: Dictionary = {}
	for row: int in _rows:
		rows[str(row)] = Array(_rows[row])
	return rows


func from_data(rows: Dictionary) -> void:
	_rows.clear()
	for key: String in rows:
		var row := int(key)
		var saved: Array = rows[key]
		var values := PackedInt32Array()
		values.resize(COLUMNS * 2)
		for column: int in COLUMNS:
			values[COLUMNS + column] = int(saved[COLUMNS + column])
			# An update can make blocks softer.
			var most := whole_hits(Vector2i(column, row - values[COLUMNS + column]))
			values[column] = clampi(int(saved[column]), 0, most)
		_rows[row] = values


func _touch(row: int) -> PackedInt32Array:
	if not _rows.has(row):
		var values := PackedInt32Array()
		values.resize(COLUMNS * 2)
		for column: int in COLUMNS:
			values[column] = whole_hits(Vector2i(column, row))
		_rows[row] = values
	return _rows[row]
