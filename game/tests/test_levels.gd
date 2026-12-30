extends TestCase
## The window with all your levels: what it knows, and what comes next.


func test_what_comes_next() -> void:
	var game := _game()
	var goals: Array[Dictionary] = []
	for area: AreaRules in game.areas:
		goals.append_array(area.level_goals())
	for goal: Dictionary in goals:
		check(Content.file("skills").skills.has(goal.skill) and goal.level >= 1 and goal.what != "", "a real goal: %s" % goal)
	check_equal(game.skills.next_goal("mining", goals), {"level": 10, "what": ["for the gate at 100 m"]}, "Mining")
	check_equal(game.skills.next_goal("woodcutting", goals), {"level": 3, "what": ["the path to the oaks"]}, "Woodcutting")
	game.skills.add("woodcutting", Skills.total_for(3))
	check_equal(game.skills.next_goal("woodcutting", goals).level, 7, "a level you have is behind you")
	game.skills.add("crafting", Skills.total_for(3))
	var next := game.skills.next_goal("crafting", goals)
	check(next.level == 4 and next.what.size() > 2, "everything of one level together")
	check(LevelsWindow.goal_text(next).ends_with(" and %d more" % (next.what.size() - 2)), "two by name: %s" % LevelsWindow.goal_text(next))
	game.skills.add("mining", Skills.total_for(10))
	check(game.skills.next_goal("mining", goals).is_empty(), "and then nothing for now")


func test_a_skill_is_dark_until_you_can_do_it() -> void:
	var game := _game()
	check(LevelsWindow.is_known(game, "mining"), "you start with Mining")
	check(not LevelsWindow.is_known(game, "woodcutting") and not LevelsWindow.is_known(game, "crafting"), "the others come later")
	game.book.add_trophy("mirror_golem", 60.0)
	game.unlocks.check()
	check(LevelsWindow.is_known(game, "woodcutting") and LevelsWindow.is_known(game, "crafting"), "with the Forest")


func test_the_window_shows_everybody() -> void:
	var game := _game()
	game.crew.add(Crew.make(1, 4)[0])
	game.skills.add("mining", Skills.total_for(4))
	var window := LevelsWindow.new(game, 1)
	check_equal(window._live.map(func(row: Dictionary) -> String: return row.level.text),
		["Mining 4", "%s, level 1" % game.crew.workers[0].name], "your Mining and your Worker")
	window.free()


func _game() -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	return game
