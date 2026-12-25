class_name MineWays
extends RefCounted
## Finds the way through the open places of the mine: which block comes next, where you stand to dig it, and
## how you get there.

const NOWHERE := Vector2i(-1, -100)
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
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


## Where you stand on top of a column.
func top_of(column: int) -> Vector2i:
	var row := _ground.top()
	while _ground.is_open(Vector2i(column, row)):
		row += 1
	return Vector2i(column, row - 1)


## The block you go on with after you dug away this one, in a column that is about to fall: the one that comes
## into its place (the same cell, so you wait for it), or the next one up when you dig over your head.
## NOWHERE when there is none.
func next_after(cell: Vector2i, digger: Vector2i) -> Vector2i:
	var bottom := _ground.hanging(cell.x)
	if not _ground.is_open(cell) or bottom == MineGround.NONE or cell.y <= bottom:
		return NOWHERE
	if digger.x == cell.x and digger.y > bottom:
		return Vector2i(cell.x, bottom) if cell.y < digger.y else NOWHERE
	var highest := bottom
	while _ground.is_solid(Vector2i(cell.x, highest - 1)):
		highest -= 1
	return cell if cell.y >= highest + _ground.drop_height(cell.x, bottom) else NOWHERE


## The next one after this block when nothing comes into its place: the one behind it, or see next_block.
## falls_into: tells what falls into a cell.
func go_on(block: Vector2i, digger: Vector2i, from_top: bool, leaves: Array[int], falls_into: Callable) -> Vector2i:
	var side := signi(block.x - digger.x) if block != NOWHERE else 0
	var behind := block + Vector2i(side, 0)
	if side != 0 and behind.x not in leaves and not from_top and (can_dig(behind) or falls_into.call(behind) == behind):
		return behind
	return next_block(digger, side, from_top, leaves)


## The next block when nothing falls into place: under you, or else in the nearest column. side: where to look
## first. from_top: from the top of that column, else from the ground. It can still be falling into its
## place. leaves: the columns of your Worker and your Drill, that you only go to when no others are left. NOWHERE when all is gone.
func next_block(digger: Vector2i, side: int, from_top: bool, leaves: Array[int] = []) -> Vector2i:
	if can_dig(digger + Vector2i.DOWN):
		return digger + Vector2i.DOWN
	var first := side if side != 0 else 1
	for distance: int in MineGround.COLUMNS:
		for column: int in [digger.x + first * distance, digger.x - first * distance]:
			if column < 0 or column >= MineGround.COLUMNS or column in leaves or _ground.is_floor(top_of(column).y + 1):
				continue
			if distance == 0 and _ground.is_under_dirt(digger):
				continue  # it comes down by itself, and brings you up
			var lowest := Vector2i(column, _ground.floor_row() - 1)
			var is_waiting := _ground.is_open(lowest)
			if not from_top and (is_waiting or can_dig(lowest)):
				return lowest
			return top_of(column) + Vector2i.DOWN
	return NOWHERE if leaves.is_empty() else next_block(digger, side, from_top, leaves.slice(0, -1))


## The last open cell of a row, on that side, or otherwise when it has none.
func end_of_row(side: int, row: int, otherwise: Vector2i) -> Vector2i:
	for step: int in MineGround.COLUMNS:
		var cell := Vector2i(MineGround.COLUMNS - 1 - step if side > 0 else step, row)
		if _ground.is_open(cell):
			return cell
	return otherwise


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
