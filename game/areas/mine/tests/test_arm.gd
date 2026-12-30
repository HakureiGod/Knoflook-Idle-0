extends MineCase
## The Steady arm: digging slowly while nobody touches the screen.


func test_buying_it() -> void:
	var mine := _mine()
	mine.bag.add(Bag.GOLD, 5000)
	check(not mine.arm.is_known() and not mine.arm.improve(), "not at the surface")
	mine.skip_rooms(2)
	check(not mine.arm.is_known(), "not at 23 m")
	mine.skip_rooms(1)
	check(mine.arm.is_known() and mine.arm.is_new(), "from 25 m")
	check(mine.arm.improve(), "level 1")
	check_equal(mine.bag.amount(Bag.GOLD), 4940, "60 gold")
	check(is_equal_approx(mine.arm.hit_seconds(), mine.hold_seconds() * 4.0), "a quarter of the speed")
	for level: int in 4:
		check(mine.arm.improve(), "and on")
	check(mine.arm.is_highest() and not mine.arm.improve(), "five levels")
	check(mine.arm.hit_seconds() > mine.hold_seconds(), "holding stays faster")
	mine.skip_rooms(1)
	check(mine.arm.is_known() and not mine.arm.is_new(), "not new for long")


func test_everything_but_crystals() -> void:
	var mine := _mine(5)
	mine.arm.is_on = true
	check(_clear_room(mine), "a whole room")
	check(_ore_count(mine) > 0 and mine.skills.experience("mining") > 0, "ore and experience")
	check_equal(mine.charges.share(0), 0.0, "no crystals")


func test_the_last_block_is_for_you() -> void:
	for parts: Array in [[], ["hammer", "topaz"], ["chisel"]]:
		for kind: String in ["crack", "door", "boss"]:
			var mine := _mine()
			for part: String in parts:
				mine.pickaxe.make(part)
			mine.pickaxe.sharpened = 9
			match kind:
				"crack": mine.caves.ask_here()
				"door": mine.door.ask_here()
				"boss":
					_get_ready(mine)
					mine.skip_rooms(mine.gate.room())
			mine.arm.is_on = true
			_dig_for(mine, 130.0)
			check_equal(mine.ground.blocks_left(), 1, "%s with %s" % [kind, parts])
			check_equal(mine.arm.waits_for(), kind, "what it waits for")
			mine.arm.is_on = false
			check(_clear_room(mine), "you can go on")


func test_caves_and_doors_come_later() -> void:
	for number: int in [3, 88, 4021]:
		var mine := _mine(number)
		mine.gear.add(MineForge.ANVIL)
		mine.pickaxe.sharpened = 30
		var caves := range(7).filter(mine.caves.is_in_room).size()
		var doors := range(7).filter(mine.door.is_in_room).size()
		mine.arm.is_on = true
		mine.arm.enter_room()
		while mine.ground.room < 6:
			check(mine.caves.crack().is_empty() and mine.finds.cell_in(mine.ground.room) == MineFinds.NO_CELL, "nothing to discover")
			_dig_for(mine, 0.5)
			check(not mine.door.is_here(), "no door")
		mine = _load(mine)
		mine.gear.add(MineForge.ANVIL)
		mine.arm.is_on = false
		mine.gate.win(60.0)
		mine.gate.has_handle = true
		mine.crew.add(Crew.make(1, 4)[0])  # nothing special waits for a cave
		mine.gear.add(MineDrill.GEAR)
		var seen_caves := 0
		var seen_doors := 0
		var rooms := range(mine.ground.room + 1, 60)
		for room: int in rooms:
			mine.ground.go_to_room(room)
			mine.arm.enter_room()
			seen_caves += 1 if not mine.caves.crack().is_empty() else 0
			seen_doors += 1 if mine.door.is_due() else 0
		var normal := _mine(number)
		check_equal(seen_caves, caves + rooms.filter(normal.caves.is_in_room).size(), "every cave")
		check_equal(seen_doors, doors + rooms.filter(normal.door.is_in_room).size(), "every door")


func test_events_wait_for_you() -> void:
	var mine := _mine(3)
	mine.pickaxe.sharpened = 30
	var said: Array[String] = []
	mine.events.saved.connect(said.append)
	mine.arm.is_on = true
	while mine.ground.room < 3:
		_dig_for(mine, 0.5)
	check_equal(mine.events.kind, "", "none starts")
	check_equal(mine.events.waiting, ["rush"] as Array[String], "it waits")
	check_equal(said, ["rush"] as Array[String], "and tells you, once")
	mine = _load(mine)
	mine.events.start_waiting(0)
	check(mine.events.is_warning() and mine.events.kind == "rush" and mine.events.waiting.is_empty(), "you start it here")
	mine.events.start_waiting(0)
	mine.events.stop()
	mine.events.waiting.assign(["gas", "gas", "gas", "dark", "dark"])
	mine.events._done_room = -1
	mine.events.saved.connect(said.append)
	for room: int in range(4, 15):
		mine.ground.go_to_room(room)
		if mine.events.is_in_room(room):
			for cell: Vector2i in mine.ground.dirt_left().slice(0, 30):
				mine.ground.take_hits(cell, 99)
			mine.events.check(true)
	check_equal(mine.events.waiting.size(), 5, "never more than five")
	check_equal(said[-1], "", "and it says so")


func test_it_never_wakes_the_boss() -> void:
	var mine := _mine(5)
	mine.pickaxe.sharpened = 30
	mine.skip_rooms(mine.gate.room() - 1)
	mine.arm.is_on = true
	_dig_for(mine, 130.0)
	check_equal(mine.ground.room, mine.gate.room() - 1, "it stays above the boss")
	check(mine.gate.is_waiting_above() and mine.ground.blocks_left() > 0, "with new dirt")
	mine.arm.is_on = false
	check(not mine.gate.offers_fight() and not mine.gate.fills_up(), "without the handle you dig on to the gate")
	_get_ready(mine)
	check(mine.gate.offers_fight(), "until you go down")


func test_an_old_save() -> void:
	var mine := _mine(5)
	var data := mine.to_data()
	data.door = 7
	data.erase("arm")
	data.erase("by_itself")
	mine.from_data(JSON.parse_string(JSON.stringify(data)))
	check_equal(mine.arm.level, 0, "no arm yet")
	check_equal(mine.door._done_room, 7, "the last door")


## Digs like the screen does, for this long.
func _dig_for(mine: MineRules, seconds: float) -> void:
	var block := MineRules.NOWHERE
	for step: int in roundi(seconds / 0.1):
		if not mine.can_dig(block):
			block = mine.go_on(block)
		if mine.can_dig(block) and not mine.arm.rests():
			mine.dig(block)
		mine.run(minf(0.1, mine.seconds_to_next()))


func _load(mine: MineRules) -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var loaded: MineRules = game.area("mine")
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	return loaded
