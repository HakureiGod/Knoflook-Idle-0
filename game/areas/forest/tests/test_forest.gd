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
	var you := ForestYou.new(rules, ForestPaths.new(rules.map))
	you.go_chop(0)
	while not you.is_chopping:
		you.pass_time(STEP)
	var seconds := 0.0
	while rules.is_standing(0) and seconds < 60.0:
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
	check_equal(rules.trees.size(), 12, "trees to chop")
	var paths := ForestPaths.new(rules.map)
	var you := ForestYou.new(rules, paths)
	for tree: int in rules.trees.size():
		you.go_chop(tree)
		check_equal(you.tree, tree, "tree %d can be reached" % tree)
		var steps := 0
		while not you.is_chopping and steps < 2000:
			you.pass_time(STEP)
			check(paths.can_stand(you.at), "never through something solid")
			steps += 1
		check(you.is_chopping and you.at.distance_to(rules.trees[tree].foot) < 1.4, "beside tree %d" % tree)


func test_walking_ends_near_where_you_tapped() -> void:
	var rules := _forest()
	var paths := ForestPaths.new(rules.map)
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var you := ForestYou.new(rules, paths)
	for number: int in 60:
		you.walk_to(Vector2(luck.randf_range(-3.0, 33.0), luck.randf_range(-3.0, 45.0)))
		var goal := you.goal()
		var steps := 0
		while you.is_walking() and steps < 3000:
			you.pass_time(STEP)
			steps += 1
		check(you.at.is_equal_approx(goal) and paths.can_stand(you.at), "you arrive")
		check(you.at.y < 36.5 and you.at.y > 9.0, "and stay in the clearing")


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
	rules.trees[1].foot = rules.trees[0].foot + Vector2(2.0, 0.0)
	rules.trees[2].foot = rules.trees[0].foot + Vector2(9.0, 0.0)
	rules.chop(0, 1.0)
	check_equal(rules.health_share(1), 1.0, "a plain one doesn't")
	rules.chop(0, 3.0, true)
	check(rules.health_share(1) < 1.0 and rules.health_share(2) == 1.0, "only close by")


func test_a_tree_gives_logs_and_grows_back() -> void:
	var rules := _forest()
	for number: int in 8:
		rules.chop(0, 1.0)
	check(not rules.is_standing(0) and rules.bag.amount("oak_log") == 3, "three logs")
	check(rules.skills.experience("woodcutting") > 0, "you learn")
	rules.chop(0, 9.0)
	check_equal(rules.bag.amount("oak_log"), 3, "a stump gives nothing")
	var areas: Array[AreaRules] = [rules]
	Clock.advance(areas, 91.0)
	check_equal(rules.trees[0].stage, ForestRules.Stage.YOUNG, "a young tree")
	Clock.advance(areas, 90.0)
	check(rules.is_standing(0) and rules.health_share(0) == 1.0, "big again")
	rules.chop(0, 8.0)
	Clock.advance(areas, 8.0 * 3600.0)
	check(rules.is_standing(0), "also while you are away")


func test_saving() -> void:
	var game := _game()
	game.book.add_trophy("mirror_golem", 80.0)
	var rules: ForestRules = game.area("forest")
	rules.chop(3, 8.0)
	rules.chop(4, 2.0)
	game.bag.add(Bag.GOLD, 1000)
	check(rules.axe.sharpen(game.bag), "sharper")
	Clock.advance(game.areas, 100.0)
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var again: ForestRules = loaded.area("forest")
	check_equal(again.trees[3].stage, ForestRules.Stage.YOUNG, "the young tree")
	check(absf(again.health_share(4) - 0.75) < 0.01 and again.axe.sharpened == 1, "a half chopped tree, and your axe")


func test_a_sharper_axe() -> void:
	var rules := _forest()
	check(not rules.axe.sharpen(rules.bag), "not without gold")
	rules.bag.add(Bag.GOLD, 100000)
	var before := rules.axe.power()
	while rules.axe.can_sharpen():
		check(rules.axe.sharpen(rules.bag), "paid")
	check(rules.axe.power() > before * 2.0 and not rules.axe.sharpen(rules.bag), "up to a highest")
	check(_chop(rules, false) < 4.5, "a sharp axe is faster")
