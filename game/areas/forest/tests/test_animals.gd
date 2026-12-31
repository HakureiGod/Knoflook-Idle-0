extends TestCase
## The animals you sneak up to, the golden deer, the ruins and the shrine.

const STEP := 0.05
const State := ForestAnimals.State


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	game.book.add_trophy("mirror_golem", 80.0)
	game.seen = 1000.0
	return game


func _open_paths(forest: ForestRules) -> void:
	forest.skills.add("woodcutting", Skills.total_for(10))
	for tree: int in forest.trees.size():
		if forest.is_fallen(tree):
			forest.chop(tree, 999.0)
	forest.bridge.left = 0.1
	forest.bridge.run(0.2)


## Walks up to the animal. careful: stands still when it looks. Returns if you got the gift.
func _sneak(forest: ForestRules, you: ForestYou, careful: bool) -> bool:
	var got := [false]
	forest.animals.gave.connect(func(_item: String, _count: int, _is_new: bool, _full: String) -> void: got[0] = true)
	for step: int in 1200:
		if forest.animals.now.is_empty() or got[0]:
			break
		var animal := forest.animals.now
		var is_near := forest.animals.is_near(you.at)
		you.pace = 0.45 if is_near else 1.0
		if careful and is_near and animal.state != State.EATS:
			you.stand_still()
		elif animal.state != State.COMES:
			you.walk_to(animal.at)
		you.pass_time(STEP)
		forest.animals.pass_time(STEP, you)
	return got[0]


func test_walk_when_it_eats() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var you := ForestYou.new(forest)
	you.at = Vector2(19, 104)
	var worked := 0
	for time: int in 10:
		you.stand_still()
		forest.animals.come("deer", you.at)
		worked += int(_sneak(forest, you, true))
	check_equal(worked, 10, "it always works when you are careful")
	check_equal(game.bag.amount("antler"), 10, "a gift each time")
	check(game.book.has("friend_deer") and game.book.count("friends") == 1, "a friend in your book")


func test_it_runs_when_you_dont_stop() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var you := ForestYou.new(forest)
	you.at = Vector2(19, 104)
	var worked := 0
	for time: int in 10:
		you.stand_still()
		forest.animals.come("deer", you.at)
		worked += int(_sneak(forest, you, false))
	check(worked <= 3, "%d of 10 when you just walk" % worked)


func test_it_leaves_when_you_only_wait() -> void:
	var forest: ForestRules = _game().area("forest")
	var you := ForestYou.new(forest)
	forest.animals.come("rabbit", you.at)
	you.at = forest.animals.now.goal + Vector2(4.0, 0.0)
	for step: int in 1000:
		if not forest.animals.now.is_empty():
			forest.animals.pass_time(0.1, you)
	check(forest.animals.now.is_empty(), "it goes on after a while")


func test_they_come_now_and_then() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var you := ForestYou.new(forest)
	var came := [0]
	forest.animals.came.connect(func() -> void: came[0] += 1)
	for step: int in 3600:
		forest.animals.pass_time(1.0, you)
	check(came[0] >= 8 and came[0] <= 15, "%d in an hour" % came[0])
	forest.day.time = 900.0
	for time: int in 6:
		forest.animals.come("", you.at)
		check(forest.animals.now.kind in ["fox", "hedgehog"], "others at night")


func test_the_golden_deer() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	_open_paths(forest)
	var you := ForestYou.new(forest)
	check(not forest.golden.start_when_due(you.at), "not at once")
	forest.run(6.0 * 3600.0)
	check(forest.golden.start_when_due(you.at), "after some hours")
	check(forest.golden.comes_in >= 30.0 * 3600.0, "and then not for days")
	var full: Array[String] = []
	forest.golden.arrived.connect(func(set_id: String) -> void: full.append(set_id))
	for step: int in 6000:
		if forest.golden.now.is_empty():
			break
		you.walk_to(forest.golden.now.at)
		you.pass_time(STEP)
		forest.golden.pass_time(STEP, you)
	check_equal(full.size(), 1, "it brings you there")
	check(not forest.golden.chest.is_empty() and forest.paths().can_stand(forest.golden.chest.at), "to a chest you can walk to")
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check(loaded.area("forest").golden.chest.at.is_equal_approx(forest.golden.chest.at), "it stays until you open it")
	var got: Dictionary = loaded.area("forest").golden.open_chest()
	check(got.size() >= 3 and loaded.bag.amount("gold") >= 500, "full of things")
	check(loaded.area("forest").golden.open_chest().is_empty(), "only once")


func test_the_news_stops_with_the_view() -> void:
	var forest: ForestRules = _game().area("forest")
	var news := ForestNews.new(null, forest, ForestYou.new(forest), null)
	check_equal(forest.animals.came.get_connections().size(), 1, "it listens")
	news.free()
	for heard: Signal in [forest.animals.came, forest.animals.startled, forest.animals.fled, forest.animals.gave, forest.golden.came,
			forest.golden.ran, forest.golden.gave_up, forest.golden.arrived]:
		check(heard.get_connections().is_empty(), "%s: nobody listens anymore" % heard.get_name())


func test_never_two_at_once() -> void:
	var forest: ForestRules = _game().area("forest")
	var you := ForestYou.new(forest)
	forest.golden.comes_in = 0.0
	forest.animals.come_soon()
	for step: int in 60:
		forest.animals.pass_time(1.0, you)
	check(not forest.golden.now.is_empty() and forest.animals.now.is_empty(), "only the golden deer")


func test_it_doesnt_wait_forever() -> void:
	var forest: ForestRules = _game().area("forest")
	var you := ForestYou.new(forest)
	forest.golden.start(you.at)
	you.at = Vector2(100, 100)
	for second: int in 100:
		forest.golden.pass_time(1.0, you)
	check(forest.golden.now.is_empty() and forest.golden.chest.is_empty() and forest.golden.comes_in <= 3600.0, "gone, and soon back")


func test_ruins() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var ruins := ForestPlaces.ids().filter(ForestPlaces.is_ruin)
	check_equal(ruins.size(), 3, "three of them")
	var got := forest.ruins.search(ruins[0])
	check(got.note == "note_1" and game.book.has("note_1") and got.count > 0, "a note and something else")
	check(forest.ruins.search(ruins[0]).is_empty(), "then it is empty")
	Clock.advance(game.areas, 1200.0)
	check(forest.ruins.has_find(ruins[0]), "and after a while there is something again")
	check_equal(forest.ruins.search(ruins[1]).note, "note_2", "the notes come in order")
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check(not loaded.area("forest").ruins.has_find(ruins[1]) and loaded.area("forest").ruins.has_find(ruins[2]), "saved")
	for time: int in 200:
		forest.ruins.fill()
		forest.ruins.search(ruins[0])
	check(game.book.is_full("notes") and game.book.percent(Book.CHOP) == 10, "all six help you chop")


func test_the_shrine() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var shrine := forest.shrine
	check(not shrine.repair() and not shrine.choose("oak"), "broken")
	game.bag.add("oak_plank", 40)
	game.bag.add("stone", 30)
	check(shrine.repair() and game.bag.amount("stone") == 0, "whole again")
	check(shrine.choose("oak") and game.meals.percent(Book.CHOP) == 25, "a blessing")
	check(not shrine.choose("stone"), "one a day")
	game.bag.add("herb", 4)
	game.bag.add("berries", 2)
	game.meals.cook("herb_soup")
	check_equal(game.meals.percent(Book.CHOP), 55, "together with a meal")
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check_equal(loaded.meals.percent(Book.CHOP), 55, "saved")
	Clock.advance(game.areas, 1200.0)
	check(shrine.blessing == "" and game.meals.percent(Book.CHOP) == 30, "over in the morning")
	check(shrine.choose("hands"), "and another one")
	var who := Crew.make(1, 4)[0]
	game.crew.add(who)
	check_equal(who.fed, 15, "for your Workers")


func test_the_mine_keeps_its_own_finds() -> void:
	var game := _game()
	for number: int in 60:
		var find := game.book.pick_missing(number * 31, true)
		check(not find.begins_with("friend_") and not find.begins_with("note_"), "%s is from the mine" % find)
		if find != "":
			game.book.add(find)
	check(not game.book.is_known("notes"), "a secret until the first one")


func test_you_can_reach_everything() -> void:
	var forest: ForestRules = _game().area("forest")
	_open_paths(forest)
	for id: String in ForestPlaces.ids():
		var door := ForestPlaces.place(id) + Vector2(0.0, ForestVisits.CHEST_AWAY)
		var way := forest.paths().way(forest.start(), door)
		check(not way.is_empty() and way[-1].is_equal_approx(door), "%s" % id)
	for tree: int in forest.trees.size():
		check(not forest.way_to_tree(forest.start(), tree).is_empty() or forest.is_fallen(tree), "tree %s" % forest.trees[tree].id)
