extends MineCase
## Digging while the game is closed.

const HOUR := 3600.0


func test_a_night_goes_deeper_and_then_into_the_walls() -> void:
	var mine := _with(["strong_arms"], 5)
	mine.skip_rooms(3)
	var story := _away(mine, 8.0)
	check_equal(mine.ground.room, 6, "a third of the layer")
	check_equal([story.from, story.to, story.gate], [33, 66, false], "and it is told")
	check(mine.ground.blocks_left() == ROOM and mine.digger.y == mine.ground.top() - 1, "a fresh room, with you on top")
	var worker := mine.crew.workers[0]
	check(worker.blocks > 1000 and worker.level() > int(story.workers[0].was), "most of it from the walls")
	check(_ore_count(mine) > 300, "with a good pile")
	check(not mine.night.is_on, "it is over")


func test_a_short_break_leaves_your_room_alone() -> void:
	var mine := _with(["quick_hands"], 5)
	mine.skip_rooms(3)
	mine.dig(mine.digger + Vector2i.DOWN)
	var rows := mine.ground.to_data()
	var story := _away(mine, 0.5)
	check(mine.ground.room == 3 and story.from == story.to, "not deeper")
	check_equal(mine.ground.to_data(), rows, "nothing changed there")
	check(_ore_count(mine) > 0, "but there is ore")


func test_never_past_the_closed_gate() -> void:
	var mine := _with(["quick_hands"], 5)
	mine.skip_rooms(mine.gate.room() - 2)
	var story := _away(mine, 8.0)
	check_equal(mine.ground.room, mine.gate.room() - 1, "the room above it")
	check(story.gate, "and you hear why")
	story = _away(mine, 8.0)
	check(mine.ground.room == mine.gate.room() - 1 and story.gate, "also the next night")
	mine.skip_rooms(1)
	_away(mine, 8.0)
	check_equal(mine.ground.room, mine.gate.room(), "you were there already")
	mine.book.add_trophy(MineGate.TROPHY, 60.0)
	_away(mine, 8.0)
	check(mine.ground.room > mine.gate.room(), "open, so they go on")


func test_the_caverns() -> void:
	var mine := _with(["golden_touch"], 5)
	mine.book.add_trophy(MineGate.TROPHY, 60.0)
	mine.skip_rooms(12)
	_away(mine, 8.0)
	check_equal(mine.ground.room, 17, "that layer is bigger")


func test_a_crack_comes_back_later() -> void:
	var mine := _with(["quick_hands"], 5)
	mine.skip_rooms(3)
	mine.caves.ask_here()
	_away(mine, 8.0)
	check_equal(mine.arm.to_data().caves, 1, "you still get that cave")
	mine.caves.ask_here()
	mine.charges.fill_all()
	mine.strike(Vector2i(mine.caves.crack().side, 0), Vector2i(2, mine.caves.crack().row))
	check(mine.caves.is_inside(), "in a cave")
	var room := mine.ground.room
	_away(mine, 8.0)
	check(mine.ground.room == room and mine.caves.is_inside(), "you are still in it")


func test_who_digs() -> void:
	var nobody := _mine(5)
	check(_away(nobody, 8.0).is_empty() and nobody.earned.is_empty(), "nobody")
	nobody.arm.level = 1
	check(not _away(nobody, 8.0).is_empty() and _ore_count(nobody) > 0, "only your arm")
	var alone := _with(["quick_hands"], 5)
	_away(alone, 4.0)
	var together := _with(["quick_hands"], 5)
	together.arm.level = 1
	_away(together, 4.0)
	check(_ore_count(together) > _ore_count(alone) * 1.4, "your arm helps")
	var two := _with(["quick_hands", "strong_arms"], 5)
	var story := _away(two, 4.0)
	check(story.workers.size() == 2 and two.crew.workers[1].blocks > 500, "with more Workers, too")


func test_finds_are_sometimes_there() -> void:
	var nights := 0
	for number: int in 60:
		var mine := _with(["quick_hands"], 5)
		mine.night._luck.seed = number
		mine.start_counting(8.0 * HOUR)
		var find: Dictionary = mine.stop_counting().find
		if not find.is_empty():
			nights += 1
			check(mine.bag.amount(find.item) >= int(find.count), "it is yours")
	check(nights > 10 and nights < 32, "about one in three, not %d of 60" % nights)


func test_it_waits_until_you_look() -> void:
	var first := {"seconds": 100.0, "counted": 100.0, "areas": [{"id": "mine", "title": "Mine", "items": {"coal": 3},
		"story": {"from": 36, "to": 42, "gate": false, "find": {"item": "gold", "count": 5}, "workers": [{"number": 0, "was": 3}]}}]}
	var second := {"seconds": 50.0, "counted": 50.0, "areas": [{"id": "mine", "title": "Mine", "items": {"coal": 1, "stone": 2},
		"story": {"from": 42, "to": 48, "gate": true, "find": {}, "workers": [{"number": 0, "was": 5}]}}]}
	var both := AwayReport.merge(JSON.parse_string(JSON.stringify(first)), second)
	var area: Dictionary = both.areas[0]
	check(both.seconds == 150.0 and area.items.coal == 4 and area.items.stone == 2, "all of it")
	check(area.story.from == 36 and area.story.to == 48 and area.story.gate and area.story.find.count == 5, "one story")
	check_equal(int(area.story.workers[0].was), 3, "from the first level")
	check_equal(first.areas[0].items.coal, 3, "the old one is not changed")


func test_nothing_goes_on_while_you_are_told() -> void:
	var mine := _with(["quick_hands"], 5)
	mine.helper.is_on = true
	mine.arm.is_on = true
	mine.is_paused = true
	check_equal(mine.seconds_to_next(), INF, "it waits")
	mine.run(60.0)
	check_equal(mine.ground.blocks_left(), ROOM, "all of it")
	mine.skip_rooms(3)
	_away(mine, 8.0)
	check_equal(mine.ground.room, 6, "but another night still counts")


func test_a_night_is_quick() -> void:
	var mine := _with(["quick_hands", "strong_arms"], 5)
	mine.pickaxe.sharpened = 9
	mine.arm.level = 5
	var start := Time.get_ticks_msec()
	_away(mine, 8.0)
	check(Time.get_ticks_msec() - start < 2000, "8 hours take under 2 seconds")


func _away(mine: MineRules, hours: float) -> Dictionary:
	mine.start_counting(hours * HOUR)
	Clock.advance([mine] as Array[AreaRules], hours * HOUR)
	return mine.stop_counting()


func _with(traits: Array[String], number: int) -> MineRules:
	var mine := _mine(number)
	mine.pickaxe.sharpened = 4
	mine.night._luck.seed = 1
	for index: int in traits.size():
		var worker := Crew.make(3, 4)[index]
		worker.trait_id = traits[index]
		worker.job = MineHelper.AREA
		mine.crew.add(worker)
	return mine
