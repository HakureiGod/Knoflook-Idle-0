class_name MineWays
extends RefCounted
## Finds the way through the open places of the mine: which block you mean, where you stand to dig it,
## and how you get there.

const NOWHERE := Vector2i(-1, -100)
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
## When you tap beside a block you can dig, the nearest one this close counts, in blocks.
const HELPS_WITHIN := 2.3
## Going sideways through the air is this much worse than over the ground, so you walk first and leap last.
const AIR := 4
const FAR := 1_000_000

var _ground: MineGround


func _init(ground: MineGround) -> void:
	_ground = ground


func has_floor(cell: Vector2i) -> bool:
	return not _ground.is_open(cell + Vector2i.DOWN)


func can_dig(cell: Vector2i) -> bool:
	if not _ground.is_solid(cell) or _ground.is_floor(cell.y):
		return false
	return SIDES.any(func(side: Vector2i) -> bool: return _ground.is_open(cell + side))


## The block you mean when you touch this cell: itself, the ground under an open place, or the nearest one.
## With dirt above you and no way out, you first break through it, straight up.
func meant_by(cell: Vector2i, digger: Vector2i, reach: int) -> Vector2i:
	var block := _nearest_block(cell)
	if block == NOWHERE:
		return NOWHERE
	var stand := stand_for(block, digger, reach)
	if stand == digger or not path(digger, stand).is_empty():
		return block
	if _ground.is_under_dirt(digger):
		var above := digger + Vector2i.UP
		while _ground.is_open(above):
			above += Vector2i.UP
		return above
	var best := NOWHERE
	for side: Vector2i in SIDES:
		var beside := digger + side
		if can_dig(beside) and (best == NOWHERE
				or Vector2(beside).distance_to(Vector2(cell)) < Vector2(best).distance_to(Vector2(cell))):
			best = beside
	return best


## Where you stand to dig this block: where you are now if that works, else on top of it, else beside it.
## You only go under loose dirt when there is no other way.
## A reach of 2 looks for the nearest ground you can hit it from, before you have to jump.
func stand_for(block: Vector2i, digger: Vector2i, reach: int) -> Vector2i:
	var beside: Array[Vector2i] = []
	for side: Vector2i in SIDES:
		if _ground.is_open(block + side):
			beside.append(block + side)
	if digger in beside:
		return digger
	if reach > 1:
		var place := _nearest_in_reach(block, beside, digger, reach)
		if place != NOWHERE and not _ground.is_under_dirt(place):
			return place
	var best := NOWHERE
	for place: Vector2i in beside:
		if best == NOWHERE or _worse(place) < _worse(best):
			best = place
	return best


func _worse(place: Vector2i) -> int:
	return (2 if _ground.is_under_dirt(place) else 0) + (0 if has_floor(place) else 1)


## The way through open cells, without the start. Empty when you are already there.
func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came_from: Dictionary[Vector2i, Vector2i] = {}
	_costs(from, came_from)
	var way: Array[Vector2i] = []
	if came_from.has(to):
		var cell := to
		while cell != from:
			way.push_front(cell)
			cell = came_from[cell]
	return way


## What it costs to get to every open cell from here. came_from is filled with the way back.
func _costs(from: Vector2i, came_from: Dictionary[Vector2i, Vector2i]) -> Dictionary[Vector2i, int]:
	var costs: Dictionary[Vector2i, int] = {from: 0}
	var waiting: Array[Vector2i] = [from]
	while not waiting.is_empty():
		var cell := waiting[0]
		for other: Vector2i in waiting:
			if costs[other] < costs[cell]:
				cell = other
		waiting.erase(cell)
		for side: Vector2i in SIDES:
			var other := cell + side
			if other.y < _ground.top() - 2 or not _ground.is_open(other):
				continue
			var cost := costs[cell] + (AIR if side.x != 0 and not has_floor(other) else 1)
			if cost < costs.get(other, FAR):
				costs[other] = cost
				if other != from:
					came_from[other] = cell
				if other not in waiting:
					waiting.append(other)
	return costs


## Open cells with ground under them, within reach of the block and with nothing in between.
func _nearest_in_reach(block: Vector2i, beside: Array[Vector2i], digger: Vector2i, reach: int) -> Vector2i:
	var places := beside.duplicate()
	var edge := beside
	for step: int in reach:
		var next: Array[Vector2i] = []
		for cell: Vector2i in edge:
			for side: Vector2i in SIDES:
				var other := cell + side
				var far := maxi(absi(other.x - block.x), absi(other.y - block.y))
				if far <= reach and other not in places and _ground.is_open(other):
					places.append(other)
					next.append(other)
		edge = next
	if digger in places and has_floor(digger):
		return digger
	var costs := _costs(digger, {})
	var best := NOWHERE
	for place: Vector2i in places:
		if not has_floor(place) or not costs.has(place):
			continue
		if _ground.is_under_dirt(place):
			costs[place] += FAR
		if best == NOWHERE or costs[place] < costs[best]:
			best = place
	return best


func _nearest_block(cell: Vector2i) -> Vector2i:
	if can_dig(cell):
		return cell
	if _ground.is_open(cell):
		for down: int in range(1, 4):
			var below := cell + Vector2i.DOWN * down
			if not _ground.is_open(below):
				if can_dig(below):
					return below
				break
	var best := NOWHERE
	# On dirt, any distance is fine: you always get as close as you can.
	var is_dirt := _ground.is_dirt(cell)
	var best_distance := float(FAR) if is_dirt else HELPS_WITHIN
	var rows := _ground.floor_row() - _ground.top() if is_dirt else 2
	for row: int in range(cell.y - rows, cell.y + rows + 1):
		for column: int in MineGround.COLUMNS:
			var other := Vector2i(column, row)
			var distance := Vector2(other).distance_to(Vector2(cell))
			if distance < best_distance and can_dig(other):
				best = other
				best_distance = distance
	return best
