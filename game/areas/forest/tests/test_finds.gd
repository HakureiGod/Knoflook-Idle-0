extends TestCase
## Day and night, the plants you pick, and the meals you cook with them.

const DAY := 1200.0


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


func test_day_and_night() -> void:
	var day := ForestDay.new()
	check(not day.is_night(), "it starts in the morning")
	var turns: Array[bool] = []
	day.turned.connect(func(is_night: bool) -> void: turns.append(is_night))
	day.run(day.seconds_to_turn())
	check(day.is_night() and turns == [true], "then it is night")
	check_equal(day.time, 780.0, "after 13 minutes")
	day.run(day.seconds_to_turn())
	check(not day.is_night() and turns == [true, false] and day.time < 0.01, "and morning again, 7 minutes later")
	day.time = 400.0
	check_equal(day.darkness(), 0.0, "bright in the middle of the day")
	day.time = 1000.0
	check_equal(day.darkness(), 1.0, "dark in the middle of the night")


func test_it_never_jumps() -> void:
	var day := ForestDay.new()
	var before := day.darkness()
	for second: int in int(DAY) * 2:
		day.run(1.0)
		check(absf(day.darkness() - before) < 0.03, "slowly at %d" % second)
		before = day.darkness()


func test_plants_stand_where_you_can_walk() -> void:
	var forest: ForestRules = _game().area("forest")
	_open_paths(forest)
	var spots := forest.plants.spots()
	check(spots.size() > 150, "%d places" % spots.size())
	for spot: Vector2 in spots:
		check(forest.paths().can_stand(spot), "you can stand at %s" % spot)
		check(not forest.paths().way(forest.start(), spot).is_empty(), "and walk to it")


func test_none_behind_a_closed_path() -> void:
	var forest: ForestRules = _game().area("forest")
	check_equal(forest.plants.most(), 4, "a few on your camp")
	check_equal(forest.plants.all.size(), 4, "from the start")
	for time: int in 40:
		forest.plants.grow("herb")
	for plant: Dictionary in forest.plants.all:
		check(plant.at.y > 78.0, "%s is on your side" % plant.at)
	_open_paths(forest)
	check_equal(forest.plants.most(), 10, "more with everything open")


func test_you_walk_there_and_pick_it() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var you := ForestYou.new(forest)
	forest.plants.all.clear()
	forest.plants.grow("herb")
	var plant: Dictionary = forest.plants.all[0]
	var took: Array[int] = []
	you.took.connect(func(_plant: Dictionary, count: int) -> void: took.append(count))
	you.go_pick(plant)
	check(you.is_walking(), "you walk")
	var seconds := 0.0
	while took.is_empty() and seconds < 20.0:
		you.pass_time(0.02)
		seconds += 0.02
	check_equal(took, [2] as Array[int], "you have it")
	check(you.at.distance_to(plant.at) < 1.6, "from close by")
	check_equal(game.bag.amount("herb"), 2, "in your bag")
	check(forest.plants.all.is_empty(), "and it is gone")
	check_equal(forest.plants.pick(plant), 0, "only once")


func test_you_can_change_your_mind() -> void:
	var forest: ForestRules = _game().area("forest")
	var you := ForestYou.new(forest)
	var plant: Dictionary = forest.plants.all[0]
	you.go_pick(plant)
	you.pass_time(0.1)
	you.walk_to(forest.start())
	for step: int in 600:
		you.pass_time(0.02)
	check(plant in forest.plants.all and not you.is_picking(), "it still stands there")


func test_new_ones_grow() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	forest.plants.all.clear()
	Clock.advance(game.areas, 70.0)
	check(forest.plants.all.size() >= 1, "one within a minute or so")
	Clock.advance(game.areas, 400.0)
	check_equal(forest.plants.all.size(), 4, "until there are enough")


func test_the_night_has_its_own() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	forest.plants.grow("goldleaf")
	forest.day.run(forest.day.seconds_to_turn())
	var kinds := forest.plants.all.map(func(plant: Dictionary) -> String: return plant.kind)
	check(kinds.count("glowcap") >= 3, "glowcaps open")
	check("goldleaf" not in kinds and "berries" not in kinds, "and others close")
	forest.day.run(forest.day.seconds_to_turn())
	kinds = forest.plants.all.map(func(plant: Dictionary) -> String: return plant.kind)
	check("glowcap" not in kinds, "in the morning they are gone")


func test_a_rare_one_now_and_then() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var rare := [0]
	forest.plants.grew.connect(func(plant: Dictionary) -> void: rare[0] += int(ForestPlants.is_rare(plant.kind)))
	for minute: int in 1200:  # you pick everything for 20 hours
		forest.plants.all.clear()
		Clock.advance(game.areas, 60.0)
	check(rare[0] > 15 and rare[0] < 130, "%d in 20 hours" % rare[0])


func test_workers_bring_some() -> void:
	var game := _game()
	var who := Crew.make(1, 4)[0]
	who.job = "forest"
	game.crew.add(who)
	game.play_until(1000.0 + 600.0)
	var plants := ["herb", "berries", "mushroom"]
	var count := func() -> int: return plants.reduce(func(sum: int, item: String) -> int: return sum + game.bag.amount(item), 0)
	check_equal(count.call(), 0, "not after ten minutes")
	var report := game.play_until(1600.0 + 8.0 * 3600.0)
	check_equal(count.call(), 8, "a few after a night")
	check(report.areas.any(func(area: Dictionary) -> bool: return area.id == "forest" and area.items.keys().any(func(item: String) -> bool: return item in plants)), "and you are told")
	check_equal(game.bag.amount("glowcap") + game.bag.amount("goldleaf"), 0, "the special ones are for you")


func test_cooking() -> void:
	var game := _game()
	var meals := game.meals
	check(not meals.cook("herb_soup"), "nothing without plants")
	game.bag.add("herb", 12)
	game.bag.add("berries", 20)
	check(meals.cook("herb_soup"), "soup")
	check_equal([game.bag.amount("herb"), game.bag.amount("berries")], [8, 18], "it takes what it needs")
	check_equal(meals.percent(Meals.CHOP), 30, "and helps")
	meals.cook("herb_soup")
	check_equal(meals.left, 1200.0, "more of it helps longer")
	meals.cook("herb_soup")
	game.bag.add("herb", 4)
	check(meals.is_enough("herb_soup") and not meals.can_cook("herb_soup"), "until you have enough")
	meals.cook("berry_jam")
	check(meals.now == "berry_jam" and meals.percent(Meals.CHOP) == 0 and meals.left == 600.0, "another one takes its place")
	check_equal(game.book.more(Book.EXPERIENCE, 100), 120, "more experience")
	meals.pass_time(601.0)
	check(meals.now == "" and game.book.more(Book.EXPERIENCE, 100) == 100, "and then it is over")


func test_a_meal_makes_you_chop_harder() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	var damage: Array[float] = []
	forest.hit.connect(func(what: Dictionary) -> void: damage.append(what.damage))
	var oak := forest.trees_in("camp")[0]
	forest.chop(oak, 1.0)
	game.bag.add("herb", 4)
	game.bag.add("berries", 2)
	game.meals.cook("herb_soup")
	forest.chop(oak, 1.0)
	check(is_equal_approx(damage[1], damage[0] * 1.3), "30% harder")


func test_tea_for_the_workers() -> void:
	var game := _game()
	var two := Crew.make(2, 4)
	game.crew.add(two[0])
	var plain := two[0].speed()
	game.bag.add("moonflower", 1)
	game.bag.add("glowcap", 2)
	game.meals.cook("moon_tea")
	check(is_equal_approx(two[0].speed(), plain * 1.3), "faster")
	game.crew.add(two[1])
	check_equal(two[1].fed, 30, "who comes later, too")
	game.play_until(1000.0 + 3600.0)
	check_equal(game.meals.left, 900.0, "it waits while you are away")
	check_equal(two[0].fed, 30, "and goes on after that")
	game.meals.pass_time(900.0)
	check(is_equal_approx(two[0].speed(), plain), "and then it is over")


func test_saved() -> void:
	var game := _game()
	var forest: ForestRules = game.area("forest")
	forest.day.run(800.0)
	game.bag.add("mushroom", 3)
	game.bag.add("herb", 2)
	game.meals.cook("mushroom_stew")
	game.meals.pass_time(60.0)
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var other: ForestRules = loaded.area("forest")
	check(is_equal_approx(other.day.time, 800.0) and other.day.is_night(), "the time")
	check_equal(other.plants.to_data(), forest.plants.to_data(), "the plants")
	check_equal(loaded.meals.to_data(), {"now": "mushroom_stew", "left": 540.0}, "the meal")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.to_data()))
	old.erase("meals")
	old.areas.forest.erase("day")
	old.areas.forest.erase("plants")
	var before := _game()
	before.from_data(old)
	check(not before.area("forest").day.is_night() and before.area("forest").plants.all.size() == 4, "a save from before there were plants")


func test_every_meal_is_whole() -> void:
	for id: String in Meals.ids():
		var data := Meals.data(id)
		check(Art.picture(data.picture) != null and data.text.length() < 60 and not data.gives.is_empty(), "%s" % id)
		for item: String in data.needs:
			check(not Content.item(item).is_empty(), "%s exists" % item)
