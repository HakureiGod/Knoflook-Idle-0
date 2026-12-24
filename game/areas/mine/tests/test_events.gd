extends MineCase
## The events: gold rush, gas leak, cave-in and lights out.


func test_about_one_event_in_seven_rooms() -> void:
	for number: int in [3, 88, 4021]:
		var mine := _mine(number)
		var rooms := 0
		for room: int in 70:
			if mine.events.is_in_room(room):
				rooms += 1
				check(not mine.caves.is_in_room(room), "never with a side cave")
		check(rooms in [9, 10], "10 in 70 rooms, or one less because of the boss: %d" % rooms)
	check(not _mine().events.is_in_room(4), "none without a seed")


func test_first_a_warning_then_twenty_seconds() -> void:
	var mine := _mine(3)
	var seen: Array[String] = []
	mine.events.warned.connect(func(kind: String) -> void: seen.append("warned " + kind))
	mine.events.started.connect(func(kind: String) -> void: seen.append("started " + kind))
	mine.events.ended.connect(func(kind: String) -> void: seen.append("ended " + kind))
	mine.skip_rooms(4 if mine.events.is_in_room(4) else 5)
	_break(mine, mine.digger + Vector2i.DOWN)
	check_equal(seen.size(), 0, "not right away")
	mine.charges.fill_all()
	mine.pickaxe.sharpened = 9
	mine.strike(Vector2i.DOWN, Vector2i(4, 0))
	check_equal(seen, ["warned rush"] as Array[String], "the first one is a gold rush")
	check(not mine.events.is_on("rush"), "not yet")
	_wait(mine, 2.0)
	check(mine.events.is_on("rush"), "now it is")
	_wait(mine, 20.5)
	check_equal(seen, ["warned rush", "started rush", "ended rush"] as Array[String], "and over")
	_break(mine, mine.digger + Vector2i.RIGHT)
	check_equal(seen.size(), 3, "only once in a room")


func test_gold_rush() -> void:
	var mine := _with_event("rush")
	_break(mine, Vector2i(2, 0))
	_break(mine, Vector2i(2, 1))
	check_equal(mine.bag.amount(Bag.GOLD), 4, "gold from every block")
	_wait(mine, 21.0)
	_break(mine, Vector2i(2, 2))
	check_equal(mine.bag.amount(Bag.GOLD), 4, "not any more")


func test_gas() -> void:
	var mine := _with_event("gas")
	var quick := 0.18
	_wait(mine, 8.0)
	check(mine.tap_seconds() > quick * 2.0, "the gas slows you down")
	mine.events.blow(false)
	check(mine.tap_seconds() < quick * 1.9, "a small flick helps a bit")
	mine.charges.fill_all()
	mine.strike(Vector2i.DOWN, Vector2i(1, 0))
	check(mine.events.is_on("gas"), "smashing down doesn't")
	var gold := mine.bag.amount(Bag.GOLD)
	mine.strike(Vector2i.UP, Vector2i(3, 0))
	check(not mine.events.is_on("gas"), "a flick up blows it all away")
	check(is_equal_approx(mine.tap_seconds(), quick), "you are quick again")
	check(mine.bag.amount(Bag.GOLD) >= gold + 10, "with a bonus")


func test_cave_in() -> void:
	var mine := _mine()
	_shaft(mine, 5)
	mine.charges.fill_all()
	mine.strike(Vector2i.DOWN, Vector2i(4, 0))
	mine.events.warn("cave_in")
	_wait(mine, 8.0)
	var rocks := mine.ground.blocks_left() - 20
	check(rocks >= 4 and rocks <= 6, "%d rocks came down" % rocks)
	check_equal(mine.ground.is_rock(Vector2i(mine.digger.x, 4)), false, "never on you")
	check_equal(mine.sight.uncovered().size() > 0, true, "with ore in them")
	var loaded := _mine()
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check_equal(loaded.sight.uncovered(), mine.sight.uncovered(), "saved")
	check_equal(loaded.ground.to_data(), mine.ground.to_data(), "with their hits")
	check(_clear_room(mine), "the room can still be cleared")
	check(_ore_count(mine) >= rocks, "and you got the ore")


func test_lights_out() -> void:
	var mine := _mine(5)
	_break(mine, Vector2i(2, 0))
	var before := _ores_in(mine)
	mine.events.warn("dark")
	_wait(mine, 2.0)
	check_equal(_ores_in(mine), before + 8, "more ore")
	check(_clear_room(mine), "clear it")
	check(_ore_count(mine) >= before + 8, "all of it is yours")


func test_events_never_break_a_room() -> void:
	for kind: String in ["rush", "gas", "cave_in", "dark"]:
		for number: int in [5, 6, 7]:
			var mine := _mine(number)
			mine.events.warn(kind)
			for room: int in 3:
				check(_clear_room(mine), "%s, room %d" % [kind, room])
				if mine.caves.holds_floor():
					mine.caves.skip(mine)
				_wait(mine, 1.0)
			check_equal(mine.ground.room, 3, "three rooms deeper")


func test_you_see_every_event_before_one_comes_back() -> void:
	var kinds := ["a", "b", "c", "d"]
	for part: int in 5:
		var seen: Dictionary[String, bool] = {}
		for number: int in 4:
			seen[MineTurns.pick(kinds, part * 4 + number, 12)] = true
		check_equal(seen.size(), 4, "round %d" % part)


func _with_event(kind: String) -> MineRules:
	var mine := _mine()
	mine.events.warn(kind)
	_wait(mine, 1.9)
	return mine


func _ores_in(mine: MineRules) -> int:
	return mine.ground.dirt_left().filter(func(cell: Vector2i) -> bool: return mine.ground.ore_at(cell) != "").size()


## Lets time pass like the clock does: one thing at a time.
func _wait(mine: MineRules, seconds: float) -> void:
	while seconds > 0.0001:
		var step := clampf(mine.seconds_to_next(), 0.0001, seconds)
		mine.run(step)
		seconds -= step
