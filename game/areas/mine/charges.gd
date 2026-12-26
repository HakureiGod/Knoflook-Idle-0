class_name MineCharges
extends RefCounted
## The charges for your power moves: digging fills them, a move uses one. Also which blocks a move hits, and
## the bonus for breaking many at once.

const DOWN := Vector2i.DOWN
const UP := Vector2i.UP

## More crystals than you start with.
var extra := 0

var _content: Dictionary = AreaList.content("mine").power
var _ground: MineGround
## Hits you saved up.
var _filled := 0


func _init(ground: MineGround) -> void:
	_ground = ground


## How many are ready.
func count() -> int:
	return _filled / int(_content.hits_per_charge)


func most() -> int:
	return int(_content.charges) + extra


## How full one of them is, 0 to 1. The first is number 0.
func share(number: int) -> float:
	return clampf(float(_filled) / int(_content.hits_per_charge) - number, 0.0, 1.0)


func fill(hits := 1) -> void:
	_filled = mini(_filled + hits, most() * int(_content.hits_per_charge))


func fill_all() -> void:
	fill(most() * int(_content.hits_per_charge))


## Fills up the first one.
func fill_one() -> void:
	fill(maxi(0, int(_content.hits_per_charge) - _filled))


## One whole crystal more. False when all of them are full.
func give_one() -> bool:
	if count() == most():
		return false
	fill(int(_content.hits_per_charge))
	return true


func use() -> bool:
	if count() == 0:
		return false
	_filled -= int(_content.hits_per_charge)
	return true


## Times your normal damage.
func strength() -> int:
	return int(_content.strength)


## The bonus for this many at once: {from, word, gold, experience}, or {}.
func bonus(blocks: int) -> Dictionary:
	var best: Dictionary = {}
	for step: Dictionary in _content.bonuses:
		if blocks >= int(step.from):
			best = step
	return best


## The place a move really goes to: the nearest column, or for a dash the nearest row, that still has dirt.
## So a charge is never wasted. NOWHERE when the room is empty.
func aim(way: Vector2i, cell: Vector2i) -> Vector2i:
	var best := MineWays.NOWHERE
	var nearest := MineWays.FAR
	for block: Vector2i in _ground.dirt_left():
		var far := absi(block.y - cell.y) if way.y == 0 else absi(block.x - cell.x)
		if far < nearest:
			nearest = far
			best = Vector2i(cell.x, block.y) if way.y == 0 else Vector2i(block.x, cell.y)
	return best


## The blocks a move hits, in the order it gets to them. Down: a whole column. Sideways: a whole row, in that
## direction. Up: the top block of every column, from where you land.
func blocks(way: Vector2i, cell: Vector2i) -> Array[Vector2i]:
	var hit: Array[Vector2i] = []
	var seen: Array[int] = []
	for block: Vector2i in _ground.dirt_left():
		if way.y == 0:
			if block.y == cell.y:
				hit.append(block)
		elif way == DOWN:
			if block.x == cell.x:
				hit.append(block)
		elif block.x not in seen:
			seen.append(block.x)
			hit.append(block)
	if way.y == 0 and way.x < 0:
		hit.reverse()
	elif way == UP:
		hit.sort_custom(func(one: Vector2i, other: Vector2i) -> bool:
			return absi(one.x - cell.x) < absi(other.x - cell.x))
	return hit


func to_data() -> int:
	return _filled


func from_data(filled: int) -> void:
	_filled = 0
	fill(filled)
