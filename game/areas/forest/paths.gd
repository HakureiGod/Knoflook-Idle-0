class_name ForestPaths
extends RefCounted
## Finds the way around trees, bushes and water, in steps of half a metre.

const STEP := 0.5
## How close you come to the middle of something solid, in metres.
const ROOM := 0.62
const LIGHT_GRASS := ","
const OPEN: Array[String] = [LIGHT_GRASS, GroundMap.SHALLOW, GroundMap.BRIDGE]
const NEAREST := 14  # steps to look around for a free place

var _grid := AStarGrid2D.new()
var _closed: Dictionary[Vector2i, bool] = {}


## start: a place you can surely stand. Whatever you can't reach from there is closed.
func _init(map: GroundMap, start: Vector2) -> void:
	var size := Vector2i(roundi(map.columns / STEP), roundi(map.rows / STEP))
	_grid.region = Rect2i(Vector2i.ZERO, size)
	_grid.cell_size = Vector2(STEP, STEP)
	_grid.offset = Vector2(STEP, STEP) / 2.0
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y: int in size.y:
		for x: int in size.x:
			_grid.set_point_solid(Vector2i(x, y), not _is_free(map, (Vector2(x, y) + Vector2(0.5, 0.5)) * STEP))
	_keep_connected(start)


## Something lies over the path here, or it is gone again.
func close(area: Rect2, is_closed: bool) -> void:
	var from := _cell(area.position)
	for y: int in range(from.y, _cell(area.end).y + 1):
		for x: int in range(from.x, _cell(area.end).x + 1):
			var cell := Vector2i(x, y)
			if is_closed and not _grid.is_point_solid(cell):
				_closed[cell] = true
				_grid.set_point_solid(cell)
			elif not is_closed and _closed.erase(cell):
				_grid.set_point_solid(cell, false)


## The places to walk past, from here to there or as near to it as you can get. The last one is where you end.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _nearest_free(from)
	var end := _nearest_free(to)
	var full := _grid.get_point_path(start, end, true)
	if full.is_empty():
		return full
	if _cell(to) == _cell(full[-1]):
		full[-1] = to
	# Straight on where nothing is in between.
	var short := PackedVector2Array()
	var here := from
	var next := 0
	while next < full.size():
		var far := full.size() - 1
		while far > next and not is_clear(here, full[far]):
			far -= 1
		short.append(full[far])
		here = full[far]
		next = far + 1
	return short


func is_clear(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / (STEP * 0.1))
	for step: int in range(1, steps + 1):
		if not can_stand(from.lerp(to, float(step) / steps)):
			return false
	return true


func can_stand(at: Vector2) -> bool:
	var cell := _cell(at)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / STEP).floor())


func _nearest_free(at: Vector2) -> Vector2i:
	var cell := _cell(at).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)
	var best := cell
	var shortest := INF
	for away: int in NEAREST:
		for y: int in range(-away, away + 1):
			for x: int in range(-away, away + 1):
				var other := cell + Vector2i(x, y)
				if maxi(absi(x), absi(y)) != away or not _grid.is_in_boundsv(other) or _grid.is_point_solid(other):
					continue
				var far := ((Vector2(other) + Vector2(0.5, 0.5)) * STEP).distance_to(at)
				if far < shortest:
					shortest = far
					best = other
		if shortest < INF:
			return best
	# Far away among the trees: the nearest free place of all.
	for y: int in _grid.region.size.y:
		for x: int in _grid.region.size.x:
			var far := ((Vector2(x, y) + Vector2(0.5, 0.5)) * STEP).distance_to(at)
			if far < shortest and not _grid.is_point_solid(Vector2i(x, y)):
				shortest = far
				best = Vector2i(x, y)
	return best


func _is_free(map: GroundMap, at: Vector2) -> bool:
	var square := Vector2i(at.floor())
	if map.ground_at(square.x, square.y) == GroundMap.WATER or not Rect2(1.0, 1.0, map.columns - 2.0, map.rows - 2.0).has_point(at):
		return false
	# Only on the light grass, in shallow water and right beside it, so you never get lost behind the trees.
	var is_light := false
	for side: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		is_light = is_light or map.ground_at(square.x + side.x, square.y + side.y) in OPEN
	if not is_light:
		return false
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var other := square + Vector2i(x, y)
			if map.thing_at(other.x, other.y) in GroundMap.SOLID and at.distance_to(Vector2(other) + Vector2(0.5, 0.6)) < ROOM:
				return false
	return true


## Closes the small holes between the trees that you can't walk to.
func _keep_connected(from: Vector2) -> void:
	var start := _nearest_free(from)
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var other := cell + side
			if _grid.is_in_boundsv(other) and not _grid.is_point_solid(other) and not reached.has(other):
				reached[other] = true
				queue.append(other)
	for y: int in _grid.region.size.y:
		for x: int in _grid.region.size.x:
			if not reached.has(Vector2i(x, y)):
				_grid.set_point_solid(Vector2i(x, y))


## From here along all these places, in metres.
static func length(from: Vector2, way: PackedVector2Array) -> float:
	var total := 0.0
	for place: Vector2 in way:
		total += from.distance_to(place)
		from = place
	return total
