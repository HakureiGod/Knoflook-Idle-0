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
var gate: MineGate
## The second one, at 250 m.
var deep_gate: MineDeepGate
var wall_boss: MineWallBoss
var arm: MineArm
var helper: MineHelper
var night: MineNight
var forge: MineForge
var things: MineThings
var drill: MineDrill
var slimes: MineSlimes
## The column you dug in last.
var last_column := START.x

## You are told what happened while you were away, and nothing goes on until you know.
var is_paused := false

var _content: Dictionary = AreaList.content("mine")
## Decides what lies where. 0 is a mine without ores.
var seed_number := 0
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
	gate = MineGate.new(self)
	deep_gate = MineDeepGate.new(self)
	wall_boss = MineWallBoss.new(self)
	arm = MineArm.new(self)
	helper = MineHelper.new(self)
	night = MineNight.new(self)
	forge = MineForge.new(self)
	things = MineThings.new(self)
	drill = MineDrill.new(self)
	slimes = MineSlimes.new(self)
	_loose = MineLoose.new(ground)
	set_seed(randi_range(1, 2_000_000_000))


func set_up() -> void:
	pickaxe.gear = gear
	gear.changed.connect(pickaxe.changed.emit)


func set_seed(number: int) -> void:
	seed_number = number
	ground.ores = make_ores(0)
	caves.set_seed(number)
	finds.set_seed(number)
	events.set_seed(number)
	door.set_seed(number)


## The ores of this mine, or others when you give another number.
func make_ores(other: int) -> MineOres:
	return MineOres.new(0 if seed_number == 0 else seed_number + other, int(_content.room_rows))


func is_open_cell(cell: Vector2i) -> bool:
	return ground.is_open(cell)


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
	var lit := events.trail.next(can_dig)  # glow worms show the way
	if lit != NOWHERE:
		return lit
	var following := next_after(block)
	if following != NOWHERE:
		return following
	return _ways.go_on(block, digger, pickaxe.digs_from_top(), [helper.own_column(), drill.own_column()], next_after)


func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return _ways.path(from, to)


## Goes to the block and hits it once. Returns {cell, damage, broke, ore, extra}, or {} if it
## can't be dug. extra: the hits your pickaxe's parts added, each with from: where it came from.
func dig(block: Vector2i) -> Dictionary:
	if not can_dig(block) or arm.rests():
		return {}
	move_to(stand_for(block))
	last_column = block.x
	if not arm.is_on:
		charges.fill(book.more(Book.POWER, 1))
	var extra := pickaxe.extra_hits(ground, block, _luck)
	var result := hit(block, power_on(block))
	result.extra = [] as Array[Dictionary]
	var dug: Array[int] = [block.x]  # the columns you broke something in
	var any_broke: bool = result.broke
	for hit: Dictionary in extra:
		if arm.rests():
			break
		var done := hit(hit.cell, hit.damage)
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
	return Vector2i(cell.x, caves.crack().row) if caves.is_aimed(way) else charges.aim(way, cell)


## A power move, with one of your charges. See MinePower.
func strike(way: Vector2i, cell: Vector2i) -> Dictionary:
	return MinePower.strike(self, way, cell)


## Where a power move leaves you, before you fall. A dash takes you to the end of its row.
func move_through(way: Vector2i, row: int) -> Vector2i:
	if way.y == 0:
		digger = _ways.end_of_row(way.x, row, digger)
	_rests_for = 0.0
	var stop := digger
	_fall()
	return stop


func let_loose(dug: Array[int]) -> void:
	_find_loose(dug)
	_loose.hurry(digger.x)


## bonus: {gold, experience}, or {}.
func give(bonus: Dictionary) -> void:
	if not bonus.is_empty():
		earn(Bag.GOLD, book.more(Book.GOLD, int(bonus.gold)))
		_learn(int(bonus.experience))


func find_at(cell: Vector2i) -> String:
	return finds.find_at(cell, book)


## ore_count: how many you get when there is an ore in it.
func hit(cell: Vector2i, damage: int, ore_count := 1, is_yours := true) -> Dictionary:
	var origin := ground.origin(cell)
	var ore := ground.ore_at(cell)
	var find := find_at(cell)
	ground.take_hits(cell, damage)
	var broke := is_open_cell(cell)
	ore_count *= ground.ore_times(origin.y) * things.ore_times()
	if broke:
		break_open(ground.whole_hits(origin), ore, ore_count, is_yours)
	var full := book.add(find) if broke and find != "" else ""
	var gold := book.more(Book.GOLD, events.gold_per_block()) if broke else 0
	if gold > 0:
		earn(Bag.GOLD, gold)
	if broke:
		slimes.may_come(cell.x)
	if pickaxe.shows_veins() and not ore.is_empty():
		sight.light_vein(origin)
	return {"cell": cell, "origin": origin, "damage": damage, "broke": broke, "ore": ore, "ore_count": ore_count,
		"find": find, "full": full, "gold": gold}


## A hit of your Worker, on top of a column. You get all of the ore, and half of the experience.
func help(cell: Vector2i, damage: int, ore_count: int) -> Dictionary:
	var result := hit(cell, damage, ore_count, false)
	result.experience = experience_for(ground.whole_hits(result.origin))
	if result.broke:
		if digger.x == cell.x:
			_fall()
		_find_loose()
		check_cleared()
	return result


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


## Damage of one hit with a pickaxe on this block. Iron is too hard for the first metals.
func power_on(cell: Vector2i) -> int:
	return maxi(mini(1, power()), roundi(power() / pickaxe.hardness(ground.ore_at(cell))))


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
	if is_fighting():
		return "Boss · %d m" % depth()
	return "%d left · %d m" % [ground.blocks_left(), depth()]


func seconds_to_next() -> float:
	if night.is_on:
		return night.seconds_to_next()
	return INF if is_waiting() or is_paused else maxf(0.0, minf(minf(minf(events.seconds_to_next(), slimes.seconds_to_next()), minf(helper.seconds_to_next(), drill.seconds_to_next())), minf(_opens_in, _loose.seconds_to_next())))


## In the air without digging, you drop to the ground after a moment. See also is_waiting.
func run(seconds: float) -> void:
	if night.is_on:
		night.run(seconds)
		return
	if is_waiting() or is_paused:
		return
	events.run(seconds, self)
	_rests_for += seconds
	if _rests_for > hold_seconds() * 1.5:
		_fall()
	for column: int in COLUMNS:
		if _loose.falls_after(column, seconds):
			_drop_column(column)
	helper.run(seconds)
	drill.run(seconds)
	slimes.run(seconds)
	_opens_in -= seconds
	if _opens_in <= Clock.SAME_MOMENT:
		_open_floor()


## The gate of the layer you are in.
func gate_here() -> MineGate:
	return deep_gate if ground.room > gate.room() else gate


## In a side cave, while a door stands there, and in a fight with the boss the shaft waits.
func is_waiting() -> bool:
	return caves.is_inside() or door.is_here() or is_fighting()


## With one of the bosses.
func is_fighting() -> bool:
	return boss.is_here() or wall_boss.is_here()


## How far the floor has cracked: 0 for not, up to 1 when it breaks.
func floor_cracks() -> float:
	return 0.0 if _opens_in == INF or gate_here().fills_up() else clampf(1.0 - _opens_in / gate_here().opens_after(), 0.0, 1.0)


## The lowest block of this column with nothing under it, or MineGround.NONE.
func hanging(column: int) -> int:
	return ground.hanging(column)


## The block that comes after this one by itself, because dirt falls. See MineWays.
func next_after(cell: Vector2i) -> Vector2i:
	return _ways.next_after(cell, digger) if is_loose(cell.x) else NOWHERE


func is_loose(column: int) -> bool:
	return _loose.has(column)


## While the game is closed, see MineNight.
func start_counting(seconds := 0.0) -> void:
	super()
	helper.is_on = false
	drill.is_on = false
	night.start(seconds)


func stop_counting() -> Dictionary:
	return night.stop()


func to_data() -> Dictionary:
	return MineSave.to_data(self)


func from_data(data: Dictionary) -> void:
	MineSave.from_data(self, data)


## You are suddenly somewhere else, and nothing breaks or falls there yet.
func arrive(cell: Vector2i) -> void:
	digger = cell
	_opens_in = INF
	sight.forget()
	slimes.clear()
	_loose.clear()
	_fall()
	_find_loose()


## For the test menu: goes some rooms down at once.
func skip_rooms(count: int) -> void:
	ground.go_to_room(mini(ground.room + count, deep_gate.room()))
	arrive(Vector2i(START.x, ground.top() - 1))


## Starts what comes after the last block. Also call this when a door or the boss is gone.
func check_cleared() -> void:
	events.check(arm.is_on)
	if ground.blocks_left() == 0:
		events.room_is_empty(self)
	if caves.holds_floor():
		caves.hold(charges)
	elif _opens_in == INF and ground.blocks_left() == 0 and not is_waiting():
		if gate_here().knock():
			return
		_opens_in = gate_here().opens_after()
		if not gate_here().fills_up():
			floor_cracked.emit()


func _open_floor() -> void:
	var row := ground.floor_row()
	sight.forget()
	var block_experience := experience_for(ground.toughness(row))
	_opens_in = INF
	if gate_here().fills_up():
		gate_here().refill()
		return
	gate_here().go_down()
	arm.enter_room()
	if events.is_on(MineEvents.DARK):
		events.add_dark_ores()
	_fall()
	floor_opened.emit(row)
	_learn(int(_content.clear_bonus) * block_experience)


## Counts a broken block, and gives you what was in it and the experience.
func break_open(tough: int, ore: String, ore_count: int, is_yours := true) -> void:
	broken += 1
	if not ore.is_empty():
		earn(ore, book.more(Book.ORE, ore_count))
	_learn(experience_for(tough) if is_yours else helper.half(experience_for(tough)))


func _learn(experience: int) -> void:
	skills.add(SKILL, book.more(Book.EXPERIENCE, experience))


func experience_for(tough: int) -> int:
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
