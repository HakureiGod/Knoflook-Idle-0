extends TestCase
## The rules of the Mushroom cellar.


func test_opens_at_mining_3() -> void:
	var game := _game()
	check(not game.area("mushroom_cellar").is_open(), "closed for a new player")
	game.skills.add("mining", Skills.total_for(3))
	check(game.area("mushroom_cellar").is_open(), "open at level 3")


func test_worker_picks_while_away() -> void:
	var game := _open_game()
	var start := Time.get_ticks_msec()
	var report := game.play_until(8.0 * 3600.0)
	check(Time.get_ticks_msec() - start < 2000, "8 hours take under 2 seconds")
	var got := game.bag.amount("mushroom")
	check(got > 7000 and got <= 7200, "one every 4 seconds, got %d" % got)
	check_equal(report.areas[0].items.mushroom, got, "the report says the same")


func test_you_can_pick_ripe_ones() -> void:
	var game := _open_game()
	var cellar: MushroomCellarRules = game.area("mushroom_cellar")
	check(not cellar.pick(8), "not ripe yet")
	cellar.growing[8] = 0.0
	check(cellar.pick(8), "ripe")
	check(not cellar.pick(8), "only once")
	check_equal(game.bag.amount("mushroom"), 1, "one mushroom")


func test_saves() -> void:
	var game := _open_game()
	game.play_until(100.0)
	var loaded := _game()
	loaded.from_data(JSON.parse_string(JSON.stringify(game.to_data())))
	check_equal(loaded.area("mushroom_cellar").picked, game.area("mushroom_cellar").picked, "picked")
	game.play_until(200.0)
	loaded.play_until(200.0)
	check_equal(loaded.bag.amount("mushroom"), game.bag.amount("mushroom"), "goes on the same way")


func _open_game() -> Game:
	var game := _game()
	game.skills.add("mining", Skills.total_for(3))
	return game


func _game() -> Game:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mushroom_cellar"))
	return game
