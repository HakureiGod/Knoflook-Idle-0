extends TestCase
## The Furnace and the Anvil: what goes in, what comes out, and that they work on while you are away.


func _game(is_open := true) -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	if is_open:
		game.gear.add(MineForge.ANVIL)
	return game


func _shop(game: Game) -> WorkshopRules:
	return game.area("workshop")


func test_it_opens_with_the_old_anvil() -> void:
	var game := _game(false)
	check(not _shop(game).is_open(), "closed")
	game.gear.add(MineForge.ANVIL)
	check(_shop(game).is_open() and game.unlocks.is_new("workshop"), "open, and new")


func test_bars_from_ore() -> void:
	var game := _game()
	var shop := _shop(game)
	check_equal(shop.furnace.fill("copper_bar", 5), 0, "nothing without ore")
	game.bag.add("copper_ore", 7)
	game.bag.add("coal", 50)
	check_equal(shop.furnace.fill("copper_bar", 5), 3, "as many as there is ore for")
	check(game.bag.amount("copper_ore") == 1 and game.bag.amount("coal") == 47, "paid at once")
	var made: Array[String] = []
	shop.furnace.made.connect(func(bar: String) -> void: made.append(bar))
	Clock.advance(game.areas, 19.0)
	check_equal(made.size(), 0, "not yet")
	Clock.advance(game.areas, 21.5)
	check_equal(game.bag.amount("copper_bar"), 2, "one in 20 seconds")
	Clock.advance(game.areas, 100.0)
	check(game.bag.amount("copper_bar") == 3 and not shop.furnace.is_busy(), "then it is empty")


func test_never_too_full_and_one_kind() -> void:
	var game := _game()
	var shop := _shop(game)
	for ore: String in ["copper_ore", "coal", "tin_ore"]:
		game.bag.add(ore, 500)
	check_equal(shop.furnace.fill("copper_bar", 15), 15, "fits")
	check_equal(shop.furnace.fill("copper_bar", 15), 5, "full")
	check_equal(shop.furnace.fill("bronze_bar", 1), 0, "not two kinds")
	Clock.advance(game.areas, 45.0)
	shop.furnace.empty()
	check(game.bag.amount("copper_ore") == 496 and game.bag.amount("coal") == 498, "the ore of the other 18 comes back")
	check_equal(shop.furnace.fill("bronze_bar", 1), 1, "now it can")


func test_forging() -> void:
	var game := _game()
	var shop := _shop(game)
	var pickaxe: MinePickaxe = game.area("mine").pickaxe
	pickaxe.sharpened = 5
	check(not shop.has_news() and not shop.anvil.make("copper_pickaxe"), "no bars")
	game.bag.add("copper_bar", 20)
	check(shop.has_news() and shop.anvil.make("copper_pickaxe"), "with bars")
	check(not shop.anvil.make("copper_pickaxe") and not shop.has_news(), "one thing at a time")
	Clock.advance(game.areas, 89.0)
	check(shop.anvil.take() == "" and shop.anvil.is_busy(), "not ready")
	Clock.advance(game.areas, 5.0)
	check(shop.anvil.is_ready() and shop.has_news() and pickaxe.metal() == 0, "it waits on the anvil")
	check_equal(shop.anvil.take(), "copper_pickaxe", "yours")
	check(pickaxe.metal() == 1 and pickaxe.power() == 9, "half more damage")
	check(not shop.anvil.can_make("copper_pickaxe"), "only once")
	game.bag.add("bronze_bar", 12)
	check(shop.anvil.can_make("bronze_pickaxe"), "the next one")


func test_metals_in_order() -> void:
	var game := _game()
	game.bag.add("bronze_bar", 50)
	check_equal(_shop(game).anvil.missing_before("bronze_pickaxe"), "copper_pickaxe", "copper first")
	check(not _shop(game).anvil.can_make("bronze_pickaxe"), "not yet")


func test_a_metal_can_only_get_so_sharp() -> void:
	var game := _game()
	var mine: MineRules = game.area("mine")
	game.bag.add(Bag.GOLD, 100_000_000)
	while MineBench.sharpen(mine):
		pass
	check_equal(mine.pickaxe.sharpened, 5, "your first pickaxe")
	game.gear.add("copper_pickaxe")
	while MineBench.sharpen(mine):
		pass
	check_equal(mine.pickaxe.sharpened, 9, "copper")
	check_equal(mine.pickaxe.power(), 15, "copper at its best")
	mine.pickaxe.sharpened = 11  # from before there were metals
	check(not mine.pickaxe.can_sharpen() and mine.pickaxe.power() == 18, "you never lose what you had")


func test_while_you_are_away() -> void:
	var game := _game()
	var shop := _shop(game)
	game.bag.add("copper_ore", 40)
	game.bag.add("coal", 20)
	game.bag.add("copper_bar", 8)
	shop.furnace.fill("copper_bar", 20)
	shop.anvil.make("copper_pickaxe")
	game.seen = 1000.0
	var told := game.play_until(1000.0 + 3600.0)
	check_equal(told.areas.size(), 1, "only the Workshop did something")
	check(told.areas[0].items.copper_bar == 20 and told.areas[0].story.ready == ["copper_pickaxe"], "bars, and the pickaxe")
	check_equal(AwayReport.ores_in(told), 0, "bars are no ore")
	var later := AwayReport.merge(JSON.parse_string(JSON.stringify(told)), {"seconds": 9.0, "counted": 9.0, "areas": [
		{"id": "workshop", "title": "", "items": {"copper_bar": 1}, "story": {"ready": "bronze_gear"}}]})
	check(int(later.areas[0].items.copper_bar) == 21 and later.areas[0].story.ready == ["copper_pickaxe", "bronze_gear"], "two times away in one, also from an older version")
	check_equal(shop.anvil.take(), "copper_pickaxe", "still on the anvil")


func test_only_gear_is_told_too() -> void:
	var game := _game()
	game.bag.add("copper_bar", 8)
	_shop(game).anvil.make("copper_pickaxe")
	game.seen = 1000.0
	check_equal(game.play_until(2000.0).areas.size(), 1, "also without bars")


func test_saved() -> void:
	var game := _game()
	var shop := _shop(game)
	game.bag.add("copper_ore", 40)
	game.bag.add("coal", 20)
	game.bag.add("copper_bar", 8)
	shop.furnace.fill("copper_bar", 4)
	shop.anvil.make("copper_pickaxe")
	Clock.advance(game.areas, 30.0)
	var loaded := _game(false)
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var other := _shop(loaded)
	check(other.is_open() and other.furnace.left() == 3 and is_equal_approx(other.anvil.ready_in(), 60.0), "everything goes on")
	Clock.advance(loaded.areas, 100.0)
	check(other.anvil.take() == "copper_pickaxe" and loaded.bag.amount("copper_bar") == 4, "and gets done")
	other.from_data({})
	check(not other.furnace.is_busy() and other.anvil.making() == "", "an old save")


func test_all_that_can_be_made() -> void:
	var shop := _shop(_game())
	for id: String in shop.furnace.makes():
		check(Content.file("items").has(id), "%s is an item" % id)
	for id: String in shop.gears():
		check(GearPicture.of(id) != null, "%s has a picture" % id)
		for item: String in shop.gear_data(id).needs:
			check(Content.file("items").has(item), "%s is an item" % item)
	for metal: Dictionary in AreaList.content("mine").metals.slice(1):
		check(metal.gear in shop.gears(), "%s can be forged" % metal.gear)
	check(AreaList.content("mine").deep_gate.gear in shop.gears(), "what the next gate needs")
