class_name MineRules
extends AreaRules
## The mine: a shaft of 6 blocks wide without an end. You can dig every block that touches a dug-out place.
## Cells are (column, row). Row 0 is the first line of dirt; everything above it is open.

const COLUMNS := 6
const SKILL := "mining"
const START := Vector2i(2, -1)
## When you tap beside a block you can dig, the nearest one this close counts, in blocks.
const HELPS_WITHIN := 2.3
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
const NOWHERE := Vector2i(-1, -100)

## Where you are: always an open cell.
var digger := START
## The deepest row you dug into. -1 is nothing yet.
var deepest := -1
var broken := 0

var _content: Dictionary = AreaList.content("mine")
## For each row that was touched: how many hits each block still takes. 0 is dug out.
var _rows: Dictionary[int, PackedInt32Array] = {}
var _rests_for := 0.0


func is_open_cell(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= COLUMNS:
		return false
	return cell.y < 0 or (_rows.has(cell.y) and _rows[cell.y][cell.x] == 0)


## Hits a whole block takes. Deeper dirt is tougher.
func toughness(row: int) -> int:
	return int(_content.hits) + maxi(0, row) / int(_content.tougher_every)


func hits_left(cell: Vector2i) -> int:
	if cell.y < 0 or cell.x < 0 or cell.x >= COLUMNS:
		return 0
	return _rows[cell.y][cell.x] if _rows.has(cell.y) else toughness(cell.y)


## How far a block is dug: 0 for whole, 1 to 3 for part of it, 4 for gone.
func stage(cell: Vector2i) -> int:
	var left := hits_left(cell)
	if left == 0:
		return 4
	var whole := toughness(cell.y)
	return ceili(3.0 * (whole - left) / whole)


func can_dig(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= COLUMNS or cell.y < 0 or is_open_cell(cell):
		return false
	return SIDES.any(func(side: Vector2i) -> bool: return is_open_cell(cell + side))


## The block you mean when you touch this cell: itself, the ground under an open place, or the nearest one.
func meant_by(cell: Vector2i) -> Vector2i:
	if can_dig(cell):
		return cell
	if is_open_cell(cell):
		for down: int in range(1, 4):
			var below := cell + Vector2i.DOWN * down
			if not is_open_cell(below):
				return below if can_dig(below) else NOWHERE
	var best := NOWHERE
	var best_distance := HELPS_WITHIN
	for row: int in range(cell.y - 2, cell.y + 3):
		for column: int in COLUMNS:
			var other := Vector2i(column, row)
			var distance := Vector2(other).distance_to(Vector2(cell))
			if distance < best_distance and can_dig(other):
				best = other
				best_distance = distance
	return best


## Where you stand to dig this block: where you are now if that works, else on top of it, else beside it.
func stand_for(block: Vector2i) -> Vector2i:
	for side: Vector2i in SIDES:
		if block + side == digger:
			return digger
	var hanging := NOWHERE
	for side: Vector2i in SIDES:
		var place := block + side
		if is_open_cell(place):
			if has_floor(place):
				return place
			if hanging == NOWHERE:
				hanging = place
	return hanging


func has_floor(cell: Vector2i) -> bool:
	return not is_open_cell(cell + Vector2i.DOWN)


## The way through open cells, without the start. Empty when you are already there.
func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var came_from: Dictionary[Vector2i, Vector2i] = {from: from}
	var queue: Array[Vector2i] = [from]
	var next := 0
	while next < queue.size() and not came_from.has(to):
		var cell := queue[next]
		next += 1
		for side: Vector2i in SIDES:
			var other := cell + side
			if other.y >= START.y and is_open_cell(other) and not came_from.has(other):
				came_from[other] = cell
				queue.append(other)
	var way: Array[Vector2i] = []
	if came_from.has(to):
		var cell := to
		while cell != from:
			way.push_front(cell)
			cell = came_from[cell]
	return way


## Goes to the block and hits it once. Returns {damage, broke, experience}, or {} if it can't be dug.
func dig(block: Vector2i) -> Dictionary:
	if not can_dig(block):
		return {}
	digger = stand_for(block)
	_rests_for = 0.0
	if not _rows.has(block.y):
		var row := PackedInt32Array()
		row.resize(COLUMNS)
		row.fill(toughness(block.y))
		_rows[block.y] = row
	var damage := mini(power(), hits_left(block))
	_rows[block.y][block.x] -= damage
	var broke := is_open_cell(block)
	var experience := 0
	if broke:
		broken += 1
		deepest = maxi(deepest, block.y)
		experience = int(_content.experience) + toughness(block.y) - int(_content.hits)
		skills.add(SKILL, experience)
		if block == digger + Vector2i.DOWN:
			_fall()
	return {"damage": damage, "broke": broke, "experience": experience}


## Damage of one hit. The pickaxe will decide this in step 3.
func power() -> int:
	return 1


## Metres under the surface.
func depth() -> int:
	return digger.y + 1


func hold_seconds() -> float:
	return _content.hold_seconds


func tap_seconds() -> float:
	return _content.tap_seconds


func status() -> String:
	return "%d m" % depth()


## After hanging on a wall for a moment without digging, you drop to the ground.
func run(seconds: float) -> void:
	_rests_for += seconds
	if _rests_for > hold_seconds() * 1.5:
		_fall()


func to_data() -> Dictionary:
	var rows: Dictionary = {}
	for row: int in _rows:
		rows[str(row)] = Array(_rows[row])
	return {"digger": [digger.x, digger.y], "deepest": deepest, "broken": broken, "rows": rows}


func from_data(data: Dictionary) -> void:
	_rows.clear()
	var rows: Dictionary = data.get("rows", {})
	for row: String in rows:
		var hits := PackedInt32Array()
		for column: int in COLUMNS:
			# An update can make blocks softer.
			hits.append(clampi(int(rows[row][column]), 0, toughness(int(row))))
		_rows[int(row)] = hits
	deepest = int(data.get("deepest", -1))
	broken = int(data.get("broken", 0))
	var at: Array = data.get("digger", [START.x, START.y])
	digger = Vector2i(int(at[0]), int(at[1]))
	if not is_open_cell(digger):
		digger = START
	_fall()


## For the test menu: digs a narrow shaft down at once.
func jump_down(rows: int) -> void:
	var column := digger.x
	for step: int in rows:
		var row := PackedInt32Array()
		row.resize(COLUMNS)
		row.fill(toughness(deepest + 1))
		if _rows.has(digger.y + 1):
			row = _rows[digger.y + 1]
		row[column] = 0
		_rows[digger.y + 1] = row
		digger.y += 1
		deepest = maxi(deepest, digger.y)
	_fall()


func _fall() -> void:
	while not has_floor(digger):
		digger += Vector2i.DOWN
