class_name MineRules
extends AreaRules
## The mine: a shaft of 6 blocks wide without an end. You can dig every block that touches a dug-out place,
## and dirt with nothing under it falls down. A stone floor stops you until its whole room is cleared.

## This column lost its support and will fall in a moment, from this row up.
signal loosened(column: int, bottom: int)
## {column, by, rows: the new rows from the lowest up, burst: the cell of a block that broke on your head,
## ore: what was in it}
signal fell(fall: Dictionary)
## The room is cleared, and its floor starts to crack.
signal floor_cracked
## The floor of this row is gone, and you dropped into the next room.
signal floor_opened(row: int)

const COLUMNS := MineGround.COLUMNS
const SKILL := "mining"
const START := Vector2i(2, -1)
## When you tap beside a block you can dig, the nearest one this close counts, in blocks.
const HELPS_WITHIN := 2.3
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
## Going sideways through the air is this much worse than over the ground, so you walk first and leap last.
const AIR := 4
const NOWHERE := Vector2i(-1, -100)

## Where you are: always an open cell.
var digger := START
var broken := 0
## How many times you made your pickaxe sharper.
var sharpened := 0
var ground: MineGround

var _content: Dictionary = AreaList.content("mine")
## Decides what lies where. 0 is a mine without ores.
var _seed := 0
var _rests_for := 0.0
## Seconds until each loose column falls.
var _loose: Dictionary[int, float] = {}
## Seconds until the floor breaks. INF while the room is not cleared.
var _opens_in := INF


func _init() -> void:
	ground = MineGround.new(int(_content.hits), int(_content.tougher_every), int(_content.room_rows))
	set_seed(randi_range(1, 2_000_000_000))


func set_seed(number: int) -> void:
	_seed = number
	ground.ores = MineOres.new(number, int(_content.room_rows))


func is_open_cell(cell: Vector2i) -> bool:
	return ground.is_open(cell)


## Which sound an ore makes when you hit it.
func ore_sound(ore: String) -> String:
	return _content.ores[ore].sound


## How far a block is dug: 0 for whole, 1 to 3 for part of it, 4 for gone.
func stage(cell: Vector2i) -> int:
	var left := ground.hits_left(cell)
	if left == 0:
		return 4
	var whole := ground.whole_hits(ground.origin(cell))
	return ceili(3.0 * (whole - left) / whole)


## A block with another one on it shows cracks. Without one, its top gets lower.
func is_covered(cell: Vector2i) -> bool:
	return ground.is_solid(cell + Vector2i.UP)


func can_dig(cell: Vector2i) -> bool:
	if not ground.is_solid(cell) or ground.is_floor(cell.y):
		return false
	return SIDES.any(func(side: Vector2i) -> bool: return is_open_cell(cell + side))


## The block you mean when you touch this cell: itself, the ground under an open place, or the nearest one.
## When fallen dirt is in the way, you dig towards it from where you are.
func meant_by(cell: Vector2i) -> Vector2i:
	var block := _nearest_block(cell)
	if block == NOWHERE:
		return NOWHERE
	var stand := stand_for(block)
	if stand == digger or not path(digger, stand).is_empty():
		return block
	var best := NOWHERE
	for side: Vector2i in SIDES:
		var beside := digger + side
		if can_dig(beside) and (best == NOWHERE
				or Vector2(beside).distance_to(Vector2(cell)) < Vector2(best).distance_to(Vector2(cell))):
			best = beside
	return best


func _nearest_block(cell: Vector2i) -> Vector2i:
	if can_dig(cell):
		return cell
	if is_open_cell(cell):
		for down: int in range(1, 4):
			var below := cell + Vector2i.DOWN * down
			if not is_open_cell(below):
				if can_dig(below):
					return below
				break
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
	var costs: Dictionary[Vector2i, int] = {from: 0}
	var waiting: Array[Vector2i] = [from]
	while not waiting.is_empty():
		var cell := waiting[0]
		for other: Vector2i in waiting:
			if costs[other] < costs[cell]:
				cell = other
		waiting.erase(cell)
		if cell == to:
			break
		for side: Vector2i in SIDES:
			var other := cell + side
			if other.y < ground.top() - 2 or not is_open_cell(other):
				continue
			var cost := costs[cell] + (AIR if side.x != 0 and not has_floor(other) else 1)
			if cost < costs.get(other, 1_000_000):
				costs[other] = cost
				came_from[other] = cell
				if other not in waiting:
					waiting.append(other)
	var way: Array[Vector2i] = []
	if came_from.has(to):
		var cell := to
		while cell != from:
			way.push_front(cell)
			cell = came_from[cell]
	return way


## Goes to the block and hits it once. Returns {damage, broke, experience, ore}, or {} if it can't be dug.
func dig(block: Vector2i) -> Dictionary:
	if not can_dig(block):
		return {}
	move_to(stand_for(block))
	var tough := ground.whole_hits(ground.origin(block))
	var ore := ground.ore_at(block)
	ground.take_hits(block, power())
	var broke := is_open_cell(block)
	var experience := 0
	if broke:
		experience = _break_open(tough, ore)
	# You drop when there is nothing under you: a high block is hit in the middle of a jump.
	var stood := digger
	_fall()
	if broke or digger != stood:
		_find_loose()
	if broke:
		_check_cleared()
	return {"damage": power(), "broke": broke, "experience": experience, "ore": ore}


## Goes to an open cell. What you held up there can come down.
func move_to(cell: Vector2i) -> void:
	_rests_for = 0.0
	if cell != digger:
		digger = cell
		_find_loose()


## Damage of one hit.
func power() -> int:
	return 1 + sharpened


## Gold for the next point of damage.
func sharpen_cost() -> int:
	return roundi(float(_content.sharpen_cost) * pow(float(_content.sharpen_growth), sharpened))


func sharpen() -> bool:
	if not spend({Bag.GOLD: sharpen_cost()}):
		return false
	sharpened += 1
	return true


## Metres under the surface.
func depth() -> int:
	return digger.y + 1


func hold_seconds() -> float:
	return _content.hold_seconds


func tap_seconds() -> float:
	return _content.tap_seconds


func status() -> String:
	return "%d left · %d m" % [ground.blocks_left(), depth()]


func seconds_to_next() -> float:
	var next := _opens_in
	for column: int in _loose:
		next = minf(next, _loose[column])
	return maxf(0.0, next)


## In the air without digging, you drop to the ground after a moment.
func run(seconds: float) -> void:
	_rests_for += seconds
	if _rests_for > hold_seconds() * 1.5:
		_fall()
	for column: int in _loose.keys():
		if not _loose.has(column):
			continue  # it got support when another column fell
		_loose[column] -= seconds
		if _loose[column] <= Clock.SAME_MOMENT:
			_loose.erase(column)
			_drop_column(column)
	_opens_in -= seconds
	if _opens_in <= Clock.SAME_MOMENT:
		_open_floor()


## How far the floor has cracked: 0 for not, up to 1 when it breaks.
func floor_cracks() -> float:
	return 0.0 if _opens_in == INF else clampf(1.0 - _opens_in / float(_content.collapse_seconds), 0.0, 1.0)


## The lowest block of this column with nothing under it, or MineGround.NONE. Your head holds up what is
## right above it, but only when you can't hop aside.
func hanging(column: int) -> int:
	var can_hop := is_open_cell(digger + Vector2i.LEFT) or is_open_cell(digger + Vector2i.RIGHT)
	return ground.hanging(column, NOWHERE if can_hop else digger)


func is_loose(column: int) -> bool:
	return _loose.has(column)


func to_data() -> Dictionary:
	return {"digger": [digger.x, digger.y], "room": ground.room, "broken": broken,
		"sharpened": sharpened, "seed": _seed, "rows": ground.to_data()}


func from_data(data: Dictionary) -> void:
	broken = int(data.get("broken", 0))
	sharpened = int(data.get("sharpened", 0))
	if data.has("seed"):
		set_seed(int(data.seed))
	if data.has("room"):
		ground.go_to_room(int(data.room))
		# A save from before there were ores: the same room, but fresh.
		ground.from_data(data.rows if data.has("seed") else {})
	else:
		# A save from before there were rooms: a fresh room, about as deep as you were.
		ground.go_to_room(ground.room_of(maxi(0, int(data.get("deepest", 0)))))
	var at: Array = data.get("digger", [START.x, START.y])
	digger = Vector2i(int(at[0]), int(at[1]))
	if not is_open_cell(digger) or digger.y < ground.top() - 1:
		digger = Vector2i(START.x, ground.top() - 1)
	_opens_in = INF
	_loose.clear()
	_fall()
	_find_loose()
	_check_cleared()


## For the test menu: goes some rooms down at once.
func skip_rooms(count: int) -> void:
	ground.go_to_room(ground.room + count)
	digger = Vector2i(START.x, ground.top() - 1)
	_opens_in = INF
	_loose.clear()


func _check_cleared() -> void:
	if _opens_in == INF and ground.blocks_left() == 0:
		_opens_in = float(_content.collapse_seconds)
		floor_cracked.emit()


func _open_floor() -> void:
	var row := ground.floor_row()
	var block_experience := _experience_for(ground.toughness(row))
	_opens_in = INF
	ground.go_to_room(ground.room + 1)
	_fall()
	floor_opened.emit(row)
	skills.add(SKILL, int(_content.clear_bonus) * block_experience)


## Counts a broken block and returns the experience for it.
func _break_open(tough: int, ore: String) -> int:
	broken += 1
	if not ore.is_empty():
		earn(ore, 1)
	var experience := _experience_for(tough)
	skills.add(SKILL, experience)
	return experience


func _experience_for(tough: int) -> int:
	return int(_content.experience) + tough - int(_content.hits)


## Every column with dirt over an open place starts to tremble.
func _find_loose() -> void:
	for column: int in COLUMNS:
		var bottom := hanging(column)
		if bottom == MineGround.NONE:
			_loose.erase(column)
		elif not _loose.has(column):
			_loose[column] = float(_content.tremble_seconds)
			loosened.emit(column, bottom)


func _drop_column(column: int) -> void:
	var bottom := hanging(column)
	if bottom == MineGround.NONE:
		return
	var by := 0
	while is_open_cell(Vector2i(column, bottom + by + 1)):
		by += 1
	var burst := NOWHERE
	var ore := ""
	if digger.x == column and digger.y > bottom and digger.y <= bottom + by and not _hop_aside():
		# Nowhere to go: the lowest one breaks on your head, and you hold up the rest.
		burst = Vector2i(column, bottom)
		var tough := ground.whole_hits(ground.origin(burst))
		ore = ground.ore_at(burst)
		ground.take_hits(burst, 1_000_000)
		_break_open(tough, ore)
		by = digger.y - bottom
		bottom -= 1
	var rows := ground.drop(column, bottom, by)
	fell.emit({"column": column, "by": by, "rows": rows, "burst": burst, "ore": ore})
	_fall()
	_find_loose()
	_check_cleared()


## Jumps to an open place beside you, best with ground under it.
func _hop_aside() -> bool:
	var best := NOWHERE
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		var place := digger + side
		if is_open_cell(place) and (best == NOWHERE or has_floor(place)):
			best = place
	if best == NOWHERE:
		return false
	digger = best
	return true


## Drops you to the ground.
func _fall() -> void:
	while not has_floor(digger):
		digger += Vector2i.DOWN
