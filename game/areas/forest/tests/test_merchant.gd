extends TestCase
## The travelling merchant on your camp.


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	game.book.add_trophy("mirror_golem", 80.0)
	game.seen = 1000.0
	return game


func _fill(game: Game) -> void:
	for id: String in AreaList.content("forest").merchant.swaps:
		for item: String in ForestMerchant.swap(id).needs:
			game.bag.add(item, 1000)
	game.bag.add("gold", 50000)


func test_he_comes_in_the_morning_and_leaves_at_night() -> void:
	var forest: ForestRules = _game().area("forest")
	check(not forest.merchant.is_here() and forest.merchant.away_share() == 1.0, "still between the trees")
	forest.run(8.0)
	check(forest.merchant.is_here(), "there")
	forest.run(forest.day.seconds_to_turn() + 1.0)
	check(not forest.merchant.is_here() and forest.merchant.away_share() > 0.0, "on his way when it is dark")
	forest.run(20.0)
	check_equal(forest.merchant.away_share(), 1.0, "gone")
	check(not forest.merchant.can_buy() and not forest.merchant.has_deal(), "nothing to buy at night")


func test_three_other_swaps_every_day() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var seen := {}
	for morning: int in 60:
		forest.merchant.unpack()
		check_equal(forest.merchant.swaps.size(), 3, "three")
		check(not forest.merchant.swaps.has("blue_logs"), "nothing you don't know yet")
		var items := []
		for id: String in forest.merchant.swaps:
			seen[id] = true
			items.append_array(ForestMerchant.swap(id).needs.keys() + ForestMerchant.swap(id).gives.keys())
		for item: String in items:
			check_equal(items.count(item), 1, "%s only once" % item)
	check(seen.size() >= 12, "%d kinds" % seen.size())


func test_one_you_can_do_now() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	game.bag.add("oak_log", 40)
	for morning: int in 20:
		forest.merchant.unpack()
		check(forest.merchant.swaps.has("logs"), "you have logs")


func test_swapping() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	_fill(game)
	forest.run(10.0)
	forest.merchant.swaps = {"logs": 3}
	for time: int in 3:
		check(forest.merchant.do_swap("logs"), "swapped")
	check(not forest.merchant.do_swap("logs"), "three times a day")
	check(game.bag.amount("oak_log") == 880 and game.bag.amount("amber") == 1009, "logs for amber")
	game.bag.take({"stone": game.bag.amount("stone")})
	forest.merchant.swaps = {"stone": 3}
	check(not forest.merchant.do_swap("stone") and game.bag.amount("oak_plank") == 1000, "not without stone")


func test_the_special_thing() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	forest.run(10.0)
	forest.merchant.special = {"kind": "find", "find": game.book.pick_missing(3, true), "count": 1, "price": 3000, "sold": false}
	check(not forest.merchant.can_buy(), "no gold")
	game.bag.add("gold", 3500)
	var find: String = forest.merchant.special.find
	forest.merchant.buy()
	check(game.book.has(find) and game.bag.amount("gold") == 500, "in your book")
	game.bag.add("gold", 9000)
	check(not forest.merchant.can_buy(), "only once")
	forest.merchant.special = {"kind": "find", "find": find, "count": 1, "price": 3000, "sold": false}
	forest.merchant.look()
	check(forest.merchant.special.find != find, "something else when you found it yourself")


func test_a_full_book_still_leaves_something() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	while game.book.pick_missing(1, true) != "":
		game.book.add(game.book.pick_missing(1, true))
	for morning: int in 30:
		forest.merchant.unpack()
		check(forest.merchant.special.kind != "find", "nothing you have")


func test_it_is_saved() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	_fill(game)
	forest.run(10.0)
	forest.merchant.do_swap(forest.merchant.swaps.keys()[0])
	forest.merchant.buy()
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var other: ForestMerchant = loaded.area("forest").merchant
	check_equal(other.swaps, forest.merchant.swaps, "the same swaps")
	check(other.special == forest.merchant.special and other.special.sold, "and what you bought")
	var old: Dictionary = game.to_data()
	old = JSON.parse_string(JSON.stringify(old).replace('"merchant":', '"nobody":'))
	loaded = _game()
	loaded.from_data(old)
	check_equal(loaded.area("forest").merchant.swaps.size(), 3, "an older save gets new ones")


func test_you_walk_around_him_by_day_only() -> void:
	var forest: ForestRules = _game().area("forest")
	var middle := ForestMerchant.area().get_center()
	check(not forest.paths().can_stand(middle), "closed by day")
	check(forest.paths().can_stand(ForestMerchant.place() + Vector2(ForestMerchantShow.PERSON_AT, 1.0)), "you can stand in front")
	forest.run(forest.day.seconds_to_turn())
	check(forest.paths().can_stand(middle), "free at night")
	forest.run(forest.day.seconds_to_turn())
	check(not forest.paths().can_stand(middle), "and closed again")
	for spot: Vector2 in forest.plants.spots():
		check(not ForestMerchant.area().has_point(spot), "no plants under his cart")


func test_what_he_asks_and_gives_exists() -> void:
	for id: String in AreaList.content("forest").merchant.swaps:
		var swap := ForestMerchant.swap(id)
		var asks := 0
		var gives := 0
		for item: String in swap.needs:
			asks += Bag.price(item) * int(swap.needs[item])
		for item: String in swap.gives:
			gives += Bag.price(item) * int(swap.gives[item])
		check(asks > 0 and gives >= asks and gives <= asks * 1.6, "%s is fair: %d for %d" % [id, asks, gives])
