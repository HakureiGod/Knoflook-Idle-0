extends TestCase
## The rules of digging, and the pictures that belong to them.


var _hits_done := 0


func test_a_block_takes_three_hits() -> void:
	var mine := _mine()
	var block := Vector2i(2, 0)
	check_equal(mine.stage(block), 0, "whole")
	check(not mine.dig(block).broke, "1 hit")
	check(not mine.dig(block).broke, "2 hits")
	check(mine.dig(block).broke, "3 hits")
	check(mine.is_open_cell(block), "it is gone")
	check(mine.dig(block).is_empty(), "nothing left to dig")


func test_you_fall_into_the_hole() -> void:
	var mine := _mine()
	_break(mine, Vector2i(2, 0))
	check_equal(mine.digger, Vector2i(2, 0), "one down")
	check_equal(mine.status(), "29 left · 1 m", "depth")


func test_only_blocks_you_can_reach() -> void:
	var mine := _mine()
	check(not mine.can_dig(Vector2i(2, 1)), "buried")
	check(not mine.can_dig(Vector2i(6, 0)), "the rock at the side")
	check(not mine.can_dig(Vector2i(2, -1)), "air")
	_break(mine, Vector2i(2, 0))
	_break(mine, Vector2i(2, 1))
	check(mine.can_dig(Vector2i(3, 1)), "sideways")
	_break(mine, Vector2i(3, 1))
	check(mine.can_dig(Vector2i(3, 0)), "from below")


func test_touching_nearby_helps() -> void:
	var mine := _mine()
	check_equal(mine.meant_by(Vector2i(2, -1)), Vector2i(2, 0), "touching yourself digs down")
	check_equal(mine.meant_by(Vector2i(4, 1)), Vector2i(4, 0), "a buried block means the one above it")
	check_equal(mine.meant_by(Vector2i(4, 30)), MineRules.NOWHERE, "far away is nothing")


func test_deeper_is_tougher_and_gives_more() -> void:
	var mine := _mine()
	check_equal(mine.ground.toughness(0), 3, "at the top")
	check(mine.ground.toughness(99) > mine.ground.toughness(0), "deep down")
	mine.skip_rooms(17)
	var before := mine.skills.experience("mining")
	_break(mine, mine.digger + Vector2i.DOWN)
	check(mine.skills.experience("mining") - before > 1, "more experience")


func test_you_can_climb_back_and_drop_again() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check(mine.path(mine.digger, Vector2i(2, 0)).size() == 4, "the way up")
	_break(mine, Vector2i(3, 2))
	check_equal(mine.digger, Vector2i(2, 4), "back on the ground after the hit")
	mine.move_to(Vector2i(2, 2))
	mine.run(5.0)
	check_equal(mine.digger, Vector2i(2, 4), "also when you don't hit")


func test_you_move_like_a_person() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	var bottom := mine.digger
	var kinds := func(to: Vector2i) -> Array:
		return MineMoves.plan(mine.digger, mine.path(mine.digger, to), mine.has_floor).map(
			func(move: Dictionary) -> int: return move.kind)
	check_equal(kinds.call(Vector2i(3, -1)), [MineMoves.Kind.LEAP], "out of the shaft in one leap")
	check_equal(kinds.call(Vector2i(2, 1)), [MineMoves.Kind.REACH], "a jump to hit a high block")
	check_equal(kinds.call(Vector2i(5, -1)), [MineMoves.Kind.LEAP, MineMoves.Kind.HOP, MineMoves.Kind.HOP], "then hops")
	mine.digger = Vector2i(1, -1)
	check_equal(kinds.call(bottom), [MineMoves.Kind.HOP, MineMoves.Kind.FALL], "over the edge and down")
	check_equal(kinds.call(Vector2i(3, -1)), [MineMoves.Kind.HOP], "one hop over the shaft")
	# Two columns gone: walk along the ground first, then leap.
	for row: int in 5:
		mine.ground.take_hits(Vector2i(3, row), 99)
	mine.digger = bottom
	check_equal(kinds.call(Vector2i(4, -1)), [MineMoves.Kind.HOP, MineMoves.Kind.LEAP], "over the ground first")
	for kind: int in MineMoves.Kind.values():
		for ends: Array in [[0.0, Vector2(80, 160)], [1.0, Vector2(112, 0)]]:
			var at := MineMoves.feet(kind, Vector2(80, 160), Vector2(112, 0), ends[0])
			check(at.distance_to(ends[1]) < 0.1, "move %d starts and ends in the right place" % kind)


func test_dirt_without_support_falls() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	var falls: Array[Dictionary] = []
	mine.fell.connect(func(fall: Dictionary) -> void: falls.append(fall))
	_break(mine, Vector2i(3, 4))
	check(mine.is_loose(3), "it trembles first")
	check(mine.ground.is_open(Vector2i(3, 4)), "and doesn't fall yet")
	mine.run(1.0)
	check_equal(falls.size(), 1, "one fall")
	check_equal(falls[0].rows, [4, 3, 2, 1] as Array[int], "the whole column, the lowest first")
	check(mine.ground.is_open(Vector2i(3, 0)), "the top is open now")
	check_equal(mine.ground.hits_left(Vector2i(3, 4)), 2, "one hit is done")
	check_equal(mine.ground.origin(Vector2i(3, 4)), Vector2i(3, 3), "it remembers where it was")
	check_equal(mine.digger, Vector2i(2, 4), "you were beside it")


func test_you_pop_out_on_top() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	_break(mine, Vector2i(3, 4))
	mine.move_to(Vector2i(3, 4))
	var before := mine.broken
	mine.run(0.7)
	check_equal(mine.digger, Vector2i(3, 4), "over your head it waits longer")
	mine.run(0.2)
	check_equal(mine.digger, Vector2i(3, 0), "on top of what fell")
	check(mine.ground.is_solid(Vector2i(3, 1)) and mine.ground.is_solid(Vector2i(3, 4)), "all of it came down")
	check_equal(mine.broken, before, "nothing breaks for free")
	check_equal(mine.path(mine.digger, Vector2i(5, -1)).is_empty(), false, "never walled in")


func test_a_column_beside_you_falls_quickly() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	_break(mine, Vector2i(3, 4))
	check_equal(mine.next_after(Vector2i(3, 4)), Vector2i(3, 4), "you wait for the next one")
	mine.run(0.11)
	check(mine.can_dig(Vector2i(3, 4)), "it is there at once when you dig it yourself")
	check_equal(mine.digger, Vector2i(2, 4), "you stay where you are")
	_break(mine, Vector2i(3, 4))
	mine.move_to(Vector2i(3, 4))
	mine.move_to(Vector2i(2, 4))
	mine.run(0.26)
	check(mine.ground.is_solid(Vector2i(3, 4)), "stepping out lets it fall")


func test_next_after() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check_equal(mine.next_after(Vector2i(2, 4)), MineRules.NOWHERE, "nothing falls here")
	mine.ground._touch(1)[2] = 3
	mine.ground._touch(2)[2] = 3
	mine._find_loose()
	check_equal(mine.next_after(Vector2i(2, 3)), Vector2i(2, 2), "you go on up")


func test_you_stay_out_from_under_dirt() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	for row: int in 5:
		mine.ground._touch(row)[4] = 0 if row > 1 else 3
	mine.digger = Vector2i(0, -1)
	check_equal(mine.stand_for(Vector2i(3, 4)), Vector2i(2, 4), "in the open shaft, not under column 4")


func test_breaking_out() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	for row: int in 5:
		mine.ground._rows[row][2] = 3 if row in [1, 2, 3] else 0
	check_equal(mine.meant_by(Vector2i(4, 0)), Vector2i(2, 3), "first straight up")
	mine.ground._touch(3)[2] = 0
	check_equal(mine.meant_by(Vector2i(4, 0)), Vector2i(2, 2), "also when it is higher")
	mine = _mine()
	check(mine.meant_by(Vector2i(5, 4)) != MineRules.NOWHERE, "a block deep in the dirt brings you close")


func test_a_long_random_dig_never_gets_stuck() -> void:
	var mine := _mine()
	var luck := RandomNumberGenerator.new()
	luck.seed = 9
	var wrong := 0
	for hit: int in 3000:
		var touched := Vector2i(luck.randi_range(0, 5), mine.digger.y + luck.randi_range(-3, 2))
		var block := mine.meant_by(touched)
		if block != MineRules.NOWHERE:
			mine.dig(block)
		mine.run(0.2)
		if not mine.is_open_cell(mine.digger):
			wrong += 1
	check_equal(wrong, 0, "you are never inside dirt")
	mine.run(1.0)
	for step: int in 50:
		mine.run(1.0)
	for column: int in MineRules.COLUMNS:
		check_equal(mine.hanging(column), MineGround.NONE, "nothing hangs in column %d" % column)


func test_the_floor_opens_when_all_is_cleared() -> void:
	var mine := _mine()
	var opened: Array[int] = []
	mine.floor_opened.connect(func(row: int) -> void: opened.append(row))
	_shaft(mine, 5)
	check(not mine.can_dig(Vector2i(2, 5)), "you can't dig the floor")
	check_equal(mine.ground.blocks_left(), 25, "one column is gone")
	check(_clear_room(mine), "a room can always be cleared")
	check_equal(opened.size(), 0, "the floor cracks first")
	var before := mine.skills.experience("mining")
	mine.run(1.0)
	check_equal(opened, [5] as Array[int], "then it opens, once")
	check(mine.skills.experience("mining") > before, "a bonus")
	check_equal(mine.digger.y, 5, "you are on the dirt of the next room")
	check_equal(mine.ground.blocks_left(), 30, "a full room")
	for room: int in 20:
		check(_clear_room(mine), "room %d" % room)
		mine.run(1.0)
	check_equal(mine.ground.room, 21, "and so on")


func test_saves() -> void:
	var mine := _mine()
	mine.skip_rooms(2)
	_shaft(mine, 4)
	mine.dig(mine.digger + Vector2i.DOWN)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.digger, mine.digger, "where you are")
	check_equal(loaded.ground.hits_left(Vector2i(2, 16)), 2, "a half-dug block")
	check_equal(loaded.ground.blocks_left(), 26, "what is left")
	_break(mine, Vector2i(3, 15))
	mine.run(1.0)
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.ground.origin(Vector2i(3, 15)), Vector2i(3, 14), "what fell")


func test_a_cleared_room_opens_after_loading() -> void:
	var mine := _mine()
	_clear_room(mine)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	loaded.run(1.0)
	check_equal(loaded.ground.room, 1, "the next room")


func test_a_save_from_before_rooms() -> void:
	var mine := _mine()
	mine.from_data({"digger": [2, 20], "deepest": 20, "broken": 21, "rows": {"20": [3, 3, 0, 3, 3, 3]}})
	check_equal(mine.depth(), 18, "about as deep")
	check_equal(mine.ground.blocks_left(), 30, "in a fresh room")


func test_ores_lie_in_veins() -> void:
	var ores := MineOres.new(77, 5)
	var again := MineOres.new(77, 5)
	var count: Dictionary = {}
	for row: int in 6 * 300:
		for column: int in MineGround.COLUMNS:
			var cell := Vector2i(column, row)
			var ore := ores.ore_at(cell)
			check(again.ore_at(cell) == ore, "the same seed gives the same mine")
			if ore.is_empty():
				continue
			count[ore] = count.get(ore, 0) + 1
			check(row % 6 != 5, "no ore in a stone floor")
			var has_friend := MineOres.SIDES.any(func(side: Vector2i) -> bool: return ores.ore_at(cell + side) == ore)
			check(has_friend or ore in ["amethyst", "topaz"], "%s at %s is alone" % [ore, cell])
	var all := 0
	for ore: String in count:
		all += count[ore]
	print("  ores per room: %.1f  %s" % [all / 300.0, count])
	check(all > 300 * 5 and all < 300 * 12, "between 5 and 12 per room")
	check(count.amethyst > 10 and count.topaz > 10 and count.amethyst < count.coal / 5, "gems are rare")


func test_the_first_find_is_close() -> void:
	for number: int in range(1, 40):
		var mine := _mine(number)
		_shaft(mine, 2)
		check(mine.bag.amount("copper_ore") >= 1, "copper in the second block of mine %d" % number)


func test_ores_are_tougher_and_go_into_your_bag() -> void:
	var mine := _mine(5)
	_break(mine, Vector2i(2, 0))
	check_equal(mine.ground.hits_left(Vector2i(2, 1)), 5, "2 more than dirt")
	check_equal(mine.dig(Vector2i(2, 1)).ore, "copper_ore", "you hear what it is")
	check_equal(mine.bag.amount("copper_ore"), 0, "not yet")
	var before := mine.skills.experience("mining")
	_break(mine, Vector2i(2, 1))
	check_equal(mine.bag.amount("copper_ore"), 1, "one ore")
	check_equal(mine.skills.experience("mining") - before, 3, "more experience")


func test_no_ore_gets_lost() -> void:
	var mine := _mine(11)
	for room: int in 6:
		var hidden := 0
		for row: int in range(mine.ground.top(), mine.ground.floor_row()):
			for column: int in MineRules.COLUMNS:
				hidden += 0 if mine.ground.ore_at(Vector2i(column, row)).is_empty() else 1
		var had := _ore_count(mine)
		check(_clear_room(mine), "room %d is cleared" % room)
		check_equal(_ore_count(mine) - had, hidden, "all ores of room %d, also after falling" % room)
		mine.run(1.0)


func test_a_sharper_pickaxe() -> void:
	var mine := _mine()
	check(not mine.sharpen(), "no gold")
	mine.bag.add(Bag.GOLD, 70)
	check(mine.sharpen() and mine.sharpen(), "two times")
	check_equal(mine.bag.amount(Bag.GOLD), 6, "20 and 44 gold")
	check_equal(mine.power(), 3, "damage")
	check(mine.dig(Vector2i(2, 0)).broke, "dirt breaks at once")


func test_saves_the_same_ores() -> void:
	var mine := _mine(123)
	mine.bag.add(Bag.GOLD, 20)
	mine.sharpen()
	mine.dig(Vector2i(4, 0))
	var loaded := _mine(9)
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.power(), 2, "the pickaxe")
	for row: int in 30:
		for column: int in MineRules.COLUMNS:
			var cell := Vector2i(column, row)
			check(loaded.ground.ore_at(cell) == mine.ground.ore_at(cell), "the same at %s" % cell)
	loaded.from_data({"digger": [2, 7], "room": 1, "broken": 40, "rows": {"6": [1, 0, 0, 3, 3, 3, 0, 0, 0, 0, 0, 0]}})
	check_equal(loaded.ground.blocks_left(), 30, "a save from before ores gets a fresh room")


func test_making_parts() -> void:
	var mine := _mine()
	check(not mine.make_part("hammer"), "nothing to make it from")
	mine.bag.add("stone", 8)
	mine.bag.add("copper_ore", 5)
	mine.bag.add(Bag.GOLD, 40)
	check(mine.make_part("hammer"), "made")
	check_equal(mine.bag.amount("copper_ore"), 1, "it cost 4 copper")
	check(not mine.can_make("hammer"), "only once")
	check_equal(mine.pickaxe.worn("head"), "hammer", "it is on")
	mine.pickaxe.wear("head", "")
	mine.pickaxe.wear("head", "chisel")
	check_equal(mine.pickaxe.worn("head"), "", "you can't wear what you don't have")
	mine.pickaxe.wear("head", "hammer")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.pickaxe.worn("head"), "hammer", "saved")
	loaded.from_data({"digger": [2, -1], "room": 0, "seed": 4, "sharpened": 3, "rows": {}})
	check_equal(loaded.power(), 4, "a save from before there were parts")


func test_hammer_and_chisel() -> void:
	var mine := _with_parts(["hammer"], 3)  # 4 damage, 2 around it
	mine.dig(Vector2i(2, 0))
	for cell: Vector2i in [Vector2i(1, 0), Vector2i(3, 0), Vector2i(2, 1)]:
		check_equal(mine.ground.hits_left(cell), 1, "around it: %s" % cell)
	check_equal(mine.ground.hits_left(Vector2i(4, 0)), 3, "not further")
	mine = _with_parts(["chisel"], 3)
	mine.dig(Vector2i(2, 0))
	for row: int in range(1, 5):
		check_equal(mine.ground.hits_left(Vector2i(2, row)), 1, "under it, row %d" % row)
	check(mine.ground.is_solid(Vector2i(2, 5)), "the stone floor holds")
	check_equal(mine.ground.hits_left(Vector2i(1, 0)), 3, "not beside it")


func test_handles() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	check(mine.stand_for(Vector2i(3, 2)) != mine.digger, "too high for the old handle")
	mine.pickaxe.make("long")
	check_equal(mine.stand_for(Vector2i(3, 2)), mine.digger, "the long one reaches it from the ground")
	check(mine.stand_for(Vector2i(3, 1)) != mine.digger, "but not 3 up")
	var steady := mine.hold_seconds()
	mine.pickaxe.make("light")
	check(is_equal_approx(mine.hold_seconds() * 1.35, steady), "the light one is faster")
	check_equal(mine.pickaxe.reach(), 1, "and shorter")


func test_gems() -> void:
	var mine := _mine(5)
	mine.pickaxe.make("amethyst")
	_break(mine, Vector2i(2, 0))
	check(mine.lit_blocks().is_empty(), "dirt lights nothing up")
	mine.dig(Vector2i(2, 1))
	var lit := mine.lit_blocks()
	check(lit.size() >= 2 and lit.values().all(func(ore: String) -> bool: return ore == "copper_ore"), "the vein")
	mine = _with_parts(["topaz"], 0)
	var bolts := 0
	for number: int in 400:
		var hits := mine.pickaxe.extra_hits(mine.ground, Vector2i(2, 0), mine._luck)
		check(hits.size() in [0, 3], "3 blocks at once")
		bolts += 1 if hits.size() == 3 else 0
	check(bolts > 35 and bolts < 90, "about 15 in 100, got %d in 400" % bolts)


## The test of this step in the plan: two builds make you dig differently.
func test_builds_differ() -> void:
	var seconds: Dictionary = {}
	for build: Array in [[], ["hammer"], ["chisel"], ["light"], ["topaz"], ["hammer", "light", "topaz"], ["chisel", "light", "topaz"]]:
		for from_top: bool in [false, true]:
			var mine := _with_parts(build, 1)
			var before := _hits_done
			for room: int in 12:
				check(_clear_room(mine, from_top), "%s clears a room" % [build])
				mine.run(1.0)
			seconds[[build, from_top]] = (_hits_done - before) / 12.0 * mine.hold_seconds()
		print("  %-32s %.1f s per room from below, %.1f s from the top" % [
			build, seconds[[build, false]], seconds[[build, true]]])
		var best := minf(seconds[[build, false]], seconds[[build, true]])
		var plain := minf(seconds[[[], false]], seconds[[[], true]])
		check(build.is_empty() or (best < plain * 0.95 and best > plain * 0.25), "%s helps, but not too much" % [build])
	check(seconds[[["chisel"], true]] < seconds[[["chisel"], false]], "the Chisel likes to start at the top")


func test_every_picture_exists() -> void:
	var mine := _mine()
	var wall := MineWall.new(mine)
	var luck := RandomNumberGenerator.new()
	luck.seed = 2
	for hit: int in 1200:
		var block := mine.meant_by(Vector2i(luck.randi_range(0, 5), mine.digger.y + luck.randi_range(-1, 2)))
		if block != MineRules.NOWHERE:
			mine.dig(block)
		mine.run(0.2)
	check(mine.ground.room > 1, "1200 hits go down, got room %d" % mine.ground.room)
	for row: int in range(-1, mine.ground.floor_row() + 14):
		for column: int in MineRules.COLUMNS:
			var picture := wall.picture_at(Vector2i(column, row))
			check(picture.is_empty() or Art.picture(picture) != null, "%s is missing" % picture)
			check(wall.cracks_at(Vector2i(column, row)) <= MineCracks.LINES.size(), "cracks exist")
	wall.free()


func _break(mine: MineRules, block: Vector2i) -> void:
	while mine.can_dig(block):
		mine.dig(block)


## A mine without ores, with these parts, and sharpened this many times.
func _with_parts(parts: Array, sharpened: int) -> MineRules:
	var mine := _mine()
	mine._luck.seed = 7
	mine.pickaxe.sharpened = sharpened
	for part: String in parts:
		mine.pickaxe.make(part)
	return mine


## A narrow shaft down from where you are.
func _shaft(mine: MineRules, rows: int) -> void:
	for row: int in rows:
		_break(mine, mine.digger + Vector2i.DOWN)


## Digs like a player who touches whatever is left. False when that doesn't work out.
func _clear_room(mine: MineRules, from_top := false) -> bool:
	var room := mine.ground.room
	for hit: int in 2000:
		if mine.ground.blocks_left() == 0:
			return true
		var touched := MineRules.NOWHERE
		for row: int in range(mine.ground.top(), mine.ground.floor_row()):
			for column: int in MineRules.COLUMNS:
				if mine.can_dig(Vector2i(column, row)) and (touched == MineRules.NOWHERE or not from_top):
					touched = Vector2i(column, row)
		mine.dig(mine.meant_by(touched))
		_hits_done += 1
		if mine.ground.blocks_left() > 0:
			mine.run(0.2)
		if mine.ground.room != room:
			return false
	return false


func _ore_count(mine: MineRules) -> int:
	var count := 0
	for item: String in mine.bag.items():
		count += mine.bag.amount(item)
	return count


## A mine with this seed. 0 has no ores.
func _mine(number := 0) -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var mine: MineRules = game.area("mine")
	mine.set_seed(number)
	return mine
