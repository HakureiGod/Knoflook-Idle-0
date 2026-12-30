extends MineCase
## The blocks, the ores and the rooms of the mine.


func test_a_block_takes_three_hits() -> void:
	var mine := _mine()
	var block := Vector2i(2, 0)
	check_equal(mine.ground.stage(block), 0, "whole")
	check(not mine.dig(block).broke, "1 hit")
	check(not mine.dig(block).broke, "2 hits")
	check(mine.dig(block).broke, "3 hits")
	check(mine.is_open_cell(block), "it is gone")
	check(mine.dig(block).is_empty(), "nothing left to dig")


func test_you_fall_into_the_hole() -> void:
	var mine := _mine()
	_break(mine, Vector2i(2, 0))
	check_equal(mine.digger, Vector2i(2, 0), "one down")
	check_equal(mine.status(), "59 left · 1 m", "depth")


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


func test_deeper_is_tougher_and_gives_more() -> void:
	var mine := _mine()
	check_equal(mine.ground.toughness(0), 3, "at the top")
	check(mine.ground.toughness(99) > mine.ground.toughness(0), "deep down")
	mine.skip_rooms(17)
	var before := mine.skills.experience("mining")
	_break(mine, mine.digger + Vector2i.DOWN)
	check(mine.skills.experience("mining") - before > 1, "more experience")


func test_the_floor_opens_when_all_is_cleared() -> void:
	var mine := _mine()
	mine.gear.add(MineForge.ANVIL)
	mine.crew.add(Crew.make(1, 4)[0])  # so no cave with trapped Workers
	mine.gear.add(MineDrill.GEAR)
	var opened: Array[int] = []
	mine.floor_opened.connect(func(row: int) -> void: opened.append(row))
	_shaft(mine, 10)
	check(not mine.can_dig(Vector2i(2, 10)), "you can't dig the floor")
	check_equal(mine.ground.blocks_left(), 50, "one column is gone")
	check(_clear_room(mine), "a room can always be cleared")
	check_equal(opened.size(), 0, "the floor cracks first")
	var before := mine.skills.experience("mining")
	mine.run(1.0)
	check_equal(opened, [10] as Array[int], "then it opens, once")
	check(mine.skills.experience("mining") > before, "a bonus")
	check_equal(mine.digger.y, 10, "you are on the dirt of the next room")
	check_equal(mine.ground.blocks_left(), ROOM, "a full room")
	_get_ready(mine)
	for room: int in 12:
		check(_clear_room(mine), "room %d" % room)
		if mine.boss.is_here():
			mine.boss.state = MineBoss.State.WON
			mine.gate.win(60.0)
			mine.boss.leave()
		mine.run(3.1)
	check_equal(mine.ground.room, 15, "and so on, 2 more behind the gate")


func test_saves() -> void:
	var mine := _mine()
	mine.skip_rooms(2)
	_shaft(mine, 4)
	mine.dig(mine.digger + Vector2i.DOWN)
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.digger, mine.digger, "where you are")
	check_equal(loaded.ground.hits_left(Vector2i(2, 26)), mine.ground.toughness(26) - 1, "a half-dug block")
	check_equal(loaded.ground.blocks_left(), 56, "what is left")
	_break(mine, Vector2i(3, 25))
	mine.run(1.0)
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.ground.origin(Vector2i(3, 25)), Vector2i(3, 24), "what fell")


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
	check_equal(mine.depth(), 11, "about as deep")
	check_equal(mine.ground.blocks_left(), ROOM, "in a fresh room")


## Rooms had 5 rows before 0.3.6. Everything you own stays, and you are about as deep in a fresh room.
func test_a_save_with_shorter_rooms() -> void:
	for old: Array in [[0, 0], [1, 1], [7, 4], [15, 7], [16, 8], [17, 9], [20, 11], [40, 21], [41, 22]]:
		var mine := _mine(5)
		mine.bag.add(Bag.GOLD, 70)
		mine.pickaxe.sharpened = 6
		mine.gate.has_handle = true
		var data := mine.to_data()
		data.erase("room_rows")
		data.merge({"room": old[0], "digger": [3, old[0] * 6 + 2], "rows": {str(old[0] * 6): [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
			"door": {"room": 1, "asked": old[1]}, "things": {"magnet": old[1], "waits": -1}}, true)
		var loaded := _mine()
		loaded.from_data(JSON.parse_string(JSON.stringify(data)))
		check_equal(loaded.ground.room, old[1], "from room %d" % old[0])
		check(loaded.ground.blocks_left() == ROOM and loaded.digger.y == loaded.ground.top() - 1, "a fresh room")
		check(loaded.pickaxe.sharpened == 6 and loaded.gate.has_handle, "what you have stays")
		check(loaded.door._asked_room == MineDoor.NO_ROOM and loaded.things.ore_times() == 1, "nothing of the old room")
		var again := _mine()
		_break(loaded, loaded.digger + Vector2i.DOWN)
		again.from_data(JSON.parse_string(JSON.stringify(loaded.to_data())))
		check_equal(again.ground.blocks_left(), ROOM - 1, "only once")


func test_a_cave_in_a_save_with_shorter_rooms() -> void:
	var mine := _mine(5)
	mine.skip_rooms(1)
	mine.caves.ask_here()
	mine.charges.fill_all()
	mine.strike(Vector2i(mine.caves.crack().side, 0), Vector2i(2, mine.caves.crack().row))
	check(mine.caves.is_inside(), "in a cave")
	var data := mine.to_data()
	data.erase("room_rows")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(data)))
	check(not loaded.caves.is_inside(), "back in the shaft")
	check_equal(loaded.arm.to_data().caves, 1, "that cave comes later")


func test_ores_lie_in_veins() -> void:
	var ores := MineOres.new(77, 10)
	var again := MineOres.new(77, 10)
	var count: Dictionary = {}
	for row: int in 11 * 300:
		for column: int in MineGround.COLUMNS:
			var cell := Vector2i(column, row)
			var ore := ores.ore_at(cell)
			check(again.ore_at(cell) == ore, "the same seed gives the same mine")
			if ore.is_empty():
				continue
			count[ore] = count.get(ore, 0) + 1
			check(row % 11 != 10, "no ore in a stone floor")
			var has_friend := MineOres.SIDES.any(func(side: Vector2i) -> bool: return ores.ore_at(cell + side) == ore)
			check(has_friend or AreaList.content("mine").ores[ore].sound == "gem", "%s at %s is alone" % [ore, cell])
	var all := 0
	for ore: String in count:
		all += count[ore]
	print("  ores per room: %.1f  %s" % [all / 300.0, count])
	check(all > 300 * 10 and all < 300 * 24, "between 10 and 24 per room")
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


func test_saves_the_same_ores() -> void:
	var mine := _mine(123)
	mine.bag.add(Bag.GOLD, 20)
	MineBench.sharpen(mine)
	mine.dig(Vector2i(4, 0))
	var loaded := _mine(9)
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.power(), 2, "the pickaxe")
	for row: int in 30:
		for column: int in MineRules.COLUMNS:
			var cell := Vector2i(column, row)
			check(loaded.ground.ore_at(cell) == mine.ground.ore_at(cell), "the same at %s" % cell)
	loaded.from_data({"digger": [2, 7], "room": 1, "broken": 40, "rows": {"6": [1, 0, 0, 3, 3, 3, 0, 0, 0, 0, 0, 0]}})
	check_equal(loaded.ground.blocks_left(), ROOM, "a save from before ores gets a fresh room")


func test_every_picture_exists() -> void:
	var mine := _mine()
	var wall := MineWall.new(mine)
	var luck := RandomNumberGenerator.new()
	luck.seed = 2
	for hit: int in 1200:
		var block := _any_block(mine, luck)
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


func test_you_see_ore_once_a_side_is_open() -> void:
	var mine := _mine(5)
	check_equal(mine.ground.ore_at(Vector2i(2, 1)), "copper_ore", "the first vein")
	check(not mine.sight.uncovered().has(Vector2i(2, 1)), "you don't see it yet")
	_break(mine, Vector2i(2, 0))
	check_equal(mine.sight.uncovered().get(Vector2i(2, 1)), "copper_ore", "now you do")
