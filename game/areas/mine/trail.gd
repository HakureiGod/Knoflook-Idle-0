class_name MineTrail
extends RefCounted
## A line of glow worms over the dirt, from one block to the next, with something big in the last one. It always runs
## over blocks you can get at. While it is there, your Worker follows it.

## Where the blocks of the trail were before anything fell. The last one holds the prize.
var blocks: Array[Vector2i] = []
## The ore at the end, or "" when there is no trail.
var prize := ""

var _ground: MineGround


func _init(ground: MineGround) -> void:
	_ground = ground


func clear() -> void:
	blocks.clear()
	prize = ""


## Lays a trail, starting close to this column. ore: what lies at the end.
func lay(column: int, length: int, ore: String, luck: RandomNumberGenerator) -> void:
	clear()
	# The dirt of each column from the top down, as if you dig the trail while it is made.
	var columns: Array[Array] = []
	for number: int in MineGround.COLUMNS:
		columns.append(_ground.dirt_left().filter(func(cell: Vector2i) -> bool: return cell.x == number))
	var last := Vector2i.ZERO
	var way := 1 if column < MineGround.COLUMNS / 2 else -1  # it runs on to one side, and turns at the wall
	for step: int in length:
		var options := _near(columns, column, 0 if step == 0 else 1)
		if options.is_empty():
			break
		var close := options.filter(func(cell: Vector2i) -> bool: return step > 0 and absi(cell.y - last.y) <= 1 and cell.x != last.x)
		if not close.is_empty():
			options = close
		var ahead := options.filter(func(cell: Vector2i) -> bool: return signi(cell.x - last.x) == way)
		if step > 0 and not ahead.is_empty():
			options = ahead
		var next: Vector2i = options[luck.randi_range(0, options.size() - 1)]
		if step > 0 and next.x != last.x:
			way = signi(next.x - last.x)
		last = next
		column = last.x
		columns[column].pop_front()
		blocks.append(_ground.origin(last))
	if not blocks.is_empty():
		prize = ore
		_ground.put_ore(last, ore)


## The top blocks of the columns this close, or of the nearest ones that still have dirt.
func _near(columns: Array[Array], column: int, away: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for far: int in MineGround.COLUMNS:
		for side: int in [-1, 1] if far > 0 else [1]:
			var number := column + far * side
			if number >= 0 and number < MineGround.COLUMNS and not columns[number].is_empty():
				found.append(columns[number][0])
		if far >= away and not found.is_empty():
			break
	return found


## Where the blocks of the trail are now, in order.
func cells() -> Array[Vector2i]:
	if blocks.is_empty():
		return []
	var now: Dictionary[Vector2i, Vector2i] = {}
	for cell: Vector2i in _ground.dirt_left():
		now[_ground.origin(cell)] = cell
	var found: Array[Vector2i] = []
	for block: Vector2i in blocks:
		if now.has(block):
			found.append(now[block])
	return found


## The next block to dig, or NOWHERE.
func next(can_dig: Callable) -> Vector2i:
	for cell: Vector2i in cells():
		if can_dig.call(cell):
			return cell
	return MineRules.NOWHERE


## If the last block is gone, and so what was in it is yours.
func is_done() -> bool:
	return not blocks.is_empty() and cells().all(func(cell: Vector2i) -> bool: return _ground.origin(cell) != blocks[-1])
