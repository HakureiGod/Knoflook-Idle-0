class_name MineShaft
extends AreaRules
## The shaft of the mine: where you stand, which way you can go, and the dirt that falls down.

## {column, by, rows: the new rows from the lowest up, carried: you popped out on top, from: the cell you
## were in}
signal fell(fall: Dictionary)

const COLUMNS := MineGround.COLUMNS
const START := Vector2i(2, -1)
const NOWHERE := MineWays.NOWHERE

## Where you are: always an open cell.
var digger := START
var ground: MineGround
var pickaxe := MinePickaxe.new()

var _ways: MineWays
var _loose: MineLoose
## Seconds since you dug or moved.
var _rests_for := 0.0


## Call this when there is ground.
func make_shaft() -> void:
	_ways = MineWays.new(ground)
	_loose = MineLoose.new(ground)


func is_open_cell(cell: Vector2i) -> bool:
	return ground.is_open(cell)


func can_dig(cell: Vector2i) -> bool:
	return _ways.can_dig(cell)


func has_floor(cell: Vector2i) -> bool:
	return _ways.has_floor(cell)


func stand_for(block: Vector2i) -> Vector2i:
	return _ways.stand_for(block, digger, pickaxe.reach())


func top_of(column: int) -> Vector2i:
	return _ways.top_of(column)


func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return _ways.path(from, to)


## Goes to an open cell. What you held up there can come down.
func move_to(cell: Vector2i) -> void:
	_rests_for = 0.0
	if cell == digger:
		return
	var is_new := cell.x != digger.x
	digger = cell
	_find_loose()
	if is_new:
		_loose.wait_over(digger)


## Metres under the surface.
func depth() -> int:
	return digger.y + 1


## The lowest block of this column with nothing under it, or MineGround.NONE.
func hanging(column: int) -> int:
	return ground.hanging(column)


## The block that comes after this one by itself, because dirt falls. See MineWays.
func next_after(cell: Vector2i) -> Vector2i:
	return _ways.next_after(cell, digger) if is_loose(cell.x) else NOWHERE


func is_loose(column: int) -> bool:
	return _loose.has(column)


func _find_loose(dug: Array[int] = []) -> void:
	_loose.find(digger, dug)


## Lets a column fall. When you are under it, you pop out on top.
func _drop_column(column: int) -> void:
	var bottom := hanging(column)
	if bottom == MineGround.NONE:
		return
	var by := ground.drop_height(column, bottom)
	var from := digger
	var carried := digger.x == column and digger.y > bottom and digger.y <= bottom + by
	var rows := ground.drop(column, bottom, by)
	if carried:
		digger = Vector2i(column, rows[-1] - 1)
	fell.emit({"column": column, "by": by, "rows": rows, "carried": carried, "from": from})
	_fall()
	_find_loose()
	check_cleared()


## Drops you to the ground.
func _fall() -> void:
	while not has_floor(digger):
		digger += Vector2i.DOWN


## Starts what comes after the last block. See MineRules.
func check_cleared() -> void:
	pass
