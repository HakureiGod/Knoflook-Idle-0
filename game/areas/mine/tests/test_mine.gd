extends TestCase
## The rules of digging, and the pictures that belong to them.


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


func test_you_hop_aside() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	_break(mine, Vector2i(3, 4))
	mine.move_to(Vector2i(3, 4))
	mine.run(1.0)
	check_equal(mine.digger, Vector2i(2, 4), "back in the shaft")
	check(mine.ground.is_solid(Vector2i(3, 4)), "the dirt is where you were")


func test_it_bursts_when_you_cannot_get_away() -> void:
	var mine := _mine()
	# A closed place: you at (3, 4), dirt on both sides, and the shaft filled up.
	_shaft(mine, 5)
	_break(mine, Vector2i(3, 4))
	mine.run(1.0)
	mine.digger = Vector2i(2, 4)
	for row: int in 5:
		mine.ground._rows[row][2] = 3 if row < 3 else 0
	var before := mine.broken
	mine._find_loose()
	mine.run(1.0)
	check_equal(mine.broken, before + 1, "one block broke on your head")
	check_equal(mine.digger, Vector2i(2, 4), "you are fine")
	check(mine.ground.is_open(mine.digger), "and not inside the dirt")
	check(mine.ground.is_solid(Vector2i(2, 3)), "you hold up the rest")
	check(not mine.is_loose(2), "it is still")


func test_fallen_dirt_in_the_way() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	for row: int in 5:
		mine.ground._rows[row][2] = 3 if row in [1, 2, 3] else 0
	check(mine.meant_by(Vector2i(4, 0)) in [Vector2i(2, 3), Vector2i(3, 4)], "you dig from where you are")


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


## A narrow shaft down from where you are.
func _shaft(mine: MineRules, rows: int) -> void:
	for row: int in rows:
		_break(mine, mine.digger + Vector2i.DOWN)


## Digs like a player who touches whatever is left. False when that doesn't work out.
func _clear_room(mine: MineRules) -> bool:
	var room := mine.ground.room
	for hit: int in 2000:
		if mine.ground.blocks_left() == 0:
			return true
		var touched := MineRules.NOWHERE
		for row: int in range(mine.ground.top(), mine.ground.floor_row()):
			for column: int in MineRules.COLUMNS:
				if mine.can_dig(Vector2i(column, row)):
					touched = Vector2i(column, row)
		mine.dig(mine.meant_by(touched))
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
