extends MineCase
## The boss of the first gate.

const STEP := 0.02


func test_the_shaft_waits() -> void:
	var mine := _at_the_boss()
	check(mine.boss.is_here(), "it is here")
	check_equal(mine.seconds_to_next(), INF, "nothing else happens")
	mine.run(60.0)
	check_equal(mine.boss.hearts, 5, "time away doesn't hurt you")
	check_equal(mine.floor_cracks(), 0.0, "the floor stays")
	mine.boss.leave()
	mine.run(1.0)
	check(mine.ground.dirt_left().size() == 30, "after it you go on")


func test_a_punch() -> void:
	for how: String in ["hurt", "blocked", "parried", "missed"]:
		var mine := _at_the_boss()
		var seen := _until_warned(mine, "punch")
		check_equal(mine.boss.hits[0].columns, [mine.digger.x], "where you stand")
		_answer(mine, how)
		check_equal(seen[-1].outcome, how, how)
		check_equal(mine.boss.hearts, 4 if how == "hurt" else 5, how)
		check_equal(mine.boss.is_stunned(), how == "parried", "only a parry stuns")


func test_a_slam() -> void:
	for how: String in ["hurt", "blocked", "parried"]:
		var mine := _at_the_boss()
		var seen := _until_warned(mine, "slam")
		_answer(mine, how)
		check_equal(seen[-1].outcome, how, how)
		check_equal(mine.boss.hearts, {"hurt": 3, "blocked": 4, "parried": 5}[how], how)
	var other := _at_the_boss()
	var landed := _until_warned(other, "slam")
	_answer(other, "missed")
	check_equal(landed[-1].outcome, "hurt", "you can't dodge it")


func test_hits_and_crystals() -> void:
	var mine := _at_the_boss()
	mine.pickaxe.sharpened = 4
	_until_warned(mine, "punch")
	var full := mine.boss.health
	mine.boss.ask_hit()
	mine.boss.run(STEP)
	check_equal(mine.boss.health, full - 5, "a hit")
	mine.boss.ask_hit()
	mine.boss.run(STEP)
	check_equal(mine.boss.health, full - 5, "not faster than you can")
	check(not mine.boss.strike(), "no crystal yet")
	mine.charges.fill_all()
	check(mine.boss.strike(), "with a crystal")
	check_equal(mine.boss.health, full - 5 - 25, "five times as hard")
	_answer(mine, "parried")
	var left := mine.boss.health
	mine.boss.strike()
	check_equal(mine.boss.health, left - 50, "double while it is stunned")


func test_no_hits_behind_your_shield() -> void:
	var mine := _at_the_boss()
	_until_warned(mine, "punch")
	var full := mine.boss.health
	mine.boss.raise_shield()
	mine.boss.ask_hit()
	mine.boss.run(STEP)
	check_equal(mine.boss.health, full, "not while you hold it")


func test_waving_your_shield_is_no_parry() -> void:
	var mine := _at_the_boss()
	var seen := _until_warned(mine, "punch")
	while mine.boss.warning_share(mine.digger.x) < 0.95:
		mine.boss.run(STEP)
		mine.boss.lower_shield()
		mine.boss.raise_shield()
	while mine.boss.attack != "":
		mine.boss.run(STEP)
	check_equal(seen[-1].outcome, "blocked", "it only blocks")


func test_losing_tells_you_why() -> void:
	var mine := _at_the_boss()
	for step: int in 5000:
		mine.boss.run(STEP)
	check_equal(mine.boss.state, MineBoss.State.LOST, "standing still doesn't work")
	check(mine.boss.worst() in ["punch", "slam", "wave"], "it knows what hit you")
	mine.boss.start()
	check_equal(mine.boss.hearts, 5, "again with all hearts")
	check_equal(mine.boss.health, mine.boss.most_health(), "and it, too")


func test_only_blocking_loses() -> void:
	var mine := _at_the_boss()
	mine.boss.raise_shield()
	for step: int in 10000:
		mine.boss.run(STEP)
	check_equal(mine.boss.state, MineBoss.State.LOST, "slams go through a shield")


func test_a_good_player_wins() -> void:
	var mine := _at_the_boss()
	mine.pickaxe.sharpened = 4
	while not mine.boss.is_over():
		if mine.boss.is_parry_time(mine.digger.x):
			mine.boss.raise_shield()
		else:
			mine.boss.lower_shield()
			mine.boss.ask_hit()
		mine.boss.run(STEP)
	check_equal(mine.boss.state, MineBoss.State.WON, "with parries")
	check_equal(mine.boss.hearts, 5, "without a scratch")


func _at_the_boss() -> MineRules:
	var mine := _mine()
	mine.boss._luck.seed = 3
	mine.boss.start_test()
	return mine


## Lets time pass until this attack comes. The list gets what lands after that.
func _until_warned(mine: MineRules, kind: String) -> Array[Dictionary]:
	while mine.boss.attack != kind:
		mine.boss.run(STEP)
		mine.boss.hearts = 5
	var seen: Array[Dictionary] = []
	mine.boss.landed.connect(seen.append)
	return seen


func _answer(mine: MineRules, how: String) -> void:
	if how == "blocked":
		mine.boss.raise_shield()
	elif how == "missed":
		check(mine.boss.dash(1), "a dash")
	while mine.boss.attack != "":
		if how == "parried" and mine.boss.is_parry_time(mine.digger.x):
			mine.boss.raise_shield()
		mine.boss.run(STEP)


func test_nothing_else_happens_in_its_room() -> void:
	for number: int in range(1, 60):
		var mine := _mine(number)
		mine.boss.start_test()
		var room := mine.ground.room
		check(not mine.caves.is_in_room(room) and not mine.door.is_in_room(room) and not mine.events.is_in_room(room), "seed %d" % number)
		check(mine.caves.crack().is_empty() and not mine.door.is_here(), "no crack and no door")


func test_a_wave() -> void:
	var mine := _at_the_boss()
	var seen := _until_warned(mine, "wave")
	var times := range(6).map(mine.boss.time_to)
	check(times[0] != times[5] and absf(absf(times[1] - times[0]) - absf(times[5] - times[4])) < 0.001, "one after another")
	_answer(mine, "hurt")
	check_equal(seen.size(), 6, "every column")
	check_equal(mine.boss.hearts, 4, "hurts once")
	mine = _at_the_boss()
	seen = _until_warned(mine, "wave")
	_answer(mine, "parried")
	check(mine.boss.is_stunned() and mine.boss.hits.is_empty(), "a parry stops all of it")


func test_it_breaks_loose() -> void:
	var mine := _at_the_boss()
	_until_warned(mine, "punch")
	mine.boss.hearts = 1
	mine.pickaxe.sharpened = 5000
	mine.boss.ask_hit()
	mine.boss.run(STEP)
	check_equal(mine.boss.health, mine.boss.most_health() / 2, "never past the half at once")
	check_equal(mine.boss.state, MineBoss.State.BREAKING_LOOSE, "it breaks loose")
	check_equal(mine.boss.hearts, 3, "you get your breath back")
	mine.boss.ask_hit()
	check(not mine.boss.dash(1), "wait")
	for step: int in 140:
		mine.boss.run(STEP)
	check(mine.boss.is_above, "above you")
	for step: int in 10:
		mine.boss.ask_hit()
		mine.boss.run(STEP)
	check_equal(mine.boss.state, MineBoss.State.WON, "now you can win")


func test_falling_rocks() -> void:
	var mine := _at_the_boss()
	mine.boss.is_above = true
	var seen := _until_warned(mine, "rocks")
	check_equal(mine.boss.hits.size(), 4, "four rocks")
	check(mine.boss.time_to(mine.digger.x) < INF, "one of them on you")
	var before := _ore_count(mine)
	var ores := mine.boss.hits.filter(func(hit: Dictionary) -> bool: return hit.ore != "" and mine.digger.x not in hit.columns).size()
	_answer(mine, "hurt")
	check_equal(seen.size(), 4, "all came down")
	check_equal(_ore_count(mine), before + ores, "ore from the ones that missed you")
	check_equal(mine.boss.hearts, 4, "one heart")
