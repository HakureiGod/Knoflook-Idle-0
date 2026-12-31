extends TestCase
## The Willow marsh: the bridge that leads to it, wading, the rhythm of a willow, and Workers there.

const STEP := 0.02
const IN_THE_MEADOW := Vector2(57.0, 20.0)


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	return game


## With everything before the bridge open.
func _forest() -> ForestRules:
	var forest: ForestRules = _game().area("forest")
	forest.skills.add("woodcutting", Skills.total_for(10))
	for tree: int in forest.trees.size():
		if forest.is_fallen(tree):
			forest.chop(tree, 999.0)
	return forest


func _build(forest: ForestRules) -> void:
	for item: String in forest.bridge.cost():
		forest.bag.add(item, int(forest.bridge.cost()[item]))
	forest.bridge.repair()
	forest.run(forest.bridge.left)


func _gets_to(forest: ForestRules, place: Vector2) -> bool:
	var way := forest.paths().way(ForestVisits.new(forest, null).door(ForestBridge.ID), place)
	return not way.is_empty() and way[-1].distance_to(place) < 1.0


func _tree(forest: ForestRules, kind: String) -> int:
	return forest.trees.find_custom(func(tree: Dictionary) -> bool: return tree.kind == kind)


func test_the_bridge_asks_for_wood_and_a_level() -> void:
	var forest: ForestRules = _game().area("forest")
	for item: String in forest.bridge.cost():
		forest.bag.add(item, 100)
	check(not forest.bridge.can_repair(), "not without the level")
	forest.skills.add("woodcutting", Skills.total_for(10))
	check(forest.bridge.can_repair() and forest.bridge.repair(), "now it can")
	check_equal(forest.bag.amount("oak_plank"), 100 - int(forest.bridge.cost().oak_plank), "it took the planks")
	check(not forest.bridge.repair(), "only once")
	check(not forest.is_clearing_open("meadow"), "not at once")
	forest.run(forest.seconds_to_next())
	while forest.bridge.is_building():
		forest.run(maxf(0.01, forest.seconds_to_next()))
	check(forest.bridge.is_whole and forest.is_clearing_open("meadow") and forest.is_clearing_open("mist"), "and then all of it is open")


func test_nobody_crosses_a_broken_bridge() -> void:
	var forest := _forest()
	var spots := Array(forest.plants.spots())
	check(not _gets_to(forest, IN_THE_MEADOW), "closed")
	check(spots.filter(forest.plants.is_reached).all(func(at: Vector2) -> bool: return at.x < 39.0), "no plants or animals there")
	_build(forest)
	check(_gets_to(forest, IN_THE_MEADOW), "open")
	for clearing: Dictionary in forest.clearings():
		var middle := Vector2(clearing.middle[0], clearing.middle[1])
		check(forest.paths().can_stand(middle) and _gets_to(forest, middle), "the middle of %s" % clearing.id)
	check(spots.filter(forest.plants.is_reached).any(func(at: Vector2) -> bool: return at.x > 39.0), "and things grow there")
	for y: float in [19.2, 21.8]:
		check(not forest.paths().can_stand(Vector2(37.5, y)), "not beside the planks")


func test_every_spot_can_be_reached() -> void:
	var forest := _forest()
	_build(forest)
	var spots := forest.plants.spots()
	for number: int in range(0, spots.size(), 7):
		check(_gets_to(forest, spots[number]), "%s" % spots[number])


func test_the_bridge_is_saved() -> void:
	var forest := _forest()
	for item: String in forest.bridge.cost():
		forest.bag.add(item, 100)
	forest.bridge.repair()
	forest.run(1.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(forest.to_data()))
	var loaded: ForestRules = _game().area("forest")
	loaded.from_data(data)
	check(loaded.bridge.is_building() and is_equal_approx(loaded.bridge.left, forest.bridge.left), "halfway")
	loaded.run(60.0)
	var again: ForestRules = _game().area("forest")
	again.from_data(JSON.parse_string(JSON.stringify(loaded.to_data())))
	check(again.bridge.is_whole and _gets_to(again, IN_THE_MEADOW), "and whole")
	data.erase("bridge")
	again.from_data(data)
	check(not again.bridge.is_whole and not again.bridge.is_building(), "broken in a save from before")


func test_wading_is_slower() -> void:
	var forest := _forest()
	_build(forest)
	var times: Array[float] = []
	for letter: String in [",", GroundMap.SHALLOW]:
		var found := Vector2.ZERO
		for row: int in range(36, 60):
			for column: int in range(60, 90):
				var is_all := range(5).all(func(away: int) -> bool: return forest.map.ground_at(column + away, row) == letter)
				var from := Vector2(column + 0.5, row + 0.5)
				if found == Vector2.ZERO and is_all and forest.paths().is_clear(from, from + Vector2(4.0, 0.0)) and forest.paths().can_stand(from):
					found = from
		check(found != Vector2.ZERO, "there is a stretch of %s" % letter)
		var you := ForestYou.new(forest)
		you.at = found
		you.walk_to(found + Vector2(4.0, 0.0))
		var seconds := 0.0
		while you.is_walking() and seconds < 20.0:
			you.pass_time(STEP)
			seconds += STEP
		times.append(seconds)
	check(times[1] > times[0] * 1.4 and times[1] < times[0] * 2.0, "%.2f and %.2f seconds" % times)


func test_a_willow_has_a_rhythm() -> void:
	var forest := _forest()
	_build(forest)
	var you := ForestYou.new(forest)
	var willow := _tree(forest, "willow")
	you.at = forest.trees[willow].foot + Vector2(ForestRules.BESIDE, ForestRules.IN_FRONT)
	you.go_chop(willow)
	while not you.is_chopping:
		you.pass_time(STEP)
	var lasts: Array[float] = []
	for number: int in 4:
		lasts.append(you.swing.seconds())
		while not you.swing.is_flashing():
			you.pass_time(STEP)
		you.swing.tap()
	check(lasts[1] < lasts[0] and lasts[2] > lasts[0] and lasts[3] == lasts[0], "faster, slower, and again: %s" % [lasts])
	you.go_chop(_tree(forest, "oak"))
	while not you.is_chopping:
		you.pass_time(STEP)
	check_equal(you.swing.beats, [1.0], "an oak has a steady one")


func test_a_worker_chops_willows() -> void:
	var forest := _forest()
	var worker := Crew.make(1, 2)[0]
	worker.wears.axe = "crew_copper_axe"
	worker.job = ForestHelpers.AREA
	forest.crew.add(worker)
	_build(forest)
	check_equal(forest.kinds_in("mist")[0], "silver_willow", "the special ones first")
	check("oak" not in forest.kinds_in("meadow"), "no oaks there")
	forest.helpers.tell(worker, "clearing", "lake")
	forest.helpers.tell(worker, "tree", "willow")
	var before := forest.bag.amount("willow_log")
	var seconds := 0.0
	var waded := false
	while seconds < 400.0:
		forest.begin()
		var step := clampf(forest.seconds_to_next(), 0.001, 0.1)
		forest.run(step)
		seconds += step
		waded = waded or forest.is_wading(forest.helpers.shown(worker).at)
	check(forest.bag.amount("willow_log") > before, "willow logs, waded: %s" % waded)


func test_the_light_changes_on_the_way() -> void:
	var moods := ForestMoods.new(AreaList.content("forest").look)
	var forest: Vector3 = moods.at(Vector2(20.0, 100.0)).shade
	var meadow: Vector3 = moods.at(IN_THE_MEADOW).shade
	var mist: Vector3 = moods.at(Vector2(57.0, 84.0)).shade
	check(meadow.x > forest.x and mist.x < meadow.x, "sunny in the meadow, darker in the mist")
	check(moods.at(Vector2(39.0, 20.0)).shade.x > forest.x and moods.at(Vector2(39.0, 20.0)).shade.x < meadow.x, "in between at the bridge")
