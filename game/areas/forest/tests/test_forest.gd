extends TestCase
## The Forest: the beat of the axe, trees that fall and grow back, the way around them, and when it opens.

const STEP := 0.02


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	return game


func _forest() -> ForestRules:
	var game := _game()
	game.book.add_trophy("mirror_golem", 80.0)
	return game.area("forest")


## Chops one tree until it falls, and returns the seconds it took.
func _chop(rules: ForestRules, taps: bool) -> float:
	var oak := _oak(rules)
	var you := ForestYou.new(rules, ForestPaths.new(rules.map, rules.start()))
	you.go_chop(oak)
	while not you.is_chopping:
		you.pass_time(STEP)
	var seconds := 0.0
	while rules.is_standing(oak) and seconds < 60.0:
		you.pass_time(STEP)
		seconds += STEP
		if taps and you.swing.share() > 0.6:
			you.swing.tap()
	return seconds


func test_it_opens_after_the_mirror_golem() -> void:
	var game := _game()
	check(not game.area("forest").is_open(), "closed")
	game.book.add_trophy("gatekeeper", 60.0)
	check(not game.area("forest").is_open(), "not after the first boss")
	game.book.add_trophy("mirror_golem", 80.0)
	check(game.area("forest").is_open() and game.unlocks.is_new("forest"), "open, and new")
	var old := game.to_data()
	old.unlocks = []
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(old)))
	check(loaded.area("forest").is_open(), "also when you beat it in an older version")


func test_the_clearing_is_whole() -> void:
	var rules := _forest()
	check(rules.map.errors.is_empty(), "map: %s" % [rules.map.errors])
	_open_paths(rules)
	var paths := ForestPaths.new(rules.map, rules.start())
	var you := ForestYou.new(rules, paths)
	for tree: int in rules.trees.size():
		you.go_chop(tree)
		if rules.is_fallen(tree):
			continue
		check_equal(you.tree, tree, "tree %d can be reached" % tree)
		var steps := 0
		while not you.is_chopping and steps < 2000:
			you.pass_time(STEP)
			check(_is_free(paths, you.at), "never through something solid")
			steps += 1
		check(you.is_chopping and you.at.distance_to(rules.trees[tree].foot) < 1.4, "beside tree %d" % tree)


func test_walking_ends_near_where_you_tapped() -> void:
	var rules := _forest()
	var paths := ForestPaths.new(rules.map, rules.start())
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var you := ForestYou.new(rules, paths)
	for number: int in 60:
		you.walk_to(Vector2(luck.randf_range(-3.0, 49.0), luck.randf_range(-3.0, 123.0)))
		var goal := you.goal()
		var steps := 0
		while you.is_walking() and steps < 3000:
			you.pass_time(STEP)
			steps += 1
		check(you.at.is_equal_approx(goal) and paths.can_stand(you.at), "you arrive")
		check(you.at.y > 78.0, "and stay before the closed path")


func test_good_timing_is_faster() -> void:
	var slow := _chop(_forest(), false)
	var fast := _chop(_forest(), true)
	check(slow > 7.5 and slow < 8.5, "about 8 seconds by itself: %.1f" % slow)
	check(fast > 2.5 and fast < 5.0, "about half of that with good timing: %.1f" % fast)


func test_a_row_and_a_miss() -> void:
	var content: Dictionary = AreaList.content("forest").swing
	var swing := ForestSwing.new(content)
	var seen: Array[Array] = []
	swing.struck.connect(func(times: float, is_good: bool, is_big: bool) -> void: seen.append([times, is_good, is_big]))
	for number: int in int(content.row):
		swing.pass_time(0.6)
		swing.tap()
	check_equal(seen.map(func(one: Array) -> bool: return one[2]), [false, false, false, false, true], "the fifth is big")
	check(seen[1][0] > seen[0][0] and seen[4][0] > seen[3][0], "harder and harder")
	swing.pass_time(0.6)
	swing.tap()
	check_equal(swing.row, 1, "a new row")
	swing.pass_time(0.2)
	swing.tap()
	check_equal(swing.row, 0, "too early ends it")
	swing.pass_time(0.4)
	swing.tap()
	check(not seen[-1][2] and seen.size() == 6, "and this swing can't be good any more")
	swing.pass_time(0.5)
	check(seen.size() == 7 and not seen[-1][1], "it comes down by itself")


func test_a_big_swing_hits_the_trees_beside_it() -> void:
	var rules := _forest()
	var oak := _oak(rules)
	rules.trees[oak + 1].foot = rules.trees[oak].foot + Vector2(2.0, 0.0)
	rules.trees[oak + 2].foot = rules.trees[oak].foot + Vector2(9.0, 0.0)
	rules.chop(oak, 1.0)
	check_equal(rules.health_share(oak + 1), 1.0, "a plain one doesn't")
	rules.chop(oak, 3.0, true)
	check(rules.health_share(oak + 1) < 1.0 and rules.health_share(oak + 2) == 1.0, "only close by")


func test_a_tree_gives_logs_and_grows_back() -> void:
	var rules := _forest()
	var oak := _oak(rules)
	for times: int in 8:
		rules.chop(oak, 1.0)
	check(not rules.is_standing(oak) and rules.bag.amount("oak_log") == 3, "three logs")
	check(rules.skills.experience("woodcutting") > 0, "you learn")
	rules.chop(oak, 9.0)
	check_equal(rules.bag.amount("oak_log"), 3, "a stump gives nothing")
	var areas: Array[AreaRules] = [rules]
	Clock.advance(areas, 91.0)
	check_equal(rules.trees[oak].stage, ForestRules.Stage.YOUNG, "a young tree")
	Clock.advance(areas, 90.0)
	check(rules.is_standing(oak) and rules.health_share(oak) == 1.0, "big again")
	rules.chop(oak, 8.0)
	Clock.advance(areas, 8.0 * 3600.0)
	check(rules.is_standing(oak), "also while you are away")


func test_a_fallen_tree_closes_the_path() -> void:
	var rules := _forest()
	var paths := ForestPaths.new(rules.map, rules.start())
	var you := ForestYou.new(rules, paths)
	var fallen := range(rules.trees.size()).filter(rules.is_fallen)
	check_equal(fallen.size(), 2, "two closed paths")
	var first: int = fallen[0]
	rules.chop(first, 99.0)
	check(rules.is_standing(first), "not before you have the level")
	you.go_chop(first)
	_walk(you)
	check(not you.is_chopping, "you only walk to it")
	rules.skills.add("woodcutting", Skills.total_for(rules.trees[first].level))
	you.go_chop(first)
	_walk(you)
	check(you.is_chopping, "now you can")
	you.go_chop(fallen[1])
	_walk(you)
	check(not you.is_chopping and you.at.y > rules.trees[first].foot.y, "the next one is behind it")
	rules.chop(first, 99.0)
	you.walk_to(Vector2(27.0, 58.0))
	_walk(you)
	check(you.at.distance_to(Vector2(27.0, 58.0)) < 1.0, "through to the next clearing")
	var areas: Array[AreaRules] = [rules]
	Clock.advance(areas, 9.0 * 3600.0)
	check_equal(rules.trees[first].stage, ForestRules.Stage.GONE, "it never comes back")
	var loaded := _forest()
	loaded.from_data(JSON.parse_string(JSON.stringify(rules.to_data())))
	var again := ForestYou.new(loaded, ForestPaths.new(loaded.map, loaded.start()))
	check(loaded.trees[first].stage == ForestRules.Stage.GONE and loaded.is_standing(fallen[1]), "also after loading")
	check(again.at.distance_to(you.at) < 0.1, "and you are where you were")


func test_a_blue_oak_is_tougher() -> void:
	var rules := _forest()
	var blue := range(rules.trees.size()).filter(func(tree: int) -> bool: return rules.trees[tree].kind == "blue_oak")
	check_equal(blue.size(), 7, "in the deep clearing")
	rules.chop(blue[0], 9.0)
	check(rules.is_standing(blue[0]), "an oak would be down")
	rules.chop(blue[0], 12.0)
	check_equal(rules.bag.amount("blue_oak_log"), 3, "its own logs")


func test_a_save_from_the_first_forest() -> void:
	var rules := _forest()
	rules.from_data({"trees": [[1, 0.0, 30.0], [0, 8.0, 0.0]], "sharpened": 2})
	check(rules.axe.sharpened == 2 and rules.is_standing(0), "your axe stays")


## You may brush past a corner.
func _is_free(paths: ForestPaths, at: Vector2) -> bool:
	return paths.can_stand(at) or [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN].any(
		func(side: Vector2) -> bool: return paths.can_stand(at + side * 0.1))


func _walk(you: ForestYou) -> void:
	var steps := 0
	while you.is_walking() and steps < 5000:
		you.pass_time(STEP)
		steps += 1


## The first tree of a plain kind that you can reach at once.
func _oak(rules: ForestRules) -> int:
	return rules.trees.find_custom(func(tree: Dictionary) -> bool: return tree.kind == "oak" and tree.foot.y > 85.0)


func _open_paths(rules: ForestRules) -> void:
	rules.skills.add("woodcutting", Skills.total_for(20))
	for tree: int in rules.trees.size():
		if rules.is_fallen(tree):
			rules.chop(tree, 99.0)


func test_saving() -> void:
	var game := _game()
	game.book.add_trophy("mirror_golem", 80.0)
	var rules: ForestRules = game.area("forest")
	var oak := _oak(rules)
	rules.chop(oak + 3, 8.0)
	rules.chop(oak + 4, 2.0)
	game.bag.add(Bag.GOLD, 1000)
	check(rules.axe.sharpen(game.bag), "sharper")
	Clock.advance(game.areas, 100.0)
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var again: ForestRules = loaded.area("forest")
	check_equal(again.trees[oak + 3].stage, ForestRules.Stage.YOUNG, "the young tree")
	check(absf(again.health_share(oak + 4) - 0.75) < 0.01 and again.axe.sharpened == 1, "a half chopped tree, and your axe")


func test_a_sharper_axe() -> void:
	var rules := _forest()
	check(not rules.axe.sharpen(rules.bag), "not without gold")
	rules.bag.add(Bag.GOLD, 100000)
	var before := rules.axe.power()
	while rules.axe.can_sharpen():
		check(rules.axe.sharpen(rules.bag), "paid")
	check(rules.axe.power() > before * 2.0 and not rules.axe.sharpen(rules.bag), "up to a highest")
	check(_chop(rules, false) < 4.5, "a sharp axe is faster")
