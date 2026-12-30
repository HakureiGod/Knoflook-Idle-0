extends MineCase
## What the gate needs, where the handle is, and what is behind it.


func test_the_handle_is_in_the_first_cave_below_60() -> void:
	for number: int in [3, 5, 88, 4021]:
		var mine := _mine(number)
		mine.pickaxe.sharpened = 30
		mine.skip_rooms(5)
		mine.caves.ask_here()
		check("handle" not in _empty_cave(mine) and not mine.gate.has_handle, "not above 60 m")
		mine.ground.go_to_room(6)
		mine.arm.enter_room()
		check(mine.gate.is_first_with_handle(), "here it tells you")
		while mine.caves.crack().is_empty():
			mine.ground.go_to_room(mine.ground.room + 1)
			mine.arm.enter_room()
		check(mine.ground.room < mine.gate.room(), "before the gate")
		check_equal(_empty_cave(mine)[0], "handle", "the first thing")
		check(mine.gate.has_handle, "yours")
		mine.skip_rooms(1)
		mine.caves.ask_here()
		check("handle" not in _empty_cave(mine), "only once")


func test_never_stuck_at_the_gate() -> void:
	for number: int in [0, 5, 88]:
		var mine := _mine(number)
		mine.pickaxe.sharpened = 30
		mine.skip_rooms(mine.gate.room())
		var knocks: Array[Array] = []
		mine.gate.knocked.connect(knocks.append)
		check(mine.caves.crack().is_empty(), "first you see what it needs")
		_clear_and_wait(mine)
		check(not mine.boss.is_here() and mine.ground.room == mine.gate.room(), "it sleeps on")
		check_equal(mine.ground.blocks_left(), ROOM, "new dirt")
		check_equal(knocks, [[]] as Array[Array], "nothing goes in")
		check(not mine.caves.crack().is_empty(), "with a crack")
		_clear_and_wait(mine)
		check(not mine.caves.crack().is_empty(), "again and again")
		mine = _load(mine)
		mine.gate.knocked.connect(knocks.append)
		check(not mine.caves.crack().is_empty() and mine.ground.is_refilled, "also after loading")
		_empty_cave(mine)
		check(mine.gate.has_handle, "the handle")
		var rooms := 0
		while not mine.gate.has_level() and rooms < 30:
			_clear_and_wait(mine)
			rooms += 1
		check(mine.gate.has_level() and mine.gate.is_filled("handle"), "digging here gives you the level")
		if not mine.boss.is_here():
			_clear_and_wait(mine)
		check(mine.boss.is_here() and mine.gate.is_filled("level"), "and it wakes up")
		check(not mine.ground.is_refilled, "a normal room again")


func test_it_takes_what_you_have_first() -> void:
	var mine := _mine()
	_get_ready(mine)
	mine.pickaxe.sharpened = 30
	var woke: Array[bool] = []
	mine.boss.woke.connect(func() -> void: woke.append(true))
	mine.skip_rooms(mine.gate.room())
	check(_clear_room(mine), "cleared")
	check(mine.boss.is_here() and mine.boss.is_asleep and woke.is_empty(), "both go in first")
	for step: int in 95:
		mine.boss.run(0.02)
	check(not mine.boss.is_asleep and woke.size() == 1, "then it wakes up")
	check_equal(mine.boss.state, MineBoss.State.WAKING, "slowly")
	mine.boss.start()
	check_equal(woke.size(), 2, "another try is quicker")


func test_behind_the_gate() -> void:
	var mine := _mine(5)
	var last := mine.ground.floor_row() + mine.gate.room() * 11
	check_equal(mine.ground.toughness(last + 1), mine.ground.toughness(last) + 3, "tougher dirt")
	check(not mine.ground.is_behind_gate(last) and mine.ground.is_behind_gate(last + 1), "from the gate on")
	mine.gate.win(60.0)
	mine.skip_rooms(mine.gate.room() + 4)
	var cell := mine.digger + Vector2i.DOWN
	mine.ground.put_ore(cell, "coal")
	var before := mine.bag.amount("coal")
	_break(mine, cell)
	check_equal(mine.bag.amount("coal"), before + 2, "twice the ore")


func test_news_about_the_gate() -> void:
	var mine := _mine()
	check(not mine.gate.is_known(), "not in the first room")
	mine.skip_rooms(1)
	check(mine.gate.is_known() and mine.gate.has_news(), "a dot")
	mine.gate.mark_seen()
	check(not mine.gate.has_news(), "until you look")
	mine.gate.has_handle = true
	check(mine.gate.has_news(), "the handle")
	mine.gate.mark_seen()
	mine = _load(mine)
	check(mine.gate.has_handle and not mine.gate.has_news(), "saved")
	mine.gate.win(60.0)
	check(mine.gate.has_news(), "it is open")


func test_a_save_from_before_the_handle() -> void:
	for fought: bool in [true, false]:
		var mine := _mine(5)
		var data := mine.to_data()
		data.gate = {"refills": 2 if fought else 0, "waits": false, "chest": {}}
		mine.from_data(JSON.parse_string(JSON.stringify(data)))
		check_equal(mine.gate.has_handle, fought, "only who fought already has it")


func _clear_and_wait(mine: MineRules) -> void:
	check(_clear_room(mine), "cleared")
	mine.run(1.0)


func _load(mine: MineRules) -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var loaded: MineRules = game.area("mine")
	loaded.skills.from_data(JSON.parse_string(JSON.stringify(mine.skills.to_data())))
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	return loaded
