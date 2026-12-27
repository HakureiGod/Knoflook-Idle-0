extends TestCase
## Your Workers in the Forest: what you tell them, their axes, their talents, and the time you are away.

const HOUR := 3600.0


## A forest with open paths, and Workers with a copper axe who chop at the oaks.
func _game(traits: Array, axe := "crew_copper_axe") -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.area("mine").set_seed(0)
	game.book.add_trophy("gatekeeper", 60.0)
	game.book.add_trophy("mirror_golem", 80.0)
	game.skills.add("woodcutting", Skills.total_for(10))
	var forest: ForestRules = game.area("forest")
	for tree: int in forest.trees.size():
		if forest.is_fallen(tree):
			forest.chop(tree, 999.0)
	game.bag.take({"oak_log": game.bag.amount("oak_log")})
	var people := Crew.make(traits.size(), 4)
	for number: int in traits.size():
		var who := people[number]
		who.trait_id = traits[number]
		who.job = "forest"
		who.order = {"clearing": "oaks", "tree": "oak", "limit": 0}
		game.crew.add(who)
		if axe != "":
			game.gear.add(axe)
			game.crew.give(who, "axe", axe, game.gear)
	game.seen = 1000.0
	return game


func _play(game: Game, seconds: float) -> void:
	Clock.advance(game.areas, seconds)


func test_they_go_from_tree_to_tree() -> void:
	var game := _game(["golden_touch"])
	var who := game.crew.workers[0]
	var forest: ForestRules = game.area("forest")
	var working := 0
	for second: int in 600:
		_play(game, 1.0)
		var shown := forest.helpers.shown(who)
		check(shown.at.y > 44.0 and shown.at.y < 72.0, "in their clearing")
		working += int(shown.tree != ForestHelpers.NONE and not shown.is_walking)
	check(who.trees >= 12 and who.trees <= 24, "trees in ten minutes: %d" % who.trees)
	check(working > 420, "most of the time is chopping: %d of 600" % working)
	check_equal(game.bag.amount("oak_log"), who.logs, "all logs are yours")
	check(who.logs > who.trees * 3 and who.experience == who.trees * 26, "more from a golden touch, and they learn")


func test_you_are_two_to_three_times_as_fast() -> void:
	var game := _game([""])
	_play(game, 1200.0)
	var seconds := 1200.0 / game.crew.workers[0].trees
	check(seconds > 8.0 * 2.0 and seconds < 8.0 * 5.5, "a new Worker needs %.0f seconds for an oak" % seconds)


func test_nothing_without_an_axe() -> void:
	var game := _game([""], "")
	var forest: ForestRules = game.area("forest")
	var who := game.crew.workers[0]
	_play(game, 300.0)
	check(who.trees == 0 and forest.helpers.trouble(who) == ForestHelpers.NO_AXE and forest.helpers.has_news(), "they wait, and tell you")
	forest.helpers.mark_seen()
	check(not forest.helpers.has_news(), "you know")
	game.gear.add("crew_copper_axe")
	check(game.crew.can_dress(who, game.gear) and game.crew.give(who, "axe", "crew_copper_axe", game.gear), "an axe")
	_play(game, 120.0)
	check(who.trees > 0 and forest.helpers.trouble(who) == "", "now they chop")


func test_the_limit() -> void:
	var game := _game([""])
	var forest: ForestRules = game.area("forest")
	var who := game.crew.workers[0]
	forest.helpers.tell(who, "limit", 20)
	_play(game, 1800.0)
	check(game.bag.amount("oak_log") >= 20 and game.bag.amount("oak_log") < 26, "stops at 20: %d" % game.bag.amount("oak_log"))
	check_equal(forest.helpers.trouble(who), ForestHelpers.LIMIT, "and tells you")
	var used := who.axe_used
	_play(game, 600.0)
	check_equal(who.axe_used, used, "the axe rests too")
	game.bag.take({"oak_log": 15})
	_play(game, 300.0)
	check(game.bag.amount("oak_log") >= 20, "goes on when you used some")


func test_other_orders() -> void:
	var game := _game([""])
	var forest: ForestRules = game.area("forest")
	var who := game.crew.workers[0]
	_play(game, 60.0)
	check_equal(forest.kinds_in("deep"), ["blue_oak", "oak"], "what grows there")
	forest.helpers.tell(who, "clearing", "deep")
	forest.helpers.tell(who, "tree", "blue_oak")
	_play(game, 400.0)
	check(game.bag.amount("blue_oak_log") > 0 and forest.helpers.shown(who).at.y < 32.0, "walked there and chops")
	forest.helpers.tell(who, "clearing", "camp")
	check_equal(who.order.tree, "oak", "no blue oaks at the camp")


func test_never_at_the_same_tree_and_you_can_help() -> void:
	var game := _game(["", "strong_arms", "quick_hands"])
	var forest: ForestRules = game.area("forest")
	for second: int in 300:
		_play(game, 1.0)
		var taken := game.crew.workers.map(func(who: Worker) -> int: return forest.helpers.shown(who).tree).filter(func(tree: int) -> bool: return tree >= 0)
		for tree: int in taken:
			check_equal(taken.count(tree), 1, "each has their own tree")
	forest.your_tree = forest.trees_in("oaks")[0]
	for second: int in 200:
		_play(game, 1.0)
		check(second < 60 or game.crew.workers.all(func(who: Worker) -> bool: return forest.helpers.shown(who).tree != forest.your_tree), "they leave yours to you")
	var who := game.crew.workers[0]
	while forest.helpers.shown(who).tree < 0 or forest.helpers.shown(who).is_walking:
		_play(game, 0.5)
	var tree: int = forest.helpers.shown(who).tree
	var way := forest.way_to_tree(forest.helpers.shown(who).at, tree)
	check(way.way.is_empty() or way.side != forest.helpers._states[who].side, "you come to the other side")
	var before := who.experience
	forest.chop(tree, 99.0)
	check(not forest.is_standing(tree) and who.experience > before, "together, and they learn from it too")


func test_the_axe_wears_out() -> void:
	var game := _game([""])
	var who := game.crew.workers[0]
	var forest: ForestRules = game.area("forest")
	var fast := forest.helpers.hit_seconds(who)
	who.axe_used = who.axe_lasts() - 60.0
	check(not who.is_axe_worn(), "almost")
	_play(game, 120.0)
	check(who.is_axe_worn() and forest.helpers.trouble(who) == ForestHelpers.WORN, "worn")
	check_equal(forest.helpers.hit_seconds(who), fast * 2.0, "half as fast")
	check(not who.sharpen_axe(game.bag), "not without gold")
	game.bag.add(Bag.GOLD, 1000)
	var lasts := who.axe_lasts()
	var cost := who.sharpen_cost()
	check(who.sharpen_axe(game.bag) and who.axe_share() == 1.0, "sharp again")
	check(who.axe_lasts() < lasts and who.sharpen_cost() > cost, "for a bit shorter, and next time for more")
	game.gear.add("crew_copper_axe")
	check(game.crew.give(who, "axe", "crew_copper_axe", game.gear), "a new one")
	check(who.axe_sharpened == 0 and is_equal_approx(who.axe_lasts(), lasts) and game.gear.amount("crew_copper_axe") == 1, "the old one is gone")


func test_a_night() -> void:
	var game := _game(["quick_hands"])
	var who := game.crew.workers[0]
	who.experience = Worker.total_for(8)
	var report := game.play_until(1000.0 + 8.0 * HOUR)
	var logs := game.bag.amount("oak_log")
	check(logs > 600 and logs < 2200, "logs of one night: %d" % logs)
	var story: Dictionary = report.areas.filter(func(area: Dictionary) -> bool: return area.id == "forest")[0]
	check(story.items.oak_log == logs and int(story.story.crew[0].was) == 8 and who.level() > 10, "told when you come back: level %d" % who.level())
	check(who.axe_share() < 0.1, "about one night for one axe: %.2f" % who.axe_share())
	var live := _game(["quick_hands"])
	live.crew.workers[0].experience = Worker.total_for(8)
	_play(live, HOUR)
	check(live.bag.amount("oak_log") > logs / 8.0 * 2.0, "faster while you play")


func test_every_talent_works_with_trees() -> void:
	var plain := _game([""])
	_play(plain, 3600.0)
	for id: String in Content.file("workers").talents:
		var game := _game([""])
		var who := game.crew.workers[0]
		who.talents[0] = id
		check(Worker.talent_text(id, "forest") != "" and not "{" in Worker.talent_text(id, "forest"), "%s is told" % id)
		var forest: ForestRules = game.area("forest")
		for minute: int in 60:
			_play(game, 60.0)
			if minute % 2 == 0:
				forest.helpers.talents.cheer()
		var gain := float(who.trees) / plain.crew.workers[0].trees
		if id in ["gold_dust", "treasure", "nose_for_ore", "lucky_vein"]:
			check(id not in ["gold_dust", "treasure"] or game.bag.amount("gold" if id == "gold_dust" else "amber") > 0, "%s brings something" % id)
		else:
			check(gain > 1.0 and gain < 2.0, "%s makes them %.2f times as fast" % [id, gain])


func test_saved() -> void:
	var game := _game(["", ""])
	_play(game, 100.0)
	game.crew.workers[0].axe_sharpened = 2
	var other := Game.new()
	for id: String in AreaList.ids():
		other.add_area(AreaList.make_rules(id))
	other.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	var who := other.crew.workers[0]
	check(who.job == "forest" and who.order.clearing == "oaks" and who.axe_sharpened == 2 and absf(who.axe_used - game.crew.workers[0].axe_used) < 0.01, "job, orders and axe")
	Clock.advance(other.areas, 200.0)
	check(who.trees > game.crew.workers[0].trees, "they go on")


func test_the_anvil_makes_axes() -> void:
	var game := _game([""], "")
	var workshop: WorkshopRules = game.area("workshop")
	game.gear.add(MineForge.ANVIL)
	game.bag.add("copper_bar", 50)
	game.bag.add("oak_log", 50)
	check("crew_copper_axe" in workshop.shown("workers") and "crew_iron_axe" in workshop.shown("workers"), "all three")
	check(workshop.forge("crew_copper_axe"), "made")
	_play(game, 121.0)
	workshop.take()
	check(workshop.is_done("crew_copper_axe"), "one lies ready")
	game.crew.give(game.crew.workers[0], "axe", "crew_copper_axe", game.gear)
	check(workshop.can_forge("crew_copper_axe") and not workshop._is_wanted("crew_copper_axe"), "you can make a spare one, but there is no dot for it")
	var fresh := Game.new()
	for id: String in AreaList.ids():
		fresh.add_area(AreaList.make_rules(id))
	check("crew_copper_axe" not in fresh.area("workshop").shown("workers"), "not before the Forest")


## The words of the bottom tabs, one step smaller, on the narrowest phone.
func test_the_tabs_fit_on_a_narrow_phone() -> void:
	var wide := 0.0
	for word: String in ["Mine", "Workers", "Workshop", "Surface"]:
		wide += PixelTheme.TEXT_FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelTheme.TEXT_SIZE * 4).x + 2.0 * TabButton.NARROW * 5
	check(wide + 8.0 * 5 <= 1080.0, "they need %.0f of 1080" % wide)
