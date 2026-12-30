extends TestCase
## The reel in the chest of a boss: fair chances, and you get what it stops at.


func _game(has_barracks: bool) -> Game:
	var game := Game.new()
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	if has_barracks:
		game.base._levels[Base.BARRACKS] = 1
	return game


func _gates(game: Game) -> Array[MineGate]:
	var mine: MineRules = game.area("mine")
	return [mine.gate, mine.deep_gate]


func test_the_chances_add_up() -> void:
	for has_barracks: bool in [true, false]:
		for gate: MineGate in _gates(_game(has_barracks)):
			var prizes := gate.prizes()
			check_equal(prizes.reduce(func(sum: int, prize: Dictionary) -> int: return sum + int(prize.chance), 0), 100, "together")
			check_equal(prizes.any(func(prize: Dictionary) -> bool: return prize.item == Tickets.ITEM), has_barracks, "a ticket only with a Barracks")
			for prize: Dictionary in prizes:
				check(ChestShow.picture_of(prize) != null and MineChestPrizes.text(prize) != "" and PrizeShow.SHOWS.has(prize.rank), prize.name)


func test_you_get_what_it_stops_at() -> void:
	var game := _game(true)
	for gate: MineGate in _gates(game):
		gate._luck.seed = 5
		gate.win(60.0)
		gate.open_chest()
		var got: Dictionary = {}
		for time: int in 2000:
			gate.win(60.0)
			var known := gate.prize()
			var had: Dictionary = {}
			for prize: Dictionary in gate.prizes():
				had[prize.item] = _amount(game, prize.item)
			var found := gate.open_chest()
			var item: String = found.prize.item
			check_equal(_amount(game, item) - had[item], int(found.prize.count) + int(found.items.get(item, 0)), "yours")
			check(found.prize == known, "known before it opens")
			got[found.prize.name] = got.get(found.prize.name, 0) + 1
		for prize: Dictionary in gate.prizes():
			check(absf(got.get(prize.name, 0) / 20.0 - float(prize.chance)) < 4.0, "%s: %d" % [prize.name, got.get(prize.name, 0)])


func _amount(game: Game, item: String) -> int:
	return game.tickets.count if item == Tickets.ITEM else game.bag.amount(item)


func test_a_ticket_in_a_chest_you_left_closed() -> void:
	var tickets := 0
	for time: int in 60:
		var game := _game(true)
		game.book.add_trophy("gatekeeper", 60.0)
		var gate := _gates(game)[0]
		gate._luck.seed = time
		gate.win(50.0)
		var loaded := _game(false)
		loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
		check(gate.open_chest().has("prize") and _gates(loaded)[0].open_chest().is_empty(), "opened by itself")
		tickets += loaded.tickets.count - 1
	check(tickets > 0, "it is not lost: %d" % tickets)


func test_nothing_better_close_to_your_prize() -> void:
	var ranks: Array = Content.file("workers").rarities.keys()
	var prizes := _gates(_game(true))[0].prizes()
	for prize: Dictionary in prizes:
		for time: int in 10:
			var reel := Reel.new()
			reel.fill_prizes(prizes, prize)
			check_equal(reel.cards.size(), Reel.CARDS, "all cards")
			for step: int in range(-Reel.NEAR, Reel.NEAR + 1):
				var color: Color = reel.cards[Reel.prize_place() + step].color
				check(ranks.any(func(rank: String) -> bool: return PrizeShow.rarity_color(rank) == color and ranks.find(rank) <= ranks.find(prize.rank)), "not better")
			check_equal(reel.cards[Reel.prize_place()].color, PrizeShow.rarity_color(prize.rank), "yours")


func test_the_show_plays_and_skips() -> void:
	var prizes := _gates(_game(true))[0].prizes()
	for prize: Dictionary in prizes:
		for skips: bool in [false, true]:
			var show := ChestShow.new(prize, prizes, 1)
			show.landed.connect(func() -> void: show.rest.assign(["gold", "coal"]))
			show.size = Vector2(216, 384)
			var steps := 0
			while not show._buttons.visible and steps < 1000:
				steps += 1
				if steps % 20 == 0 and (skips or steps <= 20 * ChestShow.TAPS):
					show._pressed()
				show._process(0.02)
			check(show.is_shown() and show._buttons.visible, "%s in %d steps" % [prize.name, steps])
			show.free()
