class_name MineRules
extends AreaRules
## The mine: a shaft of 6 blocks wide without an end. You can dig every block that touches a dug-out place,
## and dirt with nothing under it falls down. A stone floor stops you until its whole room is cleared.

## This column lost its support and will fall in a moment, from this row up.
signal loosened(column: int, bottom: int)
## {column, by, rows: the new rows from the lowest up, carried: you popped out on top, from: the cell you
## were in}
signal fell(fall: Dictionary)
## The room is cleared, and its floor starts to crack.
signal floor_cracked
## The floor of this row is gone, and you dropped into the next room.
signal floor_opened(row: int)

const COLUMNS := MineGround.COLUMNS
const SKILL := "mining"
const START := Vector2i(2, -1)
const NOWHERE := MineWays.NOWHERE

## Where you are: always an open cell.
var digger := START
var broken := 0
var pickaxe := MinePickaxe.new()
var ground: MineGround

var _content: Dictionary = AreaList.content("mine")
## Decides what lies where. 0 is a mine without ores.
var _seed := 0
var _luck := RandomNumberGenerator.new()
var _ways: MineWays
## Where the lit blocks of a vein were at first.
var _lit: Dictionary[Vector2i, bool] = {}
var _rests_for := 0.0
## Seconds until each loose column falls.
var _loose: Dictionary[int, float] = {}
## Seconds until the floor breaks. INF while the room is not cleared.
var _opens_in := INF


func _init() -> void:
	ground = MineGround.new(int(_content.hits), int(_content.tougher_every), int(_content.room_rows))
	_ways = MineWays.new(ground)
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
	return _ways.can_dig(cell)


func has_floor(cell: Vector2i) -> bool:
	return _ways.has_floor(cell)


## The block you mean when you touch this cell.
func meant_by(cell: Vector2i) -> Vector2i:
	return _ways.meant_by(cell, digger, pickaxe.reach())


func stand_for(block: Vector2i) -> Vector2i:
	return _ways.stand_for(block, digger, pickaxe.reach())


func top_of(column: int) -> Vector2i:
	return _ways.top_of(column)


func place_in_air(cell: Vector2i) -> Vector2i:
	return _ways.place_in_air(cell, digger)


func place_for(way: Vector2i) -> Vector2i:
	return _ways.place_for(way, digger)


func next_block(side: int) -> Vector2i:
	return _ways.next_block(digger, side)


func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return _ways.path(from, to)


## Goes to the block and hits it once. Returns {cell, damage, broke, ore, extra}, or {} if it
## can't be dug. extra: the hits your pickaxe's parts added, each with from: where it came from.
func dig(block: Vector2i) -> Dictionary:
	if not can_dig(block):
		return {}
	move_to(stand_for(block))
	var extra := pickaxe.extra_hits(ground, block, _luck)
	var result := _hit(block, power())
	if pickaxe.shows_veins() and not result.ore.is_empty():
		for cell: Vector2i in ground.ores.vein_at(result.origin):
			_lit[cell] = true
	result.extra = [] as Array[Dictionary]
	var dug: Array[int] = [block.x]  # the columns you broke something in
	var any_broke: bool = result.broke
	for hit: Dictionary in extra:
		var done := _hit(hit.cell, hit.damage)
		done.from = hit.from
		result.extra.append(done)
		if done.broke:
			any_broke = true
			dug.append(hit.cell.x)
	# You drop when there is nothing under you: a high block is hit in the middle of a jump.
	var stood := digger
	_fall()
	if any_broke or digger != stood:
		_find_loose(dug)
	if any_broke:
		_check_cleared()
	return result


func _hit(cell: Vector2i, damage: int) -> Dictionary:
	var origin := ground.origin(cell)
	var ore := ground.ore_at(cell)
	ground.take_hits(cell, damage)
	var broke := is_open_cell(cell)
	if broke:
		_break_open(ground.whole_hits(origin), ore)
	return {"cell": cell, "origin": origin, "damage": damage, "broke": broke, "ore": ore}


## Blocks of a vein that your amethyst lights up: {cell: ore}.
func lit_blocks() -> Dictionary[Vector2i, String]:
	var found: Dictionary[Vector2i, String] = {}
	if not _lit.is_empty():
		for cell: Vector2i in ground.dirt_left():
			if _lit.has(ground.origin(cell)):
				found[cell] = ground.ore_at(cell)
	return found


## Goes to an open cell. What you held up there can come down.
func move_to(cell: Vector2i) -> void:
	_rests_for = 0.0
	if cell == digger:
		return
	var is_new := cell.x != digger.x
	digger = cell
	_find_loose()
	if is_new and is_under(cell.x):
		_loose[cell.x] = float(_content.tremble_above_you)


## Damage of one hit.
func power() -> int:
	return pickaxe.power()


func sharpen() -> bool:
	if not spend({Bag.GOLD: pickaxe.sharpen_cost()}):
		return false
	pickaxe.sharpen()
	return true


func can_make(part: String) -> bool:
	return not pickaxe.is_made(part) and bag.has(pickaxe.part(part).cost)


## Makes a part from what is in your bag, and puts it on.
func make_part(part: String) -> bool:
	if not can_make(part) or not spend(pickaxe.part(part).cost):
		return false
	pickaxe.make(part)
	return true


## Metres under the surface.
func depth() -> int:
	return digger.y + 1


func hold_seconds() -> float:
	return float(_content.hold_seconds) / pickaxe.speed()


func tap_seconds() -> float:
	return float(_content.tap_seconds) / pickaxe.speed()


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


## The lowest block of this column with nothing under it, or MineGround.NONE.
func hanging(column: int) -> int:
	return ground.hanging(column)


## If you are right under the dirt that hangs in this column.
func is_under(column: int) -> bool:
	var bottom := hanging(column)
	return bottom != MineGround.NONE and digger.x == column and digger.y > bottom


## The block you go on with after you dug away this one, without choosing again: the one that is about to
## fall into its place (the same cell, so you wait for it), or the next one up when you dig over your head.
## NOWHERE when there is none.
func next_after(cell: Vector2i) -> Vector2i:
	if not is_open_cell(cell) or not is_loose(cell.x):
		return NOWHERE
	var bottom := hanging(cell.x)
	if bottom == MineGround.NONE or cell.y <= bottom:
		return NOWHERE
	if is_under(cell.x):
		return Vector2i(cell.x, bottom) if cell.y < digger.y else NOWHERE
	var highest := bottom
	while ground.is_solid(Vector2i(cell.x, highest - 1)):
		highest -= 1
	return cell if cell.y >= highest + ground.drop_height(cell.x, bottom) else NOWHERE


func is_loose(column: int) -> bool:
	return _loose.has(column)


func to_data() -> Dictionary:
	return {"digger": [digger.x, digger.y], "room": ground.room, "broken": broken,
		"pickaxe": pickaxe.to_data(), "seed": _seed, "rows": ground.to_data()}


func from_data(data: Dictionary) -> void:
	broken = int(data.get("broken", 0))
	# Before there were parts, only the sharpness was saved.
	pickaxe.from_data(data.get("pickaxe", {"sharpened": data.get("sharpened", 0)}))
	_lit.clear()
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
	_lit.clear()
	var block_experience := _experience_for(ground.toughness(row))
	_opens_in = INF
	ground.go_to_room(ground.room + 1)
	_fall()
	floor_opened.emit(row)
	skills.add(SKILL, int(_content.clear_bonus) * block_experience)


## Counts a broken block, and gives you what was in it and the experience.
func _break_open(tough: int, ore: String) -> void:
	broken += 1
	if not ore.is_empty():
		earn(ore, 1)
	skills.add(SKILL, _experience_for(tough))


func _experience_for(tough: int) -> int:
	return int(_content.experience) + tough - int(_content.hits)


## Every column with dirt over an open place starts to tremble: long when you are under it, and only a
## moment when you are digging it away yourself.
func _find_loose(dug: Array[int] = []) -> void:
	for column: int in COLUMNS:
		var bottom := hanging(column)
		if bottom == MineGround.NONE:
			_loose.erase(column)
			continue
		var trembles := float(_content.tremble_seconds)
		if is_under(column):
			trembles = float(_content.tremble_above_you)
		elif column in dug:
			trembles = float(_content.tremble_you_dig)
		if not _loose.has(column):
			_loose[column] = trembles
			loosened.emit(column, bottom)
		else:
			_loose[column] = minf(_loose[column], trembles)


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
	_check_cleared()


## Drops you to the ground.
func _fall() -> void:
	while not has_floor(digger):
		digger += Vector2i.DOWN
