extends TestCase
## The Sawmill: building it, planks and beams, the Crafting skill, and old saves.


func _game(is_forest_open := true) -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	game.gear.add(MineForge.ANVIL)
	if is_forest_open:
		game.book.add_trophy("gatekeeper", 60.0)
		game.book.add_trophy("mirror_golem", 80.0)
	return game


func _mill(game: Game) -> WorkshopSawmill:
	return (game.area("workshop") as WorkshopRules).sawmill


func _built(game: Game) -> WorkshopSawmill:
	game.bag.add("oak_log", 40)
	game.bag.add(Bag.GOLD, 500)
	_mill(game).build()
	Clock.advance(game.areas, 7.0)
	return _mill(game)


func test_building_it() -> void:
	check(not _mill(_game(false)).has_place(), "no place before the Forest")
	var game := _game()
	var mill := _mill(game)
	check(mill.has_place() and not mill.can_build() and not mill.build(), "not without wood and gold")
	game.bag.add("oak_log", 45)
	game.bag.add(Bag.GOLD, 600)
	check(game.area("workshop").has_news() and mill.build(), "a dot, and then you build")
	check(game.bag.amount("oak_log") == 5 and game.bag.amount(Bag.GOLD) == 100, "paid")
	check(mill.is_building() and mill.fill("oak_plank", 1) == 0 and not mill.build(), "not ready yet, and only once")
	Clock.advance(game.areas, 7.0)
	check(mill.is_built() and not mill.is_building(), "ready")


func test_planks_and_beams() -> void:
	var game := _game()
	var mill := _built(game)
	game.bag.add("oak_log", 9)
	check_equal(mill.fill("oak_plank", 40), 4, "two logs for a plank")
	Clock.advance(game.areas, 61.0)
	check(game.bag.amount("oak_plank") == 4 and game.bag.amount("oak_log") == 1 and not mill.is_busy(), "sawn")
	check_equal(game.skills.experience("crafting"), 16, "you learn from it")
	check(mill.missing_level("oak_beam") == 3 and mill.fill("oak_beam", 1) == 0, "beams need level 3")
	game.skills.add("crafting", Skills.total_for(3))
	check(mill.missing_level("oak_beam") == 0 and mill.fill("oak_beam", 5) == 1, "four planks for a beam")
	Clock.advance(game.areas, 45.0)
	check_equal(game.bag.amount("oak_beam"), 1, "a beam, a bit faster than 45 seconds")


func test_a_higher_level_is_faster() -> void:
	var game := _game()
	var mill := _built(game)
	var before := mill.seconds_for("oak_plank")
	game.skills.add("crafting", Skills.total_for(11))
	check(is_equal_approx(mill.seconds_for("oak_plank") * 1.2, before), "ten levels, 20% faster")


func test_taking_the_wood_out() -> void:
	var game := _game()
	var mill := _built(game)
	game.bag.add("oak_log", 20)
	mill.fill("oak_plank", 10)
	Clock.advance(game.areas, 16.0)
	mill.empty()
	check(game.bag.amount("oak_log") == 18 and not mill.is_busy(), "all but the one that is done")


func test_the_way_to_the_gate() -> void:
	var game := _game()
	var mill := _built(game)
	game.bag.add("oak_log", 160)
	for plank: int in 80:
		mill.fill("oak_plank", 1)
		Clock.advance(game.areas, 15.1)
	check(mill.missing_level("oak_beam") == 0, "you can saw beams by then")
	check_equal(mill.fill("oak_beam", 40), 20, "160 logs are enough for the 20 beams of the gate")


func test_away_and_saved() -> void:
	var game := _game()
	var mill := _built(game)
	game.seen = 1000.0
	game.bag.add("oak_log", 60)
	mill.fill("oak_plank", 30)
	var data: Dictionary = JSON.parse_string(JSON.stringify(game.to_data()))
	var other := _game()
	other.from_data(data)
	check(_mill(other).is_built() and _mill(other).left() == 30, "saved")
	other.play_until(1000.0 + 3600.0)
	check_equal(other.bag.amount("oak_plank"), 30, "sawn while you were away")


func test_a_save_from_before_the_sawmill() -> void:
	var shop: WorkshopRules = _game().area("workshop")
	shop.from_data({"bar": "copper_bar", "bars_left": 7, "bar_in": 12.0, "gear": "", "gear_in": 0.0, "used": true})
	check(shop.furnace.making() == "copper_bar" and shop.furnace.left() == 7 and shop.furnace.was_used(), "the Furnace burns on")
	check(not shop.sawmill.is_built(), "and there is no Sawmill yet")
