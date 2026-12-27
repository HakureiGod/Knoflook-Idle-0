extends TestCase
## Gear for your Workers: who wears it, what it does, and that you can move it. And what the Anvil shows.


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	for worker: Worker in Crew.make(2, 4):
		worker.job = "mine"
		game.crew.add(worker)
	return game


func test_giving_and_moving() -> void:
	var game := _game()
	var one := game.crew.workers[0]
	var two := game.crew.workers[1]
	check(not game.crew.give(one, "pickaxe", "crew_copper_pickaxe", game.gear), "not without one")
	game.gear.add("crew_copper_pickaxe")
	check(game.crew.can_dress(one, game.gear), "there is one ready")
	check(game.crew.give(one, "pickaxe", "crew_copper_pickaxe", game.gear), "given")
	check(is_equal_approx(one.damage(), 1.25) and two.damage() == 1.0, "hits harder")
	check(not game.crew.can_dress(two, game.gear), "none left")
	check(game.crew.give(two, "pickaxe", "crew_copper_pickaxe", game.gear), "moved")
	check(one.wears.pickaxe == "" and two.rank_of("pickaxe") == 1, "the other one has it now")
	game.gear.add("crew_copper_pickaxe")
	game.crew.give(one, "pickaxe", "crew_copper_pickaxe", game.gear)
	check(one.rank_of("pickaxe") == 1 and two.rank_of("pickaxe") == 1, "with two of them, both")
	check(game.crew.give(two, "pickaxe", "", game.gear) and game.crew.free_gear("crew_copper_pickaxe", game.gear) == 1, "taken off")


func test_saved() -> void:
	var game := _game()
	game.gear.add("crew_bronze_helmet")
	game.crew.give(game.crew.workers[0], "helmet", "crew_bronze_helmet", game.gear)
	var other := _game()
	other.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check(other.crew.workers[0].armour() == {"helmet": "bronze"} and other.crew.workers[1].armour().is_empty(), "still worn")
	check(Worker.from_data({"name": "Old"}).wears.pickaxe == "", "an old save")


func test_a_helmet_is_for_the_night() -> void:
	var done: Array[int] = []
	for has_helmet: bool in [false, true]:
		var game := _game()
		game.area("mine").set_seed(3)
		game.crew.workers.pop_back()
		if has_helmet:
			game.gear.add("crew_bronze_helmet")
			game.crew.give(game.crew.workers[0], "helmet", "crew_bronze_helmet", game.gear)
		game.seen = 1000.0
		game.play_until(1000.0 + 1800.0)
		done.append(game.crew.workers[0].blocks)
	check(done[1] > done[0] * 1.2, "faster while you are away: %s" % [done])


func test_the_anvil_shows_the_next_metal() -> void:
	var game := _game()
	game.gear.add(MineForge.ANVIL)
	var shop: WorkshopRules = game.area("workshop")
	check_equal(shop.anvil.shown("you"), ["copper_pickaxe", "copper_helmet", "copper_chest"] as Array[String], "copper first")
	game.gear.add("copper_helmet")
	check_equal(shop.anvil.shown("you"), ["copper_pickaxe", "bronze_helmet", "copper_chest"] as Array[String], "then bronze")
	game.gear.add("crew_copper_helmet")
	check("crew_copper_helmet" in shop.anvil.shown("workers"), "one Worker has none yet")
	game.gear.add("crew_copper_helmet")
	check("crew_bronze_helmet" in shop.anvil.shown("workers"), "now both have one")
	for time: int in 2:
		game.gear.add("crew_bronze_helmet")
	check(shop.anvil.is_done("crew_bronze_helmet") and shop.anvil.is_done("crew_copper_helmet"), "enough for everybody")


func test_dynamite_can_be_made_again() -> void:
	var game := _game()
	game.gear.add(MineForge.ANVIL)
	var shop: WorkshopRules = game.area("workshop")
	for item: String in ["copper_bar", "coal", "stone"]:
		game.bag.add(item, 100)
	for time: int in 2:
		check(shop.anvil.make("dynamite"), "made")
		Clock.advance(game.areas, 200.0)
		check_equal(shop.anvil.take(), "dynamite", "taken")
	check(game.bag.amount("dynamite") == 2 and not game.gear.has("dynamite"), "two in your bag")
	check(game.bag.is_locked("dynamite"), "never sold by accident")
