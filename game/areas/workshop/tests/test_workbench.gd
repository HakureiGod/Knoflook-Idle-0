extends TestCase
## The workbench: your axes, the handles, the sled, and what older saves had on the Anvil.


func _game(level := 10, is_forest_open := true) -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	game.gear.add(MineForge.ANVIL)
	if is_forest_open:
		game.book.add_trophy("gatekeeper", 60.0)
		game.book.add_trophy("mirror_golem", 80.0)
	game.skills.add("crafting", Skills.total_for(level))
	for item: String in ["copper_bar", "bronze_bar", "iron_bar", "oak_plank", "oak_beam", "blue_oak_plank", "blue_oak_beam", "oak_log", "blue_oak_log"]:
		game.bag.add(item, 200)
	game.bag.add(Bag.GOLD, 20000)
	return game


func _bench(game: Game) -> WorkshopBench:
	return (game.area("workshop") as WorkshopRules).workbench


func _make(game: Game, id: String) -> void:
	check(_bench(game).make(id), "start %s" % id)
	Clock.advance(game.areas, float(Gear.data(id).seconds) + 1.0)
	check_equal(_bench(game).take(), id, "made")


func test_everything_can_be_made() -> void:
	var game := _game()
	for id: String in _bench(game).gears():
		_make(game, id)
	check(not game.area("workshop").anvil.makes("sled") and _bench(game).makes("crew_iron_axe"), "each in its own place")
	for data: Dictionary in _bench(game).gears().map(Gear.data):
		check(_bench(game).tabs().any(func(tab: Dictionary) -> bool: return tab.id == data.kind), "%s has a tab" % data.name)


func test_it_asks_for_crafting_and_the_one_before() -> void:
	var game := _game(1)
	var bench := _bench(game)
	check(bench.missing_level("copper_axe") == 2 and not bench.make("copper_axe"), "too low")
	check(bench.make("crew_copper_axe"), "the first one asks for nothing")
	var before := game.skills.experience("crafting")
	Clock.advance(game.areas, 121.0)
	check(game.skills.experience("crafting") > before, "you learn from it")
	game = _game()
	check(_bench(game).missing_before("iron_axe") == "bronze_axe" and not _bench(game).can_make("iron_axe"), "in order")
	check(_bench(game).shown("yours") == (["sled", "copper_axe"] as Array[String]), "you see the next one")


func test_both_benches_work_at_the_same_time() -> void:
	var game := _game()
	var shop: WorkshopRules = game.area("workshop")
	check(shop.anvil.make("copper_pickaxe") and shop.workbench.make("sled"), "both")
	shop.start_counting()
	Clock.advance(game.areas, 7200.0)
	var story := shop.stop_counting()
	check("sled" in story.ready and "copper_pickaxe" in story.ready, "both are told")


func test_a_new_axe_starts_without_sharpness() -> void:
	var game := _game()
	var axe: ForestAxe = game.area("forest").axe
	var last := 0.0
	for id: String in ["copper_axe", "bronze_axe", "iron_axe"]:
		while axe.can_sharpen():
			check(axe.sharpen(game.bag), "sharper")
		last = axe.power()
		_make(game, id)
		check(axe.sharpened == 0 and axe.power() > last, "%s is better at once" % id)
		game.bag.add(Bag.GOLD, 100000)
	axe.sharpen(game.bag)
	var loaded := Game.new()
	for id: String in AreaList.ids():
		loaded.add_area(AreaList.make_rules(id))
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var again: ForestAxe = loaded.area("forest").axe
	check(again.sharpened == 1 and is_equal_approx(again.power(), axe.power()), "saved")


func test_better_handles() -> void:
	var game := _game()
	var pickaxe: MinePickaxe = game.area("mine").pickaxe
	pickaxe.sharpened = 9
	pickaxe.make("light")
	var speed := pickaxe.speed()
	_make(game, "oak_light")
	check(pickaxe.speed() > speed and pickaxe.wood() == "oak", "the one on your pickaxe gets better at once")
	speed = pickaxe.speed()
	_make(game, "blue_light")
	check(pickaxe.speed() > speed and pickaxe.wood() == "blue_oak", "and once more")
	pickaxe.make("long")
	var power := pickaxe.power()
	_make(game, "oak_long")
	check(pickaxe.reach() == 2 and pickaxe.power() > power and pickaxe.part("long").slot == "handle", "still reaches 2 away")
	check(not pickaxe.is_made("heavy"), "you don't have that one")
	pickaxe.wear("handle", "")
	check(pickaxe.power() == power and pickaxe.wood() == "", "the old handle does nothing")


func test_the_sled() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var tree: int = forest.trees_in(forest.clearings()[0].id)[0]
	var log_id: String = forest.tree_data(tree).log
	var plain := int(forest.tree_data(tree).logs)
	_make(game, "sled")
	var before := game.bag.amount(log_id)
	while forest.is_standing(tree):
		forest.chop(tree, 1.0)
	check_equal(game.bag.amount(log_id) - before, plain + 1, "one more")
	check("sled" not in _bench(game).gears().filter(_bench(game).can_make), "only one")


func test_what_an_old_save_had_on_the_anvil() -> void:
	for id: String in ["copper_pickaxe", "crew_copper_axe"]:
		var shop: WorkshopRules = _game().area("workshop")
		shop.from_data({"gear": id, "gear_in": 30.0})
		var is_wood := id == "crew_copper_axe"
		check(shop.workbench.making() == (id if is_wood else "") and shop.anvil.making() == ("" if is_wood else id), "%s goes on where it belongs" % id)


func test_the_sled_follows_and_fills() -> void:
	var sled := ForestSled.new(Vector2(5.0, 5.0), func(_look: ShaderMaterial) -> void: pass)
	sled.follow(Vector2(9.0, 5.0))
	check(is_equal_approx(sled.at.distance_to(Vector2(9.0, 5.0)), ForestSled.BEHIND), "on its rope")
	for number: int in 9:
		sled.load_log("oak_log")
	check(sled.count() == ForestSled.MOST, "full")
	sled.unload()
	check(sled.count() == 0, "empty")
	sled.free()
