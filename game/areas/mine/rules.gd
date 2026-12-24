class_name MineRules
extends AreaRules
## The mine: a shaft of 6 blocks wide without an end. You can dig every block that touches a dug-out place,
## and dirt with nothing under it falls down. A stone floor stops you until its whole room is cleared.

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
var charges: MineCharges
var sight: MineSight
var caves: MineCaves
var finds: MineFinds
var events: MineEvents
var door: MineDoor
var boss: MineBoss

var _content: Dictionary = AreaList.content("mine")
## Decides what lies where. 0 is a mine without ores.
var _seed := 0
var _luck := RandomNumberGenerator.new()
var _ways: MineWays
var _rests_for := 0.0
var _loose: MineLoose
## Seconds until the floor breaks. INF while the room is not cleared.
var _opens_in := INF


func _init() -> void:
	ground = MineGround.new(int(_content.hits), int(_content.tougher_every), int(_content.room_rows))
	_ways = MineWays.new(ground)
	charges = MineCharges.new(ground)
	sight = MineSight.new(ground)
	caves = MineCaves.new(ground)
	finds = MineFinds.new(ground, caves)
	events = MineEvents.new(ground, caves, finds)
	door = MineDoor.new(ground, caves)
	boss = MineBoss.new(self)
	_loose = MineLoose.new(ground)
	set_seed(randi_range(1, 2_000_000_000))


func set_seed(number: int) -> void:
	_seed = number
	ground.ores = MineOres.new(number, int(_content.room_rows))
	caves.set_seed(number)
	finds.set_seed(number)
	events.set_seed(number)
	door.set_seed(number)


func is_open_cell(cell: Vector2i) -> bool:
	return ground.is_open(cell)


## Which sound an ore makes when you hit it.
func ore_sound(ore: String) -> String:
	return _content.ores[ore].sound


func can_dig(cell: Vector2i) -> bool:
	return _ways.can_dig(cell)


func has_floor(cell: Vector2i) -> bool:
	return _ways.has_floor(cell)


func stand_for(block: Vector2i) -> Vector2i:
	return _ways.stand_for(block, digger, pickaxe.reach())


func top_of(column: int) -> Vector2i:
	return _ways.top_of(column)


## The block to go on with after this one, so you clear the whole room by yourself: the one that falls into its
## place, the one behind it, the one under you, or the nearest.
func go_on(block: Vector2i) -> Vector2i:
	var following := next_after(block)
	if following != NOWHERE:
		return following
	var from_top := pickaxe.digs_from_top()
	var side := signi(block.x - digger.x) if block != NOWHERE else 0
	var behind := block + Vector2i(side, 0)
	if side != 0 and not from_top and (can_dig(behind) or next_after(behind) == behind):
		return behind
	return _ways.next_block(digger, side, from_top)


func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return _ways.path(from, to)


## Goes to the block and hits it once. Returns {cell, damage, broke, ore, extra}, or {} if it
## can't be dug. extra: the hits your pickaxe's parts added, each with from: where it came from.
func dig(block: Vector2i) -> Dictionary:
	if not can_dig(block):
		return {}
	move_to(stand_for(block))
	charges.fill(book.more(Book.POWER, 1))
	var extra := pickaxe.extra_hits(ground, block, _luck)
	var result := _hit(block, power())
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
		check_cleared()
	return result


## The place a flick goes to: the crack of a side cave, or the nearest dirt. NOWHERE when there is none.
func aim(way: Vector2i, cell: Vector2i) -> Vector2i:
	return Vector2i(cell.x, caves.crack().row) if caves.is_aimed(way, cell) else charges.aim(way, cell)


## A power move, with one of your charges: hits every block in its way, and ore gives more. Returns {hits, count:
## how many blocks broke or fell, bonus, stop: where a dash ends}, or {} without a charge or dirt. A dash at a crack breaks
## the whole row, and opens the side cave.
func strike(way: Vector2i, cell: Vector2i) -> Dictionary:
	var blocks := charges.blocks(way, cell)
	var opens: bool = caves.is_aimed(way, cell) and cell.y == caves.crack().row
	if (blocks.is_empty() and not opens) or not charges.use():
		return {}
	var hits: Array[Dictionary] = []
	var dug: Array[int] = []
	var count := 0
	for block: Vector2i in blocks:
		var damage := maxi(power() * charges.strength(), ground.hits_left(block) if opens else 0)
		hits.append(_hit(block, damage, int(_content.power.ore)))
		if hits[-1].broke:
			count += 1
			dug.append(block.x)
	if way.y == 0:
		digger = _ways.end_of_row(way.x, cell.y, digger)
	_rests_for = 0.0
	var stop := digger
	_fall()
	# What comes down because of this counts too, one for each column.
	for column: int in dug:
		count += 1 if way.y == 0 and hanging(column) != MineGround.NONE else 0
	_find_loose(dug)
	_loose.hurry(digger.x)
	var bonus := charges.bonus(count)
	_give(bonus)
	if way == MineCharges.UP:
		_give(events.blow(true))
	check_cleared()
	if opens:
		caves.open(ground.toughness(cell.y), finds.pick(book))
	return {"hits": hits, "count": count, "bonus": bonus, "stop": stop}


## bonus: {gold, experience}, or {}.
func _give(bonus: Dictionary) -> void:
	if not bonus.is_empty():
		earn(Bag.GOLD, book.more(Book.GOLD, int(bonus.gold)))
		_learn(int(bonus.experience))


func find_at(cell: Vector2i) -> String:
	return finds.find_at(cell, book)


## ore_count: how many you get when there is an ore in it.
func _hit(cell: Vector2i, damage: int, ore_count := 1) -> Dictionary:
	var origin := ground.origin(cell)
	var ore := ground.ore_at(cell)
	var find := find_at(cell)
	ground.take_hits(cell, damage)
	var broke := is_open_cell(cell)
	if broke:
		break_open(ground.whole_hits(origin), ore, ore_count)
	var full := book.add(find) if broke and find != "" else ""
	var gold := book.more(Book.GOLD, events.gold_per_block()) if broke else 0
	if gold > 0:
		earn(Bag.GOLD, gold)
	if pickaxe.shows_veins() and not ore.is_empty():
		sight.light_vein(origin)
	return {"cell": cell, "origin": origin, "damage": damage, "broke": broke, "ore": ore, "ore_count": ore_count,
		"find": find, "full": full, "gold": gold}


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


## Damage of one hit.
func power() -> int:
	return pickaxe.power()


## Metres under the surface.
func depth() -> int:
	return digger.y + 1


func hold_seconds() -> float:
	return float(_content.hold_seconds) / pickaxe.speed() * events.slowness()


func tap_seconds() -> float:
	return float(_content.tap_seconds) / pickaxe.speed() * events.slowness()


func status() -> String:
	if caves.is_inside():
		return "Side cave · %d m" % (caves.row() + 1)
	if boss.is_here():
		return "Boss · %d m" % depth()
	return "%d left · %d m" % [ground.blocks_left(), depth()]


func seconds_to_next() -> float:
	return INF if _is_waiting() else maxf(0.0, minf(events.seconds_to_next(), minf(_opens_in, _loose.seconds_to_next())))


## In the air without digging, you drop to the ground after a moment. See also _is_waiting.
func run(seconds: float) -> void:
	if _is_waiting():
		return
	events.run(seconds, self)
	_rests_for += seconds
	if _rests_for > hold_seconds() * 1.5:
		_fall()
	for column: int in COLUMNS:
		if _loose.falls_after(column, seconds):
			_drop_column(column)
	_opens_in -= seconds
	if _opens_in <= Clock.SAME_MOMENT:
		_open_floor()


## In a side cave, while a door stands there, and in a fight with the boss the shaft waits.
func _is_waiting() -> bool:
	return caves.is_inside() or door.is_here() or boss.is_here()


## How far the floor has cracked: 0 for not, up to 1 when it breaks.
func floor_cracks() -> float:
	return 0.0 if _opens_in == INF else clampf(1.0 - _opens_in / float(_content.collapse_seconds), 0.0, 1.0)


## The lowest block of this column with nothing under it, or MineGround.NONE.
func hanging(column: int) -> int:
	return ground.hanging(column)


## The block that comes after this one by itself, because dirt falls. See MineWays.
func next_after(cell: Vector2i) -> Vector2i:
	return _ways.next_after(cell, digger) if is_loose(cell.x) else NOWHERE


func is_loose(column: int) -> bool:
	return _loose.has(column)


func to_data() -> Dictionary:
	return {"digger": [digger.x, digger.y], "room": ground.room, "broken": broken,
		"pickaxe": pickaxe.to_data(), "charges": charges.to_data(),
		"caves": caves.to_data(), "events": events.to_data(), "door": door.to_data(), "added": ground.added_to_data(), "seed": _seed, "rows": ground.to_data()}


func from_data(data: Dictionary) -> void:
	broken = int(data.get("broken", 0))
	# Before there were parts, only the sharpness was saved.
	pickaxe.from_data(data.get("pickaxe", {"sharpened": data.get("sharpened", 0)}))
	charges.from_data(int(data.get("charges", 0)))
	caves.from_data(data.get("caves", {}))
	events.from_data(data.get("events", {}))
	door.from_data(int(data.get("door", MineDoor.NO_ROOM)))
	sight.forget()
	if data.has("seed"):
		set_seed(int(data.seed))
	if data.has("room"):
		ground.go_to_room(int(data.room))
		ground.added_from_data(data.get("added", []))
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
	check_cleared()


## For the test menu: goes some rooms down at once.
func skip_rooms(count: int) -> void:
	ground.go_to_room(ground.room + count)
	digger = Vector2i(START.x, ground.top() - 1)
	_opens_in = INF
	_loose.clear()


## Starts what comes after the last block. Also call this when a door or the boss is gone.
func check_cleared() -> void:
	events.check()
	if _opens_in == INF and ground.blocks_left() == 0 and not door.is_here():
		_opens_in = float(_content.collapse_seconds)
		floor_cracked.emit()


func _open_floor() -> void:
	var row := ground.floor_row()
	sight.forget()
	var block_experience := _experience_for(ground.toughness(row))
	_opens_in = INF
	ground.go_to_room(ground.room + 1)
	if events.is_on(MineEvents.DARK):
		events.add_dark_ores()
	_fall()
	floor_opened.emit(row)
	_learn(int(_content.clear_bonus) * block_experience)


## Counts a broken block, and gives you what was in it and the experience.
func break_open(tough: int, ore: String, ore_count: int) -> void:
	broken += 1
	if not ore.is_empty():
		earn(ore, book.more(Book.ORE, ore_count))
	_learn(_experience_for(tough))


func _learn(experience: int) -> void:
	skills.add(SKILL, book.more(Book.EXPERIENCE, experience))


func _experience_for(tough: int) -> int:
	return int(_content.experience) + tough - int(_content.hits)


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
