extends MineCase
## What comes before and after the first boss.

const STEP := 0.02


func test_it_wakes_when_its_room_is_empty() -> void:
	var mine := _mine()
	_get_ready(mine)
	mine.skip_rooms(mine.gate.room())
	check(not mine.boss.is_here(), "not before that")
	mine.pickaxe.sharpened = 20
	check(_clear_room(mine), "the room gets empty")
	check(mine.boss.is_here(), "it wakes up")
	check_equal(mine.digger.y, mine.ground.floor_row() - 1, "you stand on it")
	mine.run(5.0)
	check_equal(mine.ground.room, mine.gate.room(), "the floor waits")


func test_the_first_win() -> void:
	var mine := _mine()
	_win(mine)
	check(mine.gate.is_beaten(), "a trophy at once")
	check_equal(mine.bag.amount(Bag.GOLD), 0, "the chest is still closed")
	var coal := mine.bag.amount("coal")  # rocks can have some
	var gems := mine.bag.amount("topaz") + mine.bag.amount("amethyst")
	var found := mine.gate.open_chest()
	check(found.is_first and found.is_best and found.part == "heavy", "everything of the first time")
	check_equal(mine.bag.amount(Bag.GOLD) - _prize_gold(found), 500, "gold")
	check_equal(mine.bag.amount("coal"), coal + 8, "ore")
	check_equal(mine.bag.amount("topaz") + mine.bag.amount("amethyst") - (int(found.prize.count) if found.prize.item == "topaz" else 0), gems + 1, "a gem")
	check(mine.pickaxe.is_made("heavy") and mine.pickaxe.worn("handle") == "", "the handle, not put on yet")
	check_equal(mine.charges.most(), 4, "a fourth crystal")
	check(mine.gate.open_chest().is_empty(), "only once")
	mine.boss.leave()
	mine.run(1.0)
	check(mine.gate.is_opening(), "the gate takes its time")
	mine.run(2.1)
	check_equal(mine.ground.room, mine.gate.room() + 3, "and down you go, a long way")
	check(not mine.boss.is_here() and mine.ground.blocks_left() == ROOM, "a normal room")


func test_the_heavy_handle() -> void:
	var mine := _mine()
	check(not MineBench.can_make(mine, "heavy"), "you can't make it")
	mine.pickaxe.sharpened = 5
	mine.pickaxe.make("heavy")
	check_equal(mine.power(), 6, "dirt")
	mine.gate.fight()
	_run(mine, 3.0)
	mine.boss.ask_hit()
	_run(mine, STEP)
	check_equal(mine.boss.most_health() - mine.boss.health, 9, "a boss")


func test_losing_throws_you_back() -> void:
	var mine := _mine(5)
	mine.bag.add(Bag.GOLD, 50)
	var falls: Array[Dictionary] = []
	mine.fell.connect(falls.append)
	_lose(mine)
	check_equal(mine.ground.room, mine.gate.room() - 1, "the room above")
	check_equal(mine.ground.blocks_left(), ROOM, "full of dirt")
	check_equal(falls.size(), 6, "that fell in")
	check_equal(mine.digger.y, mine.ground.top() - 1, "you are on top")
	check_equal(mine.bag.amount(Bag.GOLD), 50, "you lose nothing")
	check(mine.gate.offers_fight(), "you can fight again")


func test_the_room_above_fills_up_again() -> void:
	var mine := _mine(5)
	mine.pickaxe.sharpened = 20
	_lose(mine)
	var layouts: Dictionary = {}
	for time: int in 4:
		layouts[str(mine.ground.dirt_left().map(mine.ground.ore_at))] = true
		check(_clear_room(mine), "cleared")
		check_equal(mine.floor_cracks(), 0.0, "its floor holds")
		mine.run(1.0)
		check_equal(mine.ground.room, mine.gate.room() - 1, "you stay")
		check_equal(mine.ground.blocks_left(), ROOM, "new dirt")
	check(layouts.size() > 1, "other ores")
	check(mine.book.is_empty() and mine.caves.crack().is_empty() and not mine.door.is_here(), "nothing for free")
	mine.gate.fight()
	check(mine.boss.is_here() and mine.ground.room == mine.gate.room(), "straight to the boss")
	check(not mine.ground.is_refilled, "that room is normal again")


func test_fighting_again() -> void:
	var mine := _mine(5)
	_win(mine)
	mine.gate.open_chest()
	mine.boss.leave()
	mine.run(3.1)
	mine.skip_rooms(3)
	_break(mine, Vector2i(2, mine.ground.top()))
	_break(mine, Vector2i(3, mine.ground.top()))
	var before := mine.to_data()
	for is_won: bool in [true, false]:
		mine.gate.fight()
		check_equal(mine.ground.room, mine.gate.room(), "back to the boss")
		check_equal(mine.to_data().rows, before.rows, "the save remembers where you were")
		if is_won:
			var gold := mine.bag.amount(Bag.GOLD)
			_win(mine)
			var found := mine.gate.open_chest()
			check(not found.is_first and found.part == "", "a smaller chest")
			check_equal(mine.bag.amount(Bag.GOLD) - _prize_gold(found), gold + 80, "with some gold")
			check_equal(mine.charges.most(), 4, "no fifth crystal")
			mine.boss.leave()
		else:
			_lose(mine)
		for key: String in ["room", "rows", "added", "digger"]:
			check_equal(mine.to_data()[key], before[key], "%s as you left it" % key)
	check_equal(int(mine.book.trophy(MineGate.TROPHY).wins), 2, "two wins")


func test_the_best_time() -> void:
	var book := Book.new()
	for seconds: float in [90.0, 70.0, 80.0]:
		check_equal(book.is_best("gatekeeper", seconds), seconds < 80.0 or book.is_empty(), "%d" % seconds)
		book.add_trophy("gatekeeper", seconds)
	var loaded := Book.new()
	loaded.from_data(JSON.parse_string(JSON.stringify(book.to_data())))
	check_equal(loaded.trophy("gatekeeper").best, 70.0, "the fastest")
	check(loaded.has_new(), "something to look at")


func test_saving_around_the_boss() -> void:
	var mine := _mine(5)
	_get_ready(mine)
	mine.gate.fight()
	var loaded := _load(mine)
	check(loaded.boss.is_here() and loaded.boss.hearts == loaded.boss.most_hearts(), "it waits for you")
	_lose(mine)
	_break(mine, Vector2i(2, mine.ground.top()))
	loaded = _load(mine)
	check(loaded.gate.is_waiting_above() and loaded.gate.offers_fight(), "still in the room above")
	check_equal(loaded.ground.dirt_left().map(loaded.ground.ore_at), mine.ground.dirt_left().map(mine.ground.ore_at), "the same ores")
	_win(mine)
	mine.charges.fill_all()
	loaded = _load(mine)
	check_equal(loaded.bag.amount(Bag.GOLD) - _prize_gold({"prize": mine.gate.prize()}), 500, "a chest you didn't open is not lost")
	check(loaded.pickaxe.is_made("heavy") and not loaded.boss.is_here(), "and it stays beaten")
	loaded.charges.fill_all()
	check_equal(_load(loaded).charges.count(), 4, "four crystals")


func test_too_deep_already() -> void:
	var mine := _mine(5)
	mine.skip_rooms(mine.gate.room() + 4)
	check(not mine.gate.offers_fight(), "not without the handle")
	_get_ready(mine)
	check(mine.gate.offers_fight(), "you can still fight it")
	_win(mine)
	check(mine.gate.open_chest().is_first, "for the real chest")
	mine.boss.leave()
	check_equal(mine.ground.room, mine.gate.room() + 4, "and you come back")
	check(not mine.gate.offers_fight(), "no button after that")


func _run(mine: MineRules, seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		mine.boss.run(STEP)


func _win(mine: MineRules) -> void:
	if not mine.boss.is_here():
		_get_ready(mine)
		mine.gate.fight()
	while not mine.boss.is_over():
		mine.boss.hearts = mine.boss.most_hearts()
		mine.charges.fill_all()
		mine.boss.strike()
		mine.boss.run(STEP)
	check_equal(mine.boss.state, MineBoss.State.WON, "a win")


func _lose(mine: MineRules) -> void:
	if not mine.boss.is_here():
		_get_ready(mine)
		mine.gate.fight()
	while not mine.boss.is_over():
		mine.boss.run(STEP)
	mine.boss.leave()


func _load(mine: MineRules) -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var loaded: MineRules = game.area("mine")
	loaded.skills.from_data(JSON.parse_string(JSON.stringify(mine.skills.to_data())))
	loaded.book.from_data(JSON.parse_string(JSON.stringify(mine.book.to_data())))
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	return loaded


func _prize_gold(found: Dictionary) -> int:
	return int(found.prize.count) if found.prize.item == Bag.GOLD else 0
