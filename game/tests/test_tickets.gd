extends TestCase
## Worker tickets: where they come from, what comes out, and firing someone to make room.


func _game(has_barracks := true) -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	game.tickets._luck.seed = 7
	if has_barracks:
		_build(game)
	return game


func _build(game: Game) -> void:
	for item: String in game.base.cost(Base.BARRACKS):
		game.bag.add(item, int(game.base.cost(Base.BARRACKS)[item]))
	game.base.build(Base.BARRACKS)
	game.base.run(100.0)


func _again(game: Game) -> Game:
	var loaded := _game(false)
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	return loaded


func _fill(game: Game) -> void:
	for who: Worker in Crew.make(game.base.rooms(), 5):
		who.job = "forest"
		game.crew.add(who)


func test_bosses_give_one_for_the_first_win() -> void:
	var game := _game(false)
	game.book.add_trophy("gatekeeper", 60.0)
	check_equal(game.tickets.count, 0, "nothing without a Barracks")
	_build(game)
	check_equal(game.tickets.count, 1, "one for the boss from before")
	game.book.add_trophy("mirror_golem", 60.0)
	check_equal(game.tickets.count, 2, "one for the next")
	game = _again(game)
	check_equal(game.tickets.count, 2, "the same after loading")
	for time: int in 400:
		game.book.add_trophy("gatekeeper", 60.0)
	check(game.tickets.count > 20 and game.tickets.count < 70, "about 1 in 10 for the next times: %d" % game.tickets.count)


func test_an_old_save_with_a_barracks_gets_them_too() -> void:
	var game := _game()
	game.book.add_trophy("gatekeeper", 60.0)
	var data := game.to_data()
	data.erase("tickets")
	var loaded := _game(false)
	loaded.from_data(JSON.parse_string(JSON.stringify(data)))
	check_equal(loaded.tickets.count, 1, "for the boss")


func test_every_tenth_level() -> void:
	var game := _game()
	for skill: String in ["mining", "woodcutting", "crafting"]:
		game.skills.add(skill, Skills.total_for(21))
	check_equal(game.tickets.count, 6, "at 10 and 20 of each")


func test_work_gives_about_one_in_four_hours() -> void:
	for each: float in [0.2, 6.0]:
		var game := _game()
		for step: int in int(400.0 * 3600.0 / each):
			game.tickets.pass_time(each)
			game.tickets.worked()
		check(game.tickets.count > 65 and game.tickets.count < 135, "in 400 hours, one block each %.1f s: %d" % [each, game.tickets.count])
	var nights := _game()
	for night: int in 1000:
		nights.tickets.worked_away(10.0 * 3600.0)
	check(nights.tickets.count > 420 and nights.tickets.count < 580, "every second night: %d" % nights.tickets.count)


func test_a_block_and_a_tree_count_as_work() -> void:
	var game := _game()
	game.tickets.pass_time(10.0)
	game.area("mine").break_open(3, "", 0)
	check_equal(game.tickets._since, 0.0, "a block")
	game.tickets.pass_time(10.0)
	var forest: ForestRules = game.area("forest")
	forest.strike(forest.trees_in("camp")[0], 1000.0, null, Vector2.ZERO)
	check_equal(game.tickets._since, 0.0, "a tree")


func test_the_chances_are_what_you_see() -> void:
	var game := _game()
	var rarities: Dictionary = Content.file("workers").rarities
	var got: Dictionary = {}
	for time: int in 20000:
		var rarity := game.tickets.pick_rarity()
		got[rarity] = got.get(rarity, 0) + 1
	var total := 0
	for id: String in rarities:
		total += int(rarities[id].chance)
		check(absf(got.get(id, 0) / 200.0 - float(rarities[id].chance)) < 1.2, "%s: %d" % [id, got.get(id, 0)])
	check_equal(total, 100, "together")


func test_opening_and_firing() -> void:
	var game := _game()
	check(not game.tickets.can_open() and game.tickets.open() == null, "nothing without a ticket")
	game.tickets.gain()
	var first := game.tickets.open()
	check(first in game.crew.workers and first.job == "forest" and first.level() == 1 and game.tickets.count == 0, "they join you")
	while game.crew.workers.size() < game.base.rooms():
		game.tickets.gain()
		game.tickets.open()
	check(not game.tickets.can_fire() and not game.tickets.fire(first), "nobody leaves without a ticket")
	game.tickets.gain()
	check(game.tickets.open() == null and game.tickets.can_fire(), "full")
	first.experience = Worker.total_for(20)
	game.crew.set_job(first, "mine")
	game.gear.add("crew_copper_pickaxe")
	check(game.crew.give(first, "pickaxe", "crew_copper_pickaxe", game.gear), "a pickaxe")
	check_equal(game.crew.free_gear("crew_copper_pickaxe", game.gear), 0, "in use")
	check(game.tickets.fire(first) and first not in game.crew.workers, "gone")
	check_equal(game.crew.free_gear("crew_copper_pickaxe", game.gear), 1, "yours again")
	game = _again(game)
	var next := game.tickets.open()
	check_equal(next.experience, Worker.total_for(20) / 2, "half of the experience, also after loading")
	check_equal(next.job, "mine", "and the job")
	game.tickets.gain()
	game.tickets.fire(game.crew.workers[0])
	check_equal(game.tickets.open().job, "forest", "a job in the Forest")
	var names := game.crew.workers.map(func(who: Worker) -> String: return who.name)
	check(names.all(func(name: String) -> bool: return names.count(name) == 1), "all have another name")


func test_firing_with_a_story_still_waiting() -> void:
	var game := _game()
	_fill(game)
	game.report = {"seconds": 10.0, "counted": 10.0, "areas": [{"id": "forest", "title": "Forest", "items": {}, "story": {"crew": [
		{"number": 0, "was": 1, "trouble": ""}, {"number": 1, "was": 1, "trouble": ""}, {"number": 2, "was": 2, "trouble": ""}]}}]}
	game.tickets.gain()
	game.tickets.fire(game.crew.workers[1])
	check_equal(game.report.areas[0].story.crew.map(func(told: Dictionary) -> int: return told.number), [0, 1], "it still tells about the right ones")


func test_rarer_is_stronger() -> void:
	var rarities: Array = Content.file("workers").rarities.keys()
	for id: String in Content.file("workers").traits:
		var before := 0.0
		var texts: Array[String] = []
		for rarity: String in rarities:
			if id not in Crew.traits_for(rarity):
				continue
			var who := Worker.new()
			who.rarity = rarity
			who.trait_id = id
			var good := who.speed() * who.own_damage() * who.strength("ore_damage") * who.strength("tree_damage") * (1.0 + who.strength("extra_ore", 0.0))
			check(good > before, "%s %s: %.2f" % [rarity, id, good])
			before = good
			check(who.trait_text() not in texts and who.trait_data().name != "", "its own text")
			texts.append(who.trait_text())
			check(range(4).all(func(step: int) -> bool: return who.choices(step).all(func(talent: String) -> bool: return Worker.talent_data(talent).has("name"))), "real talents")
	check_equal(Crew.traits_for("common").size(), 3, "Common")
	check_equal(Crew.traits_for("epic").size(), 5, "Epic")
	check_equal(Crew.traits_for("legendary").size(), 6, "Legendary")


func test_special_traits() -> void:
	var game := _game()
	game.book.add_trophy("mirror_golem", 60.0)
	var who := Worker.new()
	who.rarity = "epic"
	who.trait_id = "sharp_edge"
	who.wears.axe = "crew_copper_axe"
	who.job = "forest"
	game.crew.add(who)
	Clock.advance(game.areas, 20.0 * 3600.0)
	check(who.trees > 0 and who.axe_share() == 1.0 and not who.is_axe_worn(), "never blunt")
	who.trait_id = "gem_finder"
	who.trees = 0
	who.order.limit = 0
	var had := game.bag.amount("amber")
	Clock.advance(game.areas, 3600.0)
	check_equal(game.bag.amount("amber") - had, who.trees / 15, "amber in every 15 trees")


func test_the_reel_never_teases() -> void:
	var rarities: Array = Content.file("workers").rarities.keys()
	var who := Crew.make(1, 3)[0]
	var reel := Reel.new()
	reel.fill(who)
	check_equal(reel.cards.size(), Reel.CARDS, "all cards")
	check(reel.cards.all(func(card: Dictionary) -> bool: return card.color == reel.cards[0].color), "no card looks better than another")
	check(rarities.all(func(id: String) -> bool: return TicketShow.SHOWS.has(id)), "a show for each")


## Plays a whole show, and returns the highest step of the beam.
func _play(show: TicketShow, skips: bool) -> int:
	var highest := -1
	for step: int in 1000:
		show._process(0.02)
		if skips and step % 7 == 0:
			show.tap()
		elif step == 5:
			show.tear(0.5)
		elif step == 10:
			show.tear(0.6)
		show._scene.has_ticked = step % 5 == 0
		highest = maxi(highest, show._step)
		if show._buttons.visible:
			return highest
	return -9


func test_the_beam_stops_at_the_right_rarity() -> void:
	var game := _game()
	var rarities: Array = Content.file("workers").rarities.keys()
	for rarity: String in rarities:
		var show := TicketShow.new(game.crew.make_one(rarity, game.tickets._luck), 1)
		show.size = Vector2(216, 384)
		check_equal(_play(show, false), rarities.find(rarity), rarity)
		check(show.is_shown() and not show._next.visible, "no next one when you only look")
		show.free()


func test_opening_the_next_one_from_the_show() -> void:
	var game := _game()
	for time: int in 2:
		game.tickets.gain()
	var show := TicketShow.new(game.tickets.open(), 1, game.tickets)
	check(_play(show, true) < 1 and show._next.visible, "you can skip, and there is a next one")
	show._open_next()
	check(game.tickets.count == 0 and game.crew.workers.size() == 2 and not show.is_shown(), "the next one starts")
	_play(show, true)
	check(not show._next.visible, "that was the last")
	show.free()


func test_the_album() -> void:
	var game := _game()
	var album := game.tickets.album
	check_equal(album.progress(), Vector2i(0, 20), "empty")
	var number := 0
	for id: String in Crew.traits_for("common"):
		check(not album.is_full("common") and album.percent() == 0, "not full yet")
		var who := game.crew.make_one("common", game.tickets._luck)
		who.trait_id = id
		game.crew.add(who)
		number += 1
		check(album.is_first(who) and album.count("common") == number, "new")
	var again := game.crew.make_one("common", game.tickets._luck)
	again.trait_id = "quick_hands"
	game.crew.add(again)
	check(album.is_full("common") and not album.is_first(again), "full, and one you had already")
	again.learn(100)
	for time: int in 100:
		game.crew.workers[0].learn(1)
	check_equal([again.experience, game.crew.workers[0].experience], [102, 102], "all learn 2% faster, also in small bits")
	game.tickets.gain()
	game.tickets.fire(game.crew.workers[0])
	check_equal(album.count("common"), 3, "who left stays in it")
	var loaded := _again(game)
	check(loaded.tickets.album.is_full("common") and loaded.crew.workers[0].learns_more == 2, "saved")
	var data := game.to_data()
	data.tickets.erase("album")
	var old := _game(false)
	old.from_data(JSON.parse_string(JSON.stringify(data)))
	check(old.tickets.album.progress().x > 0, "a save from before knows who you have")
	var page := AlbumPage.new(album, 1)
	check(page.tells("legendary", "born_hero").contains("Not found yet") and page.tells("common", "quick_hands").contains("First"), "a tap tells")
	page.free()
