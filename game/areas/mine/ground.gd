class_name MineGround
extends RefCounted
## The blocks of the mine: how many hits each still takes, and where each was before it fell.
## Cells are (column, row). Row 0 is the first line of dirt; everything above it is open.

const COLUMNS := 6
const NONE := -1

## The deepest row that was dug into. -1 is nothing yet.
var deepest := -1

var _hits: int
var _tougher_every: int
## For each row that changed: first the hits left of each block (0 is open), then how far each fell.
var _rows: Dictionary[int, PackedInt32Array] = {}


func _init(hits: int, tougher_every: int) -> void:
	_hits = hits
	_tougher_every = tougher_every


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS


func is_open(cell: Vector2i) -> bool:
	if not is_inside(cell):
		return false
	return cell.y < 0 or (_rows.has(cell.y) and _rows[cell.y][cell.x] == 0)


func is_solid(cell: Vector2i) -> bool:
	return is_inside(cell) and not is_open(cell)


## Where this block was before anything fell. It keeps its picture and what is in it.
func origin(cell: Vector2i) -> Vector2i:
	if not _rows.has(cell.y) or not is_inside(cell):
		return cell
	return cell - Vector2i(0, _rows[cell.y][COLUMNS + cell.x])


## Hits a whole block takes that started in this row. Deeper dirt is tougher.
func toughness(row: int) -> int:
	return _hits + maxi(0, row) / _tougher_every


func hits_left(cell: Vector2i) -> int:
	if cell.y < 0 or not is_inside(cell):
		return 0
	return _rows[cell.y][cell.x] if _rows.has(cell.y) else toughness(cell.y)


func take_hits(cell: Vector2i, count: int) -> void:
	_touch(cell.y)[cell.x] -= mini(count, hits_left(cell))
	if is_open(cell):
		deepest = maxi(deepest, cell.y)


## The lowest block in this column that hangs over an open place, or NONE. held: a cell that holds up
## what is above it, because someone is there.
func hanging(column: int, held: Vector2i) -> int:
	for row: int in range(deepest, 0, -1):
		var cell := Vector2i(column, row)
		if is_open(cell) and cell != held and is_solid(cell + Vector2i.UP):
			return row - 1
	return NONE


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


## Also reads saves from before blocks could fall, with only the hits.
func from_data(rows: Dictionary) -> void:
	_rows.clear()
	for key: String in rows:
		var row := int(key)
		var saved: Array = rows[key]
		var values := PackedInt32Array()
		values.resize(COLUMNS * 2)
		for column: int in COLUMNS:
			values[COLUMNS + column] = int(saved[COLUMNS + column]) if saved.size() > COLUMNS else 0
			# An update can make blocks softer.
			var most := toughness(row - values[COLUMNS + column])
			values[column] = clampi(int(saved[column]), 0, most)
		_rows[row] = values


func _touch(row: int) -> PackedInt32Array:
	if not _rows.has(row):
		var values := PackedInt32Array()
		values.resize(COLUMNS * 2)
		for column: int in COLUMNS:
			values[column] = toughness(row)
		_rows[row] = values
	return _rows[row]
