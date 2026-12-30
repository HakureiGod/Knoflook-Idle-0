extends MineCase
## The gate at 250 m: what it takes, and that nobody gets past it yet.


func test_it_takes_what_you_have() -> void:
	var mine := _at_the_gate()
	check(mine.gate_here() == mine.deep_gate and mine.deep_gate.is_known(), "the gate of this layer")
	check_equal(mine.deep_gate.room(), 22, "at 250 m")
	var taken: Array[Array] = []
	mine.deep_gate.knocked.connect(func(filled: Array) -> void: taken.append(filled))
	check(_clear_room(mine), "clear it")
	check_equal(taken, [[]] as Array[Array], "you have nothing for it")
	mine.gear.add("bronze_gear")
	_fill_up(mine)
	check(_clear_room(mine), "and again")
	check_equal(taken[1], ["gear"], "the gear goes in")
	_add_workers(mine, 1, 12)
	check(not mine.deep_gate.is_ready(), "one Worker is not enough")
	_add_workers(mine, 1, 9)
	check_equal(mine.deep_gate.workers_ready(), 1, "level 9 doesn't count")
	mine.crew.workers[1].experience = Worker.total_for(10)
	mine.crew.workers[1].job = "drill"
	check(mine.deep_gate.is_ready(), "the one on the Drill does")
	_fill_up(mine)
	check(_clear_room(mine), "once more")
	mine.run(3.0)
	check_equal(mine.ground.blocks_left(), 0, "the dirt waits until you saw the seal light up")
	check_equal(taken[2], ["workers"], "only what was missing")
	var loaded := _load(mine)
	check(loaded.deep_gate.is_filled("gear") and loaded.deep_gate.is_filled("workers"), "saved")


func test_its_room_fills_up_again() -> void:
	var mine := _at_the_gate(5)
	var layouts: Dictionary = {}
	for time: int in 4:
		check(_clear_room(mine), "cleared")
		check_equal(mine.floor_cracks(), 0.0, "the gate holds")
		_fill_up(mine)
		check(mine.ground.room == 22 and mine.ground.blocks_left() == ROOM, "new dirt in the same room")
		check(mine.caves.crack().is_empty() and not mine.door.is_here() and mine.events.kind == "", "nothing else")
		layouts[str(mine.ground.dirt_left().map(mine.ground.ore_at))] = true
	check_equal(layouts.size(), 4, "other ores each time")
	var loaded := _load(mine)
	check_equal(loaded.ground.dirt_left().map(loaded.ground.ore_at), mine.ground.dirt_left().map(mine.ground.ore_at), "the same after a save")


func test_who_was_deeper_comes_back() -> void:
	var mine := _at_the_gate(5)
	mine.bag.add(Bag.GOLD, 70)
	var data: Dictionary = mine.to_data()
	data.room = 33
	data.digger = [3, 363]
	data.rows = {"363": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]}
	data.erase("deep_gate")
	var loaded := _mine()
	loaded.book.add_trophy(MineGate.TROPHY, 60.0)
	loaded.from_data(JSON.parse_string(JSON.stringify(data)))
	check(loaded.ground.room == 22 and loaded.ground.blocks_left() == ROOM, "at the gate, in a full room")
	check_equal(loaded.digger.y, loaded.ground.top() - 1, "on top of it")
	check(loaded.deep_gate.was_deeper, "and you hear about it")
	check(not _load(mine).deep_gate.was_deeper, "only then")
	loaded.skip_rooms(10)
	check_equal(loaded.ground.room, 22, "nobody gets past it")


func test_a_night_stops_above_it() -> void:
	var mine := _mine(5)
	mine.book.add_trophy(MineGate.TROPHY, 60.0)
	_add_workers(mine, 1, 5)
	mine.crew.workers[0].job = MineHelper.AREA
	mine.skip_rooms(19)
	mine.start_counting(8.0 * 3600.0)
	var left := 8.0 * 3600.0
	while left > 0.001:
		var step := minf(left, maxf(0.0001, mine.seconds_to_next()))
		mine.run(step)
		left -= step
	var story := mine.stop_counting()
	check(mine.ground.room == 21 and story.gate, "the room above it: %d" % mine.ground.room)


func test_the_first_gate_is_as_before() -> void:
	var mine := _mine()
	check(mine.gate_here() == mine.gate and not mine.deep_gate.is_known(), "you don't know the second one yet")
	check(not mine.deep_gate.has_news(), "so no dot")
	mine.book.add_trophy(MineGate.TROPHY, 60.0)
	check(mine.deep_gate.has_news(), "a dot when you do")
	mine.deep_gate.mark_seen()
	mine.gear.add("bronze_gear")
	check(mine.deep_gate.has_news(), "and when you have something for it")


## Strong enough to clear rooms fast.
func _at_the_gate(number := 0) -> MineRules:
	var mine := _mine(number)
	mine.book.add_trophy(MineGate.TROPHY, 60.0)
	mine.pickaxe.sharpened = 60
	mine.skip_rooms(22)
	return mine


func _fill_up(mine: MineRules) -> void:
	for time: int in 5:
		mine.run(1.0)


func _add_workers(mine: MineRules, count: int, level: int) -> void:
	for worker: Worker in Crew.make(count, 3 + level):
		worker.experience = Worker.total_for(level)
		mine.crew.add(worker)


func _load(mine: MineRules) -> MineRules:
	var loaded := _mine()
	loaded.book.from_data(JSON.parse_string(JSON.stringify(mine.book.to_data())))
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	return loaded


func test_the_dirt_stays_when_you_fight_the_first_boss_again() -> void:
	var mine := _at_the_gate(5)
	mine.book.add_trophy("gatekeeper", 60.0)
	check(_clear_room(mine), "clear it")
	_fill_up(mine)
	var ores := mine.ground.dirt_left().map(mine.ground.ore_at)
	check(ores.any(func(ore: String) -> bool: return ore != ""), "with ore in it")
	mine.gate.fight()
	var loaded := _load(mine)
	check_equal(loaded.ground.dirt_left().map(loaded.ground.ore_at), ores, "the same ore when you close the game in that fight")
	mine.boss.leave()
	check_equal(mine.ground.dirt_left().map(mine.ground.ore_at), ores, "the same ore when you come back")
	check(mine.ground.is_refilled and mine.caves.crack().is_empty(), "still that room")


func test_older_saves_of_a_room_that_filled_up() -> void:
	var mine := _at_the_gate(5)
	check(_clear_room(mine), "clear it")
	_fill_up(mine)
	var data: Dictionary = JSON.parse_string(JSON.stringify(mine.to_data()))
	data.erase("waits")
	data.deep_gate.waits = true  # before 0.2.13
	var loaded := _mine(5)
	loaded.book.add_trophy("gatekeeper", 60.0)
	loaded.from_data(data)
	check_equal(loaded.ground.dirt_left().map(loaded.ground.ore_at), mine.ground.dirt_left().map(mine.ground.ore_at), "the same ore")
