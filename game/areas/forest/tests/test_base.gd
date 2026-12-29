extends TestCase
## Your camp: building, what each level does for the other areas, the third Worker, and walking around the buildings.


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	game.book.add_trophy("gatekeeper", 60.0)
	game.book.add_trophy("mirror_golem", 80.0)
	return game


func _build(game: Game, id: String, times := 1) -> void:
	for time: int in times:
		for item: String in game.base.cost(id):
			game.bag.add(item, int(game.base.cost(id)[item]))
		check(game.base.build(id), "start %s" % id)
		Clock.advance(game.areas, 9.0)


func test_building_every_level() -> void:
	for id: String in Base.ids():
		var game := _game()
		check(not game.base.can_build(id) and not game.base.build(id), "not for nothing")
		for item: String in game.base.cost(id):
			game.bag.add(item, int(game.base.cost(id)[item]))
		check(game.base.build(id) and not game.base.build(id), "once at a time")
		for item: String in Base.data(id).levels[0].cost:
			check_equal(game.bag.amount(item), 0, "paid %s" % item)
		check(game.base.level(id) == 0 and game.base.is_building(id), "not ready")
		Clock.advance(game.areas, 9.0)
		check(game.base.level(id) == 1 and not game.base.is_building(id), "ready")
		_build(game, id, 2)
		check(game.base.is_highest(id) and game.base.cost(id).is_empty() and not game.base.can_build(id), "the highest")
		for level: int in [1, 2, 3]:
			check(Art.picture("%s_%d" % [id, level]) != null and BaseWindow.does(id, level) != "", "a picture and a text")


func test_what_the_storehouse_does() -> void:
	var game := _game()
	var events: MineEvents = game.area("mine").events
	var forest: ForestRules = game.area("forest")
	check(events.most_waiting() == 5 and game.away_limit() == 8 * 3600.0 and forest.log_limits() == ([100, 250, 1000, 0] as Array[int]), "as it was")
	var last_waiting := 5
	var last_hours := 8 * 3600.0
	for level: int in 3:
		_build(game, Base.STOREHOUSE)
		check(events.most_waiting() > last_waiting and game.away_limit() > last_hours, "more with level %d" % (level + 1))
		check_equal(forest.log_limits().size(), 5 + level, "one more limit")
		check_equal(forest.log_limits()[-1], 0, "never stays the last")
		last_waiting = events.most_waiting()
		last_hours = game.away_limit()
	game.seen = 1000.0
	var told := game.play_until(1000.0 + 40.0 * 3600.0)
	check_equal(told.counted, 14 * 3600.0, "so long and no longer")


func test_the_third_worker() -> void:
	var game := _game()
	var people := Crew.make(3, 4)
	game.crew.add(people[0])
	game.crew.add(people[1])
	game.crew.at_home.append(people[2])
	var forest: ForestRules = game.area("forest")
	check(game.base.rooms() == 2 and not forest.can_ask() and not forest.ask(0), "no bed")
	_build(game, Base.BARRACKS)
	check(forest.can_ask() and forest.ask(0), "a bed")
	check(game.crew.workers.size() == 3 and people[2].job == "forest" and game.crew.at_home.is_empty(), "works with you")
	check(not forest.can_ask(), "nobody is left")
	game.crew.at_home.append(Crew.make(1, 9)[0])
	check(not forest.ask(0), "full")


func test_it_is_saved_also_half_built() -> void:
	var game := _game()
	_build(game, Base.STOREHOUSE)
	for item: String in game.base.cost(Base.BARRACKS):
		game.bag.add(item, 1000)
	game.base.build(Base.BARRACKS)
	Clock.advance(game.areas, 3.0)
	var loaded := Game.new()
	for id: String in AreaList.ids():
		loaded.add_area(AreaList.make_rules(id))
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check(loaded.base.level(Base.STOREHOUSE) == 1 and loaded.base.is_building(Base.BARRACKS), "as you left it")
	Clock.advance(loaded.areas, 6.0)
	check_equal(loaded.base.level(Base.BARRACKS), 1, "and it goes on")
	loaded.from_data({})
	check_equal(loaded.base.level(Base.STOREHOUSE), 0, "an old save has no buildings")


func test_you_walk_around_them() -> void:
	var forest: ForestRules = _game().area("forest")
	for id: String in Base.ids():
		check(not forest.paths().can_stand(ForestCamp.place(id) - Vector2(0.0, 0.8)), "not through the %s" % id)
		check(forest.paths().can_stand(ForestCamp.door(id)), "but to its door")
		check(not forest.paths().way(forest.start(), ForestCamp.door(id)).is_empty(), "from where you start")
	for tree: int in forest.trees_in("camp"):
		check(not forest.way_to_tree(forest.start(), tree).is_empty(), "every tree can still be chopped: %s" % forest.trees[tree].id)
		for id: String in Base.ids():
			check(not ForestCamp.area(id).grow(0.8).has_point(forest.trees[tree].foot), "no tree in a building")


func test_the_piles_grow() -> void:
	var game := _game()
	var camp := ForestCamp.new(game.base, game.bag, func(_look: ShaderMaterial) -> void: pass)
	var last := 0
	for count: int in [1, 40, 250, 2000]:
		game.bag.add("oak_log", count)
		var things := camp.things_on(["oak_log", "blue_oak_log"])
		check(things.size() > last and things.size() <= 10, "more: %d" % things.size())
		last = things.size()
	game.bag.add("blue_oak_log", 1)
	check("oak_log" in camp.things_on(["blue_oak_log", "oak_log"]) and "blue_oak_log" in camp.things_on(["blue_oak_log", "oak_log"]), "both kinds")
	camp.free()
