extends MineCase
## Your first Worker: freeing them, and digging together.


func test_three_trapped_workers() -> void:
	for number: int in [3, 5, 88, 4021]:
		var mine := _mine(number)
		mine.pickaxe.sharpened = 9
		mine.skip_rooms(4)
		mine.caves.ask_here()
		check("trapped" not in _empty_cave(mine), "not above 30 m")
		mine.ground.go_to_room(5)
		while mine.caves.crack().is_empty():
			mine.ground.go_to_room(mine.ground.room + 1)
		check(mine.ground.room < 10, "before 60 m")
		var crack := mine.caves.crack()
		mine.charges.fill_all()
		mine.strike(Vector2i(crack.side, 0), Vector2i(2, crack.row))
		check_equal(mine.caves.next().kind, "rock", "rocks first")
		var loaded := _load(mine)
		check_equal(loaded.caves.spots().size(), 5, "also after loading")
		while loaded.caves.next().kind == "rock":
			loaded.caves.do_next(loaded)
		var who: Array = loaded.caves.next().who
		check_equal(who.size(), 3, "three")
		for key: String in ["name", "color", "face", "trait"]:
			check(who[0][key] != who[1][key] and who[1][key] != who[2][key] and who[0][key] != who[2][key], "another %s" % key)
		loaded.caves.do_next(loaded, 1)
		check_equal(loaded.helper.worker().name, who[1].name, "the one you chose")
		check_equal(loaded.crew.at_home.size(), 2, "the others go home")
		loaded.caves.leave(loaded)
		loaded.skip_rooms(1)
		loaded.caves.ask_here()
		check("trapped" not in _empty_cave(loaded), "only once")


func test_the_handle_goes_first() -> void:
	var mine := _mine(5)
	mine.pickaxe.sharpened = 9
	mine.skip_rooms(11)
	mine.caves.ask_here()
	check("handle" in _empty_cave(mine) and not mine.helper.is_here(), "you need the handle")
	mine.skip_rooms(1)
	mine.caves.ask_here()
	check("trapped" in _empty_cave(mine) and mine.helper.is_here(), "then the Workers")


func test_a_quarter_of_your_speed() -> void:
	var mine := _with_worker("strong_arms")
	check(is_equal_approx(mine.helper.hit_seconds(), mine.hold_seconds() * 4.0), "normal")
	mine.helper.worker().trait_id = "quick_hands"
	check(is_equal_approx(mine.helper.hit_seconds(), mine.hold_seconds() * 3.2), "quick hands")


func test_what_you_get() -> void:
	var mine := _with_worker("strong_arms")
	mine.arm.is_on = true
	check(_wait_until_empty(mine), "they clear a room alone")
	check_equal(mine.helper.worker().blocks, 30, "all of it")
	check_equal(mine.helper.worker().experience, 30, "their own experience")
	check_equal(mine.skills.experience("mining"), 15, "half for you")
	check_equal(mine.charges.share(0), 0.0, "no crystals")
	mine = _with_worker("golden_touch", 5)
	mine.arm.is_on = true
	var ores := mine.ground.dirt_left().filter(func(cell: Vector2i) -> bool: return mine.ground.ore_at(cell) != "").size()
	check(_wait_until_empty(mine) and ores > 0, "with ore")
	check(_ore_count(mine) >= ores and _ore_count(mine) == mine.helper.worker().ores, "it goes in your bag")


func test_strong_arms() -> void:
	var hits: Array[int] = []
	for id: String in ["strong_arms", "quick_hands"]:
		var mine := _with_worker(id)
		for column: int in 6:
			mine.ground.put_ore(Vector2i(column, 0), "coal")
		mine.helper.struck.connect(func(hit: Dictionary) -> void: hits.append(hit.damage))
		mine.arm.is_on = true
		_live(mine, 3.0)
		check_equal(hits.pop_front(), 2 if id == "strong_arms" else 1, id)
		hits.clear()


func test_they_leave_your_column_alone() -> void:
	for number: int in 12:
		var mine := _with_worker("quick_hands", number)
		var taken: Array[Vector2i] = []
		mine.helper.struck.connect(func(hit: Dictionary) -> void:
			if hit.broke:
				taken.append(hit.cell)
			check(hit.cell.x != mine.last_column or mine.ground.dirt_left().all(func(cell: Vector2i) -> bool: return cell.x == hit.cell.x),
				"not where you dig")
			check_equal(hit.stand, hit.cell + Vector2i.UP, "from the top"))
		var room := mine.ground.room
		var block := MineRules.NOWHERE
		for step: int in 3000:
			if mine.ground.room > room + 2:
				break
			if mine.caves.holds_floor():
				mine.caves.skip(mine)
			if not mine.can_dig(block):
				block = mine.go_on(block)
			if mine.can_dig(block):
				mine.dig(block)
			_live(mine, 0.36)
			check(mine.is_open_cell(mine.helper.cell()) and mine.is_open_cell(mine.digger), "nobody is stuck in dirt")
		check(mine.ground.room > room + 2, "rooms get done together")
		check(taken.size() >= 8, "a real help: %d blocks" % taken.size())


func test_something_waits_for_you() -> void:
	for idle: bool in [true, false]:
		for kind: String in ["crack", "door", "boss"]:
			var mine := _with_worker("quick_hands")
			mine.pickaxe.sharpened = 9
			match kind:
				"crack": mine.caves.ask_here()
				"door": mine.door.ask_here()
				"boss":
					_get_ready(mine)
					mine.skip_rooms(mine.gate.room())
			mine.arm.is_on = idle
			mine.last_column = 2
			for column: int in [] if idle else [2]:
				for row: int in 5:
					mine.ground.take_hits(Vector2i(column, mine.ground.top() + row), 99)
			_live(mine, 60.0)
			check_equal(mine.ground.blocks_left(), 1, "the last block is yours: %s" % kind)


func test_while_nobody_plays() -> void:
	var mine := _with_worker("quick_hands", 3)
	mine.pickaxe.sharpened = 30
	var warned: Array[String] = []
	mine.events.warned.connect(warned.append)
	mine.arm.is_on = true
	_live(mine, 260.0)
	check(mine.ground.room > 5, "they go down")
	check(warned.is_empty() and not mine.events.waiting.is_empty(), "events wait")
	mine.skip_rooms(mine.gate.room() - 1 - mine.ground.room)
	_live(mine, 100.0)
	check_equal(mine.ground.room, mine.gate.room() - 1, "never on to the boss")


func test_they_rest_while_the_game_is_closed() -> void:
	var mine := _with_worker("quick_hands")
	mine.arm.is_on = true
	mine.start_counting()
	mine.run(30.0)
	check_equal(mine.helper.worker().blocks, 0, "nothing")


func test_behind_another_tab() -> void:
	var mine := _with_worker("quick_hands")
	mine.arm.level = 1
	mine.arm.watch(false)
	check(mine.arm.is_on and not mine.arm.digs(), "only your Worker digs")
	check(_wait_until_empty(mine), "and clears the whole room")
	mine.arm.watch(true)
	check(not mine.arm.is_on, "it is yours again")


func test_the_crew_is_saved() -> void:
	var game := Game.new()
	check(not game.crew.has_new(), "nobody yet")
	game.crew.add(Crew.make(3, 8)[2])
	game.crew.workers[0].experience = 500
	check(game.crew.has_new(), "somebody new")
	game.crew.mark_seen()
	var loaded := Game.new()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check_equal(loaded.crew.workers[0].to_data(), game.crew.workers[0].to_data(), "the same one")
	check(not loaded.crew.has_new() and loaded.crew.workers[0].level() > 1, "with their level")


func _with_worker(trait_id: String, number := 0) -> MineRules:
	var mine := _mine(number)
	var worker := Crew.make(1, 4)[0]
	worker.trait_id = trait_id
	worker.job = MineHelper.AREA
	mine.crew.add(worker)
	mine.helper.is_on = true
	return mine


## Lets the clock run in the steps of the game.
func _live(mine: MineRules, seconds: float) -> void:
	Clock.advance([mine] as Array[AreaRules], seconds)


func _wait_until_empty(mine: MineRules) -> bool:
	for step: int in 4000:
		_live(mine, 0.1)
		if mine.ground.blocks_left() == 0:
			return true
	return false


func _load(mine: MineRules) -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var loaded: MineRules = game.area("mine")
	loaded.crew.from_data(JSON.parse_string(JSON.stringify(mine.crew.to_data())))
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	return loaded
